import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/section_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../data/ble_heart_rate_service.dart';
import '../data/pulse_camera_service.dart';
import '../domain/ppg_signal_processor.dart';

enum _PulseMode { camera, bluetooth }

/// 100% offline Pulse Check screen supporting two local measurement sources:
/// 1. Optical Camera PPG (rear camera + LED flash, zero images saved)
/// 2. Bluetooth Low Energy Heart Rate Profile (`0x180D`) watches & straps
///    (Huawei Watch HR Broadcast, Garmin, Polar, Wahoo, Coospo, etc.).
class PulseScreen extends ConsumerStatefulWidget {
  const PulseScreen({
    super.key,
    this.cameraService,
    this.bleService,
  });

  /// Injectable for widget tests; defaults to live [PulseCameraService].
  final PulseCameraService? cameraService;

  /// Injectable for widget tests; defaults to live [BleHeartRateService].
  final BleHeartRateService? bleService;

  @override
  ConsumerState<PulseScreen> createState() => _PulseScreenState();
}

class _PulseScreenState extends ConsumerState<PulseScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final PulseCameraService _cameraService;
  late final BleHeartRateService _bleService;
  final PpgSignalProcessor _processor = PpgSignalProcessor();

  late final AnimationController _heartController;
  late final Animation<double> _heartScale;

  _PulseMode _mode = _PulseMode.camera;

  // Camera PPG state
  PulseCameraStatus _status = const PulseCameraStatus();
  PpgSnapshot _snapshot = PpgSnapshot.idle;
  StreamSubscription<PulseCameraFrame>? _frameSub;
  bool _loadingStatus = true;
  bool _measuring = false;
  bool _saving = false;
  bool _savedCurrentResult = false;
  String? _errorText;

  // Bluetooth LE Heart Rate (0x180D) state
  BleHrStatus _bleStatus = const BleHrStatus();
  StreamSubscription<BleHrEvent>? _bleSub;
  List<BleHrDevice> _bleDevices = const [];
  bool _bleScanning = false;
  String _bleConnState = 'disconnected';
  String? _bleDeviceName;
  int? _bleCurrentBpm;
  bool? _bleSensorContact;
  final List<int> _bleBpmHistory = [];
  String? _bleErrorText;
  bool _bleSavedResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cameraService = widget.cameraService ?? PulseCameraService();
    _bleService = widget.bleService ?? BleHeartRateService();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _heartScale = Tween<double>(begin: 1.0, end: 1.24).animate(
      CurvedAnimation(
        parent: _heartController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _bleSub = _bleService.eventStream().listen(_onBleEvent);
    _refreshStatuses();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (_measuring) {
        _stopMeasurement();
      }
      if (_bleScanning) {
        _bleService.stopScan();
      }
    } else if (state == AppLifecycleState.resumed) {
      _refreshStatuses();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _frameSub?.cancel();
    _bleSub?.cancel();
    _cameraService.stopCapture();
    _bleService.stopScan();
    _bleService.disconnect();
    _heartController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatuses() async {
    final camStatus = await _cameraService.getStatus();
    final bleStatus = await _bleService.getStatus();
    if (!mounted) return;
    setState(() {
      _status = camStatus;
      _bleStatus = bleStatus;
      _bleScanning = bleStatus.isScanning;
      _bleConnState = bleStatus.connectionState;
      _bleDeviceName = bleStatus.connectedDeviceName;
      _loadingStatus = false;
    });
  }

  void _switchMode(_PulseMode nextMode) {
    if (nextMode == _mode) return;
    if (_measuring) {
      _stopMeasurement();
    }
    if (_bleScanning) {
      _bleService.stopScan();
    }
    setState(() {
      _mode = nextMode;
      _errorText = null;
      _bleErrorText = null;
    });
    _refreshStatuses();
  }

  void _pulseHeart() {
    _heartController.forward(from: 0).then((_) {
      if (mounted) _heartController.reverse();
    });
  }

  // ---------------------------------------------------------------------------
  // Camera PPG handlers
  // ---------------------------------------------------------------------------
  Future<void> _startMeasurement() async {
    final l10n = context.l10n;
    setState(() {
      _errorText = null;
      _savedCurrentResult = false;
    });

    var status = await _cameraService.getStatus();
    if (!mounted) return;
    if (!status.supported) {
      setState(() {
        _status = status;
        _errorText = l10n.t('pulse_no_camera');
      });
      return;
    }

    if (!status.hasPermission) {
      final granted = await _cameraService.requestPermission();
      status = await _cameraService.getStatus();
      if (!mounted) return;
      setState(() => _status = status);
      if (!granted && !status.hasPermission) {
        setState(() => _errorText = l10n.t('pulse_perm_denied'));
        return;
      }
    }

    _processor.reset();
    await _frameSub?.cancel();
    _frameSub = _cameraService.frameStream().listen(
      _onCameraFrame,
      onError: (Object err) {
        if (!mounted) return;
        _stopMeasurement(
          errorMessage: err.toString().contains('timeout')
              ? context.l10n.t('pulse_timeout')
              : context.l10n.t('pulse_camera_error'),
        );
      },
    );

    final startRes = await _cameraService.startCapture();
    if (!mounted) return;
    if (!startRes.started) {
      await _frameSub?.cancel();
      _frameSub = null;
      setState(() {
        _measuring = false;
        _errorText = l10n.t('pulse_camera_error');
      });
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _status = status;
      _measuring = true;
      _snapshot = PpgSnapshot.idle;
    });
  }

  void _onCameraFrame(PulseCameraFrame frame) {
    if (!mounted || !_measuring) return;
    final snap = _processor.addSample(
      timestampMs: frame.timestampMs,
      red: frame.red,
      green: frame.green,
      blue: frame.blue,
      fingerDetected: frame.fingerDetected,
    );

    if (snap.beatDetected) {
      _pulseHeart();
    }

    setState(() => _snapshot = snap);

    if (snap.isComplete && snap.finalBpm != null) {
      _measuring = false;
      HapticFeedback.mediumImpact();
      unawaited(_stopMeasurement(preserveSnapshot: true));
    }
  }

  Future<void> _stopMeasurement({
    bool preserveSnapshot = false,
    String? errorMessage,
  }) async {
    _measuring = false;
    final sub = _frameSub;
    _frameSub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    await _cameraService.stopCapture();
    if (!mounted) return;
    setState(() {
      _measuring = false;
      if (!preserveSnapshot) {
        _snapshot = PpgSnapshot.idle;
      }
      if (errorMessage != null) {
        _errorText = errorMessage;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Bluetooth LE Heart Rate (0x180D) handlers
  // ---------------------------------------------------------------------------
  void _onBleEvent(BleHrEvent event) {
    if (!mounted) return;
    final l10n = context.l10n;
    switch (event) {
      case BleHrDevicesEvent():
        setState(() {
          _bleScanning = event.isScanning;
          _bleDevices = event.devices;
        });
      case BleHrConnectionEvent():
        setState(() {
          _bleConnState = event.state;
          _bleDeviceName = event.deviceName;
          if (event.state == 'connected') {
            _bleErrorText = null;
            _bleSavedResult = false;
          } else if (event.error != null) {
            _bleErrorText = _mapBleError(l10n, event.error!);
          }
        });
      case BleHrMeasurementEvent():
        _pulseHeart();
        setState(() {
          _bleCurrentBpm = event.bpm;
          _bleSensorContact = event.sensorContact;
          _bleSavedResult = false;
          _bleBpmHistory.add(event.bpm);
          if (_bleBpmHistory.length > 60) {
            _bleBpmHistory.removeAt(0);
          }
        });
      case BleHrScanErrorEvent():
        setState(() {
          _bleScanning = false;
          _bleErrorText = _mapBleError(l10n, event.error);
        });
    }
  }

  String _mapBleError(AppLocalizations l10n, String code) {
    if (code == 'no_hr_service') return l10n.t('pulse_ble_no_hr_service');
    if (code == 'bluetooth_off') return l10n.t('pulse_ble_bt_off');
    if (code == 'permission_denied') return l10n.t('pulse_ble_perm_denied');
    if (code == 'ble_unsupported') return l10n.t('pulse_ble_unsupported');
    return l10n.t('pulse_ble_connect_error');
  }

  Future<void> _startBleScan() async {
    final l10n = context.l10n;
    setState(() => _bleErrorText = null);

    var status = await _bleService.getStatus();
    if (!mounted) return;
    if (!status.supported) {
      setState(() {
        _bleStatus = status;
        _bleErrorText = l10n.t('pulse_ble_unsupported');
      });
      return;
    }

    if (!status.hasPermission) {
      final granted = await _bleService.requestPermission();
      status = await _bleService.getStatus();
      if (!mounted) return;
      setState(() => _bleStatus = status);
      if (!granted && !status.hasPermission) {
        setState(() => _bleErrorText = l10n.t('pulse_ble_perm_denied'));
        return;
      }
    }

    if (!status.bluetoothEnabled) {
      setState(() {
        _bleStatus = status;
        _bleErrorText = l10n.t('pulse_ble_bt_off');
      });
      return;
    }

    final res = await _bleService.startScan();
    if (!mounted) return;
    if (!res.started) {
      setState(() {
        _bleScanning = false;
        _bleErrorText = _mapBleError(l10n, res.error ?? 'scan_failed');
      });
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _bleStatus = status;
      _bleScanning = true;
    });
  }

  Future<void> _connectBleDevice(BleHrDevice device) async {
    setState(() {
      _bleErrorText = null;
      _bleCurrentBpm = null;
      _bleSensorContact = null;
      _bleBpmHistory.clear();
      _bleSavedResult = false;
    });
    final res = await _bleService.connect(
      address: device.address,
      name: device.name,
    );
    if (!mounted) return;
    if (!res.started) {
      setState(() {
        _bleErrorText =
            _mapBleError(context.l10n, res.error ?? 'connect_failed');
      });
    }
  }

  Future<void> _disconnectBle() async {
    await _bleService.disconnect();
    if (!mounted) return;
    setState(() {
      _bleConnState = 'disconnected';
      _bleDeviceName = null;
    });
  }

  // ---------------------------------------------------------------------------
  // Shared save & manual entry
  // ---------------------------------------------------------------------------
  Future<void> _saveBpmForToday(int bpm, {bool fromBle = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
      await ref.read(journalRepositoryProvider).setPulseBpmForDate(
            todayKey,
            bpm,
          );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() {
        _saving = false;
        if (fromBle) {
          _bleSavedResult = true;
        } else {
          _savedCurrentResult = true;
        }
      });
      showDaylogFeedback(
        context,
        message: context.l10n.tf('pulse_saved_msg', {'bpm': bpm}),
        icon: Icons.favorite_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showDaylogFeedback(
        context,
        message: e.toString(),
        isError: true,
      );
    }
  }

  Future<void> _openManualBpmDialog() async {
    final todayRecord = ref.read(todayRecordProvider).valueOrNull;
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _ManualPulseDialog(initialBpm: todayRecord?.pulseBpm),
    );
    if (result != null && mounted) {
      await _saveBpmForToday(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pulseTone = SectionColors.notes(theme.brightness);
    final bleTone = SectionColors.hydration(theme.brightness);

    final allRecords = ref.watch(allRecordsProvider).valueOrNull ?? const [];
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final todayRecord = ref.watch(todayRecordProvider).valueOrNull;
    final recentPulseRecords = allRecords
        .where((r) => r.pulseBpm != null)
        .take(7)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('pulse_title')),
        actions: [
          IconButton(
            tooltip: l10n.t('pulse_manual_btn'),
            onPressed: _measuring ? null : _openManualBpmDialog,
            icon: const Icon(Icons.edit_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          // 1. Source Mode Switcher (Camera PPG vs Bluetooth HR Watch/Strap)
          SegmentedButton<_PulseMode>(
            segments: [
              ButtonSegment<_PulseMode>(
                value: _PulseMode.camera,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: Text(l10n.t('pulse_mode_camera')),
              ),
              ButtonSegment<_PulseMode>(
                value: _PulseMode.bluetooth,
                icon: const Icon(Icons.bluetooth_rounded, size: 18),
                label: Text(l10n.t('pulse_mode_bluetooth')),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (sel) => _switchMode(sel.first),
          ),
          const SizedBox(height: 14),

          // 2. Non-Medical & Offline Privacy Banner
          ExpressiveSurface(
            color: scheme.surfaceContainerLow,
            showBorder: true,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: _mode == _PulseMode.camera
                      ? pulseTone.accent
                      : bleTone.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _mode == _PulseMode.camera
                        ? l10n.t('pulse_non_medical_note')
                        : l10n.t('pulse_ble_note'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Mode-specific Main Card + Tips
          if (_mode == _PulseMode.camera) ...[
            _buildCameraCard(context, pulseTone),
            SectionHeader(
              title: l10n.t('pulse_tips_title'),
              padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
            ),
            ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TipRow(
                    step: '1',
                    text: l10n.t('pulse_tip_1'),
                    tone: pulseTone,
                  ),
                  const SizedBox(height: 10),
                  _TipRow(
                    step: '2',
                    text: l10n.t('pulse_tip_2'),
                    tone: pulseTone,
                  ),
                  const SizedBox(height: 10),
                  _TipRow(
                    step: '3',
                    text: l10n.t('pulse_tip_3'),
                    tone: pulseTone,
                  ),
                ],
              ),
            ),
          ] else ...[
            _buildBluetoothCard(context, pulseTone, bleTone),
            SectionHeader(
              title: l10n.t('pulse_ble_tips_title'),
              padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
            ),
            ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TipRow(
                    step: '1',
                    text: l10n.t('pulse_ble_tip_1'),
                    tone: bleTone,
                  ),
                  const SizedBox(height: 10),
                  _TipRow(
                    step: '2',
                    text: l10n.t('pulse_ble_tip_2'),
                    tone: bleTone,
                  ),
                  const SizedBox(height: 10),
                  _TipRow(
                    step: '3',
                    text: l10n.t('pulse_ble_tip_3'),
                    tone: bleTone,
                  ),
                ],
              ),
            ),
          ],

          // 4. Recent Recorded Pulse History (strictly real logged days only)
          SectionHeader(
            title: l10n.t('pulse_recent_title'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          if (recentPulseRecords.isEmpty)
            ExpressiveSurface(
              color: scheme.surfaceContainerLow,
              showBorder: true,
              padding: const EdgeInsets.all(18),
              child: Text(
                l10n.t('pulse_recent_empty'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ExpressiveGroup(
              surfaceColor: scheme.surfaceContainerLow,
              children: [
                for (final r in recentPulseRecords)
                  ListTile(
                    leading: ExpressiveIconBadge(
                      icon: Icons.favorite_rounded,
                      backgroundColor: pulseTone.container,
                      foregroundColor: pulseTone.onContainer,
                    ),
                    title: Text(
                      r.dateKey == todayKey
                          ? l10n.t('common_today')
                          : DaylogDateUtils.formatFriendlyDate(r.date),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(r.dateKey),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: pulseTone.container,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${r.pulseBpm} BPM',
                            style: AppTypography.tabular(
                              theme.textTheme.labelLarge?.copyWith(
                                color: pulseTone.onContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (r.dateKey == todayKey &&
                            todayRecord?.pulseBpm != null) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: l10n.t('common_clear'),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => ref
                                .read(journalRepositoryProvider)
                                .setPulseBpmForDate(todayKey, null),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCameraCard(BuildContext context, CategoryTone pulseTone) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayBpm = _snapshot.finalBpm ?? _snapshot.currentBpm;

    String statusLabel;
    if (_snapshot.isComplete && _snapshot.finalBpm != null) {
      statusLabel = l10n.t('pulse_status_complete');
    } else if (!_measuring) {
      statusLabel = l10n.t('pulse_status_ready');
    } else if (!_snapshot.fingerDetected) {
      statusLabel = l10n.t('pulse_status_place_finger');
    } else if (_snapshot.isCalibrating) {
      statusLabel = l10n.t('pulse_status_calibrating');
    } else if (_snapshot.signalQuality >= 0.35) {
      statusLabel = l10n.t('pulse_status_good_signal');
    } else {
      statusLabel = l10n.t('pulse_status_hold_still');
    }

    return ExpressiveSurface(
      color: scheme.surfaceContainerLow,
      showBorder: true,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _measuring && _snapshot.fingerDetected
                  ? pulseTone.container
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _snapshot.isComplete
                      ? Icons.check_circle_rounded
                      : (_measuring && _snapshot.fingerDetected
                          ? Icons.sensors_rounded
                          : Icons.fingerprint_rounded),
                  size: 16,
                  color: _measuring && _snapshot.fingerDetected
                      ? pulseTone.onContainer
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _measuring && _snapshot.fingerDetected
                          ? pulseTone.onContainer
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Circular Progress Ring + Pulsing Heart + Live BPM Readout
          SizedBox(
            width: 184,
            height: 184,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 184,
                  height: 184,
                  child: CircularProgressIndicator(
                    value: _measuring
                        ? (_snapshot.isCalibrating ? null : _snapshot.progress)
                        : (_snapshot.isComplete ? 1.0 : 0.0),
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: scheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(pulseTone.accent),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: _heartScale,
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 34,
                        color: pulseTone.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayBpm != null ? '$displayBpm' : '--',
                      style: AppTypography.tabular(
                        theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'BPM',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    if (_measuring && !_snapshot.isCalibrating) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${(_snapshot.progress * 100).round()}%',
                        style: AppTypography.tabular(
                          theme.textTheme.labelSmall?.copyWith(
                            color: pulseTone.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Live PPG Waveform Canvas
          Container(
            height: 104,
            width: double.infinity,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _PpgWaveformPainter(
                samples: _snapshot.waveform,
                lineColor: pulseTone.accent,
                gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
                isActive: _measuring && _snapshot.fingerDetected,
              ),
            ),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!_status.hasPermission && _status.supported) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _cameraService.openAppSettings,
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: Text(l10n.t('steps_open_settings')),
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (!_loadingStatus && _status.supported && !_status.hasFlash) ...[
            const SizedBox(height: 10),
            Text(
              l10n.t('pulse_no_flash_hint'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],

          const SizedBox(height: 18),

          if (_snapshot.isComplete && _snapshot.finalBpm != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (_saving || _savedCurrentResult)
                    ? null
                    : () => _saveBpmForToday(_snapshot.finalBpm!),
                icon: Icon(
                  _savedCurrentResult
                      ? Icons.check_rounded
                      : Icons.bookmark_added_rounded,
                ),
                label: Text(
                  _savedCurrentResult
                      ? l10n.t('pulse_saved_btn')
                      : l10n.tf('pulse_save_today_btn', {
                          'bpm': _snapshot.finalBpm!,
                        }),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _startMeasurement,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.t('pulse_measure_again')),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    _measuring ? () => _stopMeasurement() : _startMeasurement,
                style: _measuring
                    ? FilledButton.styleFrom(
                        backgroundColor: scheme.errorContainer,
                        foregroundColor: scheme.onErrorContainer,
                      )
                    : null,
                icon: Icon(
                  _measuring ? Icons.stop_rounded : Icons.favorite_rounded,
                ),
                label: Text(
                  _measuring
                      ? l10n.t('pulse_stop_btn')
                      : l10n.t('pulse_start_btn'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _measuring ? null : _openManualBpmDialog,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.t('pulse_manual_btn')),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBluetoothCard(
    BuildContext context,
    CategoryTone pulseTone,
    CategoryTone bleTone,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isConnected = _bleConnState == 'connected';
    final isConnecting =
        _bleConnState == 'connecting' || _bleConnState == 'discovering';

    int? minBpm;
    int? maxBpm;
    int? avgBpm;
    if (_bleBpmHistory.isNotEmpty) {
      minBpm = _bleBpmHistory.reduce(math.min);
      maxBpm = _bleBpmHistory.reduce(math.max);
      final sum = _bleBpmHistory.fold<int>(0, (a, b) => a + b);
      avgBpm = (sum / _bleBpmHistory.length).round();
    }

    return ExpressiveSurface(
      color: scheme.surfaceContainerLow,
      showBorder: true,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        children: [
          // Connection status pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:
                  isConnected ? bleTone.container : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isConnected
                      ? Icons.bluetooth_connected_rounded
                      : (isConnecting || _bleScanning
                          ? Icons.bluetooth_searching_rounded
                          : Icons.bluetooth_rounded),
                  size: 16,
                  color: isConnected
                      ? bleTone.onContainer
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isConnected
                        ? l10n.tf('pulse_ble_connected_to', {
                            'device': _bleDeviceName ?? 'BLE HR',
                          })
                        : (isConnecting
                            ? l10n.t('pulse_ble_connecting')
                            : (_bleScanning
                                ? l10n.t('pulse_ble_scanning')
                                : l10n.t('pulse_ble_ready'))),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isConnected
                          ? bleTone.onContainer
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          if (isConnected || _bleCurrentBpm != null) ...[
            const SizedBox(height: 20),
            ScaleTransition(
              scale: _heartScale,
              child: Icon(
                Icons.favorite_rounded,
                size: 38,
                color: pulseTone.accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _bleCurrentBpm != null ? '$_bleCurrentBpm' : '--',
              style: AppTypography.tabular(
                theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  height: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'BPM · BLE 0x180D',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            if (_bleSensorContact == false) ...[
              const SizedBox(height: 8),
              Text(
                l10n.t('pulse_ble_no_contact'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Live BLE BPM sparkline
            Container(
              height: 92,
              width: double.infinity,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: CustomPaint(
                painter: _BleBpmSparklinePainter(
                  readings: _bleBpmHistory,
                  lineColor: pulseTone.accent,
                  gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            ),

            if (minBpm != null && avgBpm != null && maxBpm != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MiniStatPill(
                      label: l10n.t('pulse_ble_min'),
                      value: '$minBpm',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStatPill(
                      label: l10n.t('pulse_ble_avg'),
                      value: '$avgBpm',
                      highlightTone: pulseTone,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStatPill(
                      label: l10n.t('pulse_ble_max'),
                      value: '$maxBpm',
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            if (avgBpm != null || _bleCurrentBpm != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (_saving || _bleSavedResult)
                      ? null
                      : () => _saveBpmForToday(
                            avgBpm ?? _bleCurrentBpm!,
                            fromBle: true,
                          ),
                  icon: Icon(
                    _bleSavedResult
                        ? Icons.check_rounded
                        : Icons.bookmark_added_rounded,
                  ),
                  label: Text(
                    _bleSavedResult
                        ? l10n.t('pulse_saved_btn')
                        : l10n.tf('pulse_save_today_btn', {
                            'bpm': avgBpm ?? _bleCurrentBpm!,
                          }),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _disconnectBle,
                icon: const Icon(Icons.bluetooth_disabled_rounded, size: 18),
                label: Text(l10n.t('pulse_ble_disconnect')),
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isConnecting
                    ? null
                    : (_bleScanning ? _bleService.stopScan : _startBleScan),
                icon: Icon(
                  _bleScanning
                      ? Icons.stop_rounded
                      : Icons.bluetooth_searching_rounded,
                ),
                label: Text(
                  _bleScanning
                      ? l10n.t('pulse_ble_stop_scan')
                      : l10n.t('pulse_ble_scan_btn'),
                ),
              ),
            ),
          ],

          if (_bleErrorText != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _bleErrorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!_bleStatus.bluetoothEnabled && _bleStatus.supported) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _bleService.openBluetoothSettings,
                      icon: const Icon(Icons.bluetooth_rounded, size: 18),
                      label: Text(l10n.t('pulse_ble_open_bt')),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Discovered & Paired Watch/Strap Picker
          if (!isConnected && _bleDevices.isNotEmpty) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.t('pulse_ble_devices_title'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final dev in _bleDevices.take(8)) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: dev.advertisesHrService
                        ? pulseTone.accent.withValues(alpha: 0.6)
                        : scheme.outlineVariant,
                  ),
                ),
                child: ListTile(
                  dense: true,
                  leading: ExpressiveIconBadge(
                    icon: dev.advertisesHrService
                        ? Icons.monitor_heart_rounded
                        : Icons.watch_rounded,
                    backgroundColor: dev.advertisesHrService
                        ? pulseTone.container
                        : bleTone.container,
                    foregroundColor: dev.advertisesHrService
                        ? pulseTone.onContainer
                        : bleTone.onContainer,
                  ),
                  title: Text(
                    dev.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    dev.advertisesHrService
                        ? l10n.t('pulse_ble_hr_badge')
                        : (dev.isBonded
                            ? l10n.t('pulse_ble_paired_badge')
                            : dev.address),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dev.advertisesHrService
                          ? pulseTone.accent
                          : scheme.onSurfaceVariant,
                      fontWeight: dev.advertisesHrService
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed:
                        isConnecting ? null : () => _connectBleDevice(dev),
                    child: Text(l10n.t('pulse_ble_connect_btn')),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ManualPulseDialog extends StatefulWidget {
  const _ManualPulseDialog({required this.initialBpm});

  final int? initialBpm;

  @override
  State<_ManualPulseDialog> createState() => _ManualPulseDialogState();
}

class _ManualPulseDialogState extends State<_ManualPulseDialog> {
  late final TextEditingController _controller;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialBpm?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('pulse_manual_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.t('pulse_manual_sub'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.t('pulse_bpm_label'),
              suffixText: 'BPM',
              errorText: _validationError,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(_controller.text.trim());
            if (parsed == null || !DaylogValidators.isValidPulseBpm(parsed)) {
              setState(
                () => _validationError = l10n.t('pulse_invalid_range'),
              );
              return;
            }
            Navigator.of(context).pop(parsed);
          },
          child: Text(l10n.t('common_save')),
        ),
      ],
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({
    required this.label,
    required this.value,
    this.highlightTone,
  });

  final String label;
  final String value;
  final CategoryTone? highlightTone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: highlightTone?.container ?? scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: highlightTone?.onContainer ?? scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$value BPM',
            style: AppTypography.tabular(
              theme.textTheme.titleSmall?.copyWith(
                color: highlightTone?.onContainer ?? scheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({
    required this.step,
    required this.text,
    required this.tone,
  });

  final String step;
  final String text;
  final CategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: tone.container,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tone.onContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _PpgWaveformPainter extends CustomPainter {
  const _PpgWaveformPainter({
    required this.samples,
    required this.lineColor,
    required this.gridColor,
    required this.isActive,
  });

  final List<double> samples;
  final Color lineColor;
  final Color gridColor;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    final midY = size.height * 0.5;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), gridPaint);
    for (var i = 1; i < 4; i++) {
      final x = size.width * (i / 4);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    if (samples.length < 2) {
      final flatPaint = Paint()
        ..color = lineColor.withValues(alpha: isActive ? 0.45 : 0.25)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          Offset(12, midY), Offset(size.width - 12, midY), flatPaint);
      return;
    }

    final path = Path();
    final fillPath = Path();
    final count = samples.length;
    final dx = size.width / math.max(1, count - 1);
    final amp = size.height * 0.36;

    double yFor(int idx) => midY - (samples[idx].clamp(-1.0, 1.0) * amp);

    path.moveTo(0, yFor(0));
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(0, yFor(0));

    for (var i = 1; i < count; i++) {
      final prevX = (i - 1) * dx;
      final prevY = yFor(i - 1);
      final curX = i * dx;
      final curY = yFor(i);
      final ctrlX = (prevX + curX) * 0.5;
      path.quadraticBezierTo(prevX, prevY, ctrlX, (prevY + curY) * 0.5);
      fillPath.quadraticBezierTo(prevX, prevY, ctrlX, (prevY + curY) * 0.5);
    }
    final lastX = (count - 1) * dx;
    final lastY = yFor(count - 1);
    path.lineTo(lastX, lastY);
    fillPath.lineTo(lastX, lastY);
    fillPath.lineTo(lastX, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.26),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);

    canvas.drawCircle(Offset(lastX, lastY), 4.0, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _PpgWaveformPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.isActive != isActive;
  }
}

class _BleBpmSparklinePainter extends CustomPainter {
  const _BleBpmSparklinePainter({
    required this.readings,
    required this.lineColor,
    required this.gridColor,
  });

  final List<int> readings;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final midY = size.height * 0.5;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), gridPaint);

    if (readings.length < 2) {
      final flatPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.35)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          Offset(14, midY), Offset(size.width - 14, midY), flatPaint);
      return;
    }

    final minVal = readings.reduce(math.min) - 4;
    final maxVal = readings.reduce(math.max) + 4;
    final span = math.max(10, maxVal - minVal);
    const padY = 12.0;
    final usableH = size.height - padY * 2;
    final dx = size.width / math.max(1, readings.length - 1);

    double yFor(int i) {
      final norm = ((readings[i] - minVal) / span).clamp(0.0, 1.0);
      return size.height - padY - norm * usableH;
    }

    final path = Path()..moveTo(0, yFor(0));
    final fillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, yFor(0));

    for (var i = 1; i < readings.length; i++) {
      final x = i * dx;
      final y = yFor(i);
      path.lineTo(x, y);
      fillPath.lineTo(x, y);
    }
    final lastX = (readings.length - 1) * dx;
    final lastY = yFor(readings.length - 1);
    fillPath
      ..lineTo(lastX, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.24),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(Offset(lastX, lastY), 4.0, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _BleBpmSparklinePainter oldDelegate) {
    return oldDelegate.readings != readings ||
        oldDelegate.lineColor != lineColor;
  }
}
