import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../shared/widgets/expressive_section.dart';
import '../../journal/data/journal_repository.dart';
import '../../pulse/data/ble_heart_rate_service.dart';
import '../domain/breathing_protocol.dart';
import 'breathing_session_screen.dart';
import 'manual_breathing_sheet.dart';

/// Material 3 Expressive setup, optional BLE Heart Rate pairing, and summary
/// studio for Daylog's full-screen blue landscape breathing sessions.
class BreathingScreen extends ConsumerStatefulWidget {
  const BreathingScreen({
    super.key,
    this.bleService,
    this.lockLandscapeInSession = true,
  });

  /// Injectable for widget tests; defaults to live [BleHeartRateService].
  final BleHeartRateService? bleService;

  /// Passed through to [BreathingSessionScreen.lockLandscape].
  final bool lockLandscapeInSession;

  @override
  ConsumerState<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends ConsumerState<BreathingScreen> {
  late final BleHeartRateService _bleService;
  StreamSubscription<BleHrEvent>? _bleSub;

  BreathingTechnique _technique = BreathingTechnique.box;
  int _durationMinutes = 2;
  bool _hapticsEnabled = true;

  // Optional BLE watch connection state
  BleHrStatus _bleStatus = const BleHrStatus();
  List<BleHrDevice> _bleDevices = const [];
  bool _bleScanning = false;
  String _bleConnState = 'disconnected';
  String? _bleDeviceName;
  int? _bleLiveBpm;

  // Most recent completed session summary
  BreathingSessionSummary? _lastSummary;
  bool _savingSummary = false;
  bool _savedSummary = false;

  @override
  void initState() {
    super.initState();
    _bleService = widget.bleService ?? BleHeartRateService();
    _initBle();
  }

  Future<void> _initBle() async {
    final status = await _bleService.getStatus();
    if (!mounted) return;
    setState(() {
      _bleStatus = status;
      _bleScanning = status.isScanning;
      _bleConnState = status.connectionState;
      _bleDeviceName = status.connectedDeviceName;
    });

    _bleSub = _bleService.eventStream().listen((event) {
      if (!mounted) return;
      if (event is BleHrDevicesEvent) {
        setState(() {
          _bleScanning = event.isScanning;
          _bleDevices = event.devices;
        });
      } else if (event is BleHrConnectionEvent) {
        setState(() {
          _bleConnState = event.state;
          _bleDeviceName = event.deviceName ?? _bleDeviceName;
          if (event.state == 'disconnected') {
            _bleLiveBpm = null;
          }
        });
      } else if (event is BleHrMeasurementEvent) {
        setState(() {
          _bleLiveBpm = event.bpm;
        });
      }
    });
  }

  Future<void> _scanBle() async {
    if (!_bleStatus.hasPermission) {
      final granted = await _bleService.requestPermission();
      final nextStatus = await _bleService.getStatus();
      if (!mounted) return;
      setState(() => _bleStatus = nextStatus);
      if (!granted) return;
    }
    final res = await _bleService.startScan();
    if (!mounted) return;
    if (res.started) {
      setState(() => _bleScanning = true);
    }
  }

  Future<void> _connectBle(BleHrDevice device) async {
    setState(() {
      _bleConnState = 'connecting';
      _bleDeviceName = device.name;
    });
    await _bleService.connect(address: device.address, name: device.name);
  }

  Future<void> _disconnectBle() async {
    await _bleService.disconnect();
    if (!mounted) return;
    setState(() {
      _bleConnState = 'disconnected';
      _bleDeviceName = null;
      _bleLiveBpm = null;
    });
  }

  Future<void> _startFullScreenSession() async {
    if (_bleScanning) {
      await _bleService.stopScan();
      if (mounted) setState(() => _bleScanning = false);
    }
    if (!mounted) return;

    final summary = await Navigator.of(context, rootNavigator: true)
        .push<BreathingSessionSummary>(
      MaterialPageRoute<BreathingSessionSummary>(
        fullscreenDialog: true,
        builder: (_) => BreathingSessionScreen(
          technique: _technique,
          durationMinutes: _durationMinutes,
          hapticsEnabled: _hapticsEnabled,
          bleService: _bleService,
          initialDeviceName:
              _bleConnState == 'connected' ? _bleDeviceName : null,
          initialBpm: _bleConnState == 'connected' ? _bleLiveBpm : null,
          lockLandscape: widget.lockLandscapeInSession,
        ),
      ),
    );

    if (!mounted || summary == null) return;
    if (summary.elapsedSeconds >= 5 || summary.hasHeartRateData) {
      setState(() {
        _lastSummary = summary;
        _savedSummary = false;
      });
    }
  }

  Future<void> _saveSummaryToToday() async {
    final summary = _lastSummary;
    if (summary == null || _savingSummary) return;

    setState(() => _savingSummary = true);
    try {
      final l10n = context.l10n;
      final repo = ref.read(journalRepositoryProvider);
      final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
      final durationMinutes =
          math.max(1, (summary.elapsedSeconds / 60).round());

      // Save breathing session as a calm activity entry
      final techTitle = _techniqueTitle(l10n, summary.technique);
      final delta = summary.bpmDelta;
      final detailNote = summary.hasHeartRateData && delta != null
          ? '$techTitle · ${summary.startBpm}→${summary.endBpm} BPM (${delta > 0 ? '+' : ''}$delta)'
          : '$techTitle (${summary.technique.cadenceLabel})';
      await repo.addActivity(
        todayKey,
        ActivityItem(
          type: ActivityType.breathing,
          durationMinutes: durationMinutes,
          intensity: ActivityIntensity.light,
          estimatedCalories: ActivityType.breathing.estimateCalories(
            durationMinutes,
            intensity: ActivityIntensity.light,
          ),
          note: detailNote,
        ),
      );

      // Save calm post-session resting BPM if BLE heart rate was captured
      final bpmToSave = summary.endBpm ?? summary.avgBpm;
      if (bpmToSave != null && bpmToSave >= 35 && bpmToSave <= 220) {
        await repo.setPulseBpmForDate(todayKey, bpmToSave);
      }

      // Add a non-intrusive calm tag while preserving existing day tags
      final existing = await repo.getRecordByDateKey(todayKey);
      final tags = List<String>.from(existing?.dayTags ?? const []);
      const calmTag = 'breathing';
      if (!tags.any((t) => t.toLowerCase() == calmTag)) {
        tags.add(calmTag);
        await repo.setDayTags(todayKey, tags);
      }

      if (!mounted) return;
      setState(() => _savedSummary = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('breath_saved_msg'))),
      );
    } finally {
      if (mounted) setState(() => _savingSummary = false);
    }
  }

  Future<void> _logManualBreathing() async {
    final entry = await ManualBreathingSheet.show(
      context,
      initialTechnique: _technique,
      initialDurationMinutes: _durationMinutes,
      initialPulseBpm: _bleLiveBpm,
    );
    if (entry == null || !mounted) return;

    final l10n = context.l10n;
    final repo = ref.read(journalRepositoryProvider);
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());

    await repo.addActivity(todayKey, entry.toActivityItem(l10n));
    if (entry.pulseBpm != null) {
      await repo.setPulseBpmForDate(todayKey, entry.pulseBpm);
    }
    final existing = await repo.getRecordByDateKey(todayKey);
    final tags = List<String>.from(existing?.dayTags ?? const []);
    const calmTag = 'breathing';
    if (!tags.any((t) => t.toLowerCase() == calmTag)) {
      tags.add(calmTag);
      await repo.setDayTags(todayKey, tags);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.t('breath_saved_msg'))),
    );
  }

  @override
  void dispose() {
    _bleSub?.cancel();
    if (_bleScanning) {
      _bleService.stopScan();
    }
    super.dispose();
  }

  String _techniqueTitle(AppLocalizations l10n, BreathingTechnique t) {
    return switch (t) {
      BreathingTechnique.box => l10n.t('breath_tech_box'),
      BreathingTechnique.relax478 => l10n.t('breath_tech_478'),
      BreathingTechnique.coherent => l10n.t('breath_tech_coherent'),
      BreathingTechnique.physiologicalSigh => l10n.t('breath_tech_sigh'),
    };
  }

  String _techniqueDesc(AppLocalizations l10n, BreathingTechnique t) {
    return switch (t) {
      BreathingTechnique.box => l10n.t('breath_tech_box_sub'),
      BreathingTechnique.relax478 => l10n.t('breath_tech_478_sub'),
      BreathingTechnique.coherent => l10n.t('breath_tech_coherent_sub'),
      BreathingTechnique.physiologicalSigh => l10n.t('breath_tech_sigh_sub'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('breath_title')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          // 1. Ocean-Blue Immersive Studio Banner
          DaylogStaggeredReveal(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF072247),
                    Color(0xFF0B3B78),
                    Color(0xFF0E569E),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.air_rounded,
                          color: Color(0xFF7DD3FC),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('breath_hero_title'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.t('breath_hero_sub'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFFBAE6FD),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF38BDF8),
                        foregroundColor: const Color(0xFF04142B),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _startFullScreenSession,
                      icon: const Icon(Icons.screen_rotation_rounded),
                      label: Text(
                        l10n.t('breath_start_landscape'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE0F2FE),
                        side: BorderSide(
                          color:
                              const Color(0xFF7DD3FC).withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _logManualBreathing,
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: Text(
                        l10n.t('breath_manual_open_btn'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Post-session Summary Card (if just completed a session)
          if (_lastSummary != null) ...[
            const SizedBox(height: 16),
            _BreathingSummaryCard(
              summary: _lastSummary!,
              techniqueTitle: _techniqueTitle(l10n, _lastSummary!.technique),
              saving: _savingSummary,
              saved: _savedSummary,
              onSave: _saveSummaryToToday,
            ),
          ],

          // 3. Breathing Technique Selector
          SectionHeader(
            title: l10n.t('breath_section_technique'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          Column(
            children: [
              for (final tech in BreathingTechnique.values) ...[
                _TechniqueTile(
                  title: _techniqueTitle(l10n, tech),
                  subtitle: _techniqueDesc(l10n, tech),
                  cadence: tech.cadenceLabel,
                  selected: _technique == tech,
                  onTap: () => setState(() => _technique = tech),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),

          // 4. Session Duration & Haptics
          SectionHeader(
            title: l10n.t('breath_section_duration'),
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
          ),
          ExpressiveSurface(
            color: scheme.surfaceContainerLow,
            showBorder: true,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mins
                        in BreathingTechnique.presetDurationsMinutes)
                      ChoiceChip(
                        label: Text('$mins ${l10n.t('breath_min_unit')}'),
                        selected: _durationMinutes == mins,
                        onSelected: (_) =>
                            setState(() => _durationMinutes = mins),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    Icons.vibration_rounded,
                    color: scheme.primary,
                  ),
                  title: Text(l10n.t('breath_haptics')),
                  subtitle: Text(l10n.t('breath_haptics_sub')),
                  value: _hapticsEnabled,
                  onChanged: (v) => setState(() => _hapticsEnabled = v),
                ),
              ],
            ),
          ),

          // 5. Optional Live BLE Heart Rate Watch Card
          SectionHeader(
            title: l10n.t('breath_section_ble'),
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          ),
          ExpressiveSurface(
            color: scheme.surfaceContainerLow,
            showBorder: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _bleConnState == 'connected'
                          ? Icons.bluetooth_connected_rounded
                          : Icons.watch_rounded,
                      color: const Color(0xFF0284C7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _bleConnState == 'connected'
                                ? (_bleDeviceName ??
                                    l10n.t('breath_ble_connected'))
                                : l10n.t('breath_ble_title'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _bleConnState == 'connected' && _bleLiveBpm != null
                                ? '$_bleLiveBpm BPM · ${l10n.t('breath_hr_live')}'
                                : l10n.t('breath_ble_sub'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_bleConnState == 'connected')
                      TextButton(
                        onPressed: _disconnectBle,
                        child: Text(l10n.t('breath_ble_disconnect')),
                      )
                    else
                      FilledButton.tonal(
                        onPressed: _bleScanning ? null : _scanBle,
                        child: Text(
                          _bleScanning
                              ? l10n.t('breath_ble_scanning')
                              : l10n.t('breath_ble_scan'),
                        ),
                      ),
                  ],
                ),
                if (_bleDevices.isNotEmpty && _bleConnState != 'connected') ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  for (final dev in _bleDevices.take(5))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bluetooth_rounded, size: 20),
                      title: Text(dev.name),
                      subtitle: Text(dev.address),
                      trailing: FilledButton.tonal(
                        onPressed: () => _connectBle(dev),
                        child: Text(l10n.t('breath_ble_connect')),
                      ),
                    ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),
          Text(
            l10n.t('breath_disclaimer'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TechniqueTile extends StatelessWidget {
  const _TechniqueTile({
    required this.title,
    required this.subtitle,
    required this.cadence,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String cadence;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: selected
          ? const Color(0xFF0284C7).withValues(alpha: 0.14)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? const Color(0xFF0284C7)
                  : scheme.outlineVariant.withValues(alpha: 0.6),
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF0284C7)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  cadence,
                  style: AppTypography.tabular(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreathingSummaryCard extends StatelessWidget {
  const _BreathingSummaryCard({
    required this.summary,
    required this.techniqueTitle,
    required this.saving,
    required this.saved,
    required this.onSave,
  });

  final BreathingSessionSummary summary;
  final String techniqueTitle;
  final bool saving;
  final bool saved;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mins = summary.elapsedSeconds ~/ 60;
    final secs = summary.elapsedSeconds % 60;
    final durationLabel = mins > 0 ? '${mins}m ${secs}s' : '${secs}s';
    final delta = summary.bpmDelta;

    return ExpressiveSurface(
      color: scheme.surfaceContainerLow,
      showBorder: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF0284C7)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.t('breath_summary_title'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$durationLabel · $techniqueTitle',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (summary.hasHeartRateData) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${summary.startBpm} → ${summary.endBpm} BPM',
                  style: AppTypography.tabular(
                    theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (delta != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      delta == 0
                          ? '0 BPM'
                          : '${delta > 0 ? '+' : ''}$delta BPM',
                      style: const TextStyle(
                        color: Color(0xFF0284C7),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  '${l10n.t('breath_hr_avg')} ${summary.avgBpm}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF072247),
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                painter: LiveHeartRateChartPainter(samples: summary.samples),
                size: const Size(double.infinity, 46),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: (saving || saved) ? null : onSave,
              icon: Icon(
                saved ? Icons.done_rounded : Icons.bookmark_add_outlined,
              ),
              label: Text(
                saved
                    ? l10n.t('breath_saved_btn')
                    : l10n.t('breath_save_today'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
