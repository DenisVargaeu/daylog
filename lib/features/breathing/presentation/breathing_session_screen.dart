import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/daylog_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../pulse/data/ble_heart_rate_service.dart';
import '../domain/breathing_protocol.dart';

/// Full-screen landscape immersive blue breathing session with an optional
/// live Bluetooth LE Heart Rate (`0x180D`) sparkline along the bottom edge.
class BreathingSessionScreen extends StatefulWidget {
  const BreathingSessionScreen({
    super.key,
    required this.technique,
    required this.durationMinutes,
    required this.hapticsEnabled,
    this.bleService,
    this.initialDeviceName,
    this.initialBpm,
    this.lockLandscape = true,
  });

  final BreathingTechnique technique;
  final int durationMinutes;
  final bool hapticsEnabled;
  final BleHeartRateService? bleService;
  final String? initialDeviceName;
  final int? initialBpm;

  /// Locks Android orientation to landscape and hides system bars while active.
  /// Can be disabled in headless tests if desired.
  final bool lockLandscape;

  @override
  State<BreathingSessionScreen> createState() => _BreathingSessionScreenState();
}

class _BreathingSessionScreenState extends State<BreathingSessionScreen>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _platformChannel =
      MethodChannel('com.daylog.daylog/home_widget');

  late final Ticker _ticker;
  Duration? _lastTickElapsed;
  int _sessionElapsedMs = 0;
  bool _paused = false;
  late bool _hapticsEnabled = widget.hapticsEnabled;
  bool _finishedPopped = false;

  BreathingPhaseType? _lastPhase;
  int? _lastStepIndex;

  // Live BLE heart rate tracking
  StreamSubscription<BleHrEvent>? _bleSub;
  final List<BreathingHrSample> _hrSamples = [];
  int? _currentBpm;
  String? _deviceName;
  int _lastPulseTickMs = 0;

  int get _totalDurationSeconds => widget.durationMinutes * 60;

  @override
  void initState() {
    super.initState();
    _deviceName = widget.initialDeviceName;
    if (widget.initialBpm != null &&
        widget.initialBpm! >= 30 &&
        widget.initialBpm! <= 220) {
      _currentBpm = widget.initialBpm;
      _hrSamples.add(BreathingHrSample(elapsedMs: 0, bpm: widget.initialBpm!));
    }

    if (widget.lockLandscape) {
      _enterImmersiveLandscape();
    }
    _subscribeBle();

    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _enterImmersiveLandscape() async {
    try {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _platformChannel.invokeMethod<void>('setKeepScreenOn', true);
      }
    } catch (_) {}
  }

  Future<void> _restoreSystemUi() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _platformChannel.invokeMethod<void>('setKeepScreenOn', false);
      }
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(const []);
    } catch (_) {}
  }

  void _subscribeBle() {
    final ble = widget.bleService;
    if (ble == null) return;
    _bleSub = ble.eventStream().listen((event) {
      if (!mounted) return;
      if (event is BleHrMeasurementEvent) {
        setState(() {
          _currentBpm = event.bpm;
          _lastPulseTickMs = _sessionElapsedMs;
          _hrSamples.add(
            BreathingHrSample(elapsedMs: _sessionElapsedMs, bpm: event.bpm),
          );
          // Keep up to 600 points (10 min @ 1 Hz)
          if (_hrSamples.length > 600) {
            _hrSamples.removeAt(0);
          }
        });
      } else if (event is BleHrConnectionEvent) {
        setState(() {
          if (event.state == 'connected') {
            _deviceName = event.deviceName ?? _deviceName;
          } else if (event.state == 'disconnected') {
            _deviceName = null;
          }
        });
      }
    });
  }

  void _onTick(Duration elapsed) {
    if (_finishedPopped) return;
    if (_lastTickElapsed == null) {
      _lastTickElapsed = elapsed;
      return;
    }
    final deltaMs = (elapsed - _lastTickElapsed!).inMilliseconds;
    _lastTickElapsed = elapsed;
    if (_paused || deltaMs <= 0) return;

    final nextMs = _sessionElapsedMs + deltaMs;
    final snap = widget.technique.evaluate(
      elapsedMs: nextMs,
      totalDurationSeconds: _totalDurationSeconds,
    );

    if (_lastStepIndex != snap.stepIndex || _lastPhase != snap.phase) {
      _lastStepIndex = snap.stepIndex;
      _lastPhase = snap.phase;
      if (_hapticsEnabled && !snap.isComplete) {
        _triggerPhaseHaptic(snap.phase);
      }
    }

    setState(() {
      _sessionElapsedMs = nextMs;
    });

    if (snap.isComplete && !_finishedPopped) {
      _finishedPopped = true;
      if (_hapticsEnabled) {
        HapticFeedback.heavyImpact();
      }
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _finishSession();
      });
    }
  }

  void _triggerPhaseHaptic(BreathingPhaseType phase) {
    switch (phase) {
      case BreathingPhaseType.inhale:
        HapticFeedback.mediumImpact();
      case BreathingPhaseType.inhaleTopUp:
        HapticFeedback.lightImpact();
      case BreathingPhaseType.exhale:
        HapticFeedback.lightImpact();
      case BreathingPhaseType.holdIn:
      case BreathingPhaseType.holdOut:
        HapticFeedback.selectionClick();
    }
  }

  void _finishSession() {
    final snap = widget.technique.evaluate(
      elapsedMs: _sessionElapsedMs,
      totalDurationSeconds: _totalDurationSeconds,
    );
    final summary = BreathingSessionSummary.fromSamples(
      technique: widget.technique,
      elapsedSeconds: snap.elapsedSeconds,
      completedCycles: snap.completedCycles,
      samples: List<BreathingHrSample>.unmodifiable(_hrSamples),
      deviceName: _deviceName,
    );
    Navigator.of(context).pop(summary);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _bleSub?.cancel();
    if (widget.lockLandscape) {
      _restoreSystemUi();
    }
    super.dispose();
  }

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _phaseTitle(AppLocalizations l10n, BreathingPhaseType phase) {
    return switch (phase) {
      BreathingPhaseType.inhale => l10n.t('breath_phase_inhale'),
      BreathingPhaseType.inhaleTopUp => l10n.t('breath_phase_topup'),
      BreathingPhaseType.holdIn => l10n.t('breath_phase_hold'),
      BreathingPhaseType.exhale => l10n.t('breath_phase_exhale'),
      BreathingPhaseType.holdOut => l10n.t('breath_phase_rest'),
    };
  }

  String _phaseCue(AppLocalizations l10n, BreathingPhaseType phase) {
    return switch (phase) {
      BreathingPhaseType.inhale => l10n.t('breath_cue_inhale'),
      BreathingPhaseType.inhaleTopUp => l10n.t('breath_cue_topup'),
      BreathingPhaseType.holdIn => l10n.t('breath_cue_hold'),
      BreathingPhaseType.exhale => l10n.t('breath_cue_exhale'),
      BreathingPhaseType.holdOut => l10n.t('breath_cue_rest'),
    };
  }

  String _techniqueName(AppLocalizations l10n, BreathingTechnique t) {
    return switch (t) {
      BreathingTechnique.box => l10n.t('breath_tech_box'),
      BreathingTechnique.relax478 => l10n.t('breath_tech_478'),
      BreathingTechnique.coherent => l10n.t('breath_tech_coherent'),
      BreathingTechnique.physiologicalSigh => l10n.t('breath_tech_sigh'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reducedMotion = DaylogMotion.reduceMotion(context);
    final snap = widget.technique.evaluate(
      elapsedMs: _sessionElapsedMs,
      totalDurationSeconds: _totalDurationSeconds,
    );

    final expansion = reducedMotion ? 0.55 : snap.orbExpansion;
    final liveSummary = BreathingSessionSummary.fromSamples(
      technique: widget.technique,
      elapsedSeconds: snap.elapsedSeconds,
      completedCycles: snap.completedCycles,
      samples: _hrSamples,
      deviceName: _deviceName,
    );

    // Rich ocean-blue full-screen palette that subtly breathes in luminance
    final topColor = Color.lerp(
      const Color(0xFF04142B),
      const Color(0xFF092A57),
      expansion,
    )!;
    final midColor = Color.lerp(
      const Color(0xFF08254D),
      const Color(0xFF0E4A8C),
      expansion,
    )!;
    final bottomColor = Color.lerp(
      const Color(0xFF031024),
      const Color(0xFF072247),
      expansion,
    )!;

    final pulseFresh = (_sessionElapsedMs - _lastPulseTickMs).abs() < 420;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finishSession();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF04142B),
        body: AnimatedContainer(
          duration:
              reducedMotion ? Duration.zero : const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topColor, midColor, bottomColor],
              stops: const [0.0, 0.52, 1.0],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
              child: Column(
                children: [
                  // Top minimal translucent HUD
                  Row(
                    children: [
                      _BlueGlassPill(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.air_rounded,
                              size: 16,
                              color: Color(0xFF7DD3FC),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${_techniqueName(l10n, widget.technique)} · ${widget.technique.cadenceLabel}',
                              style: const TextStyle(
                                color: Color(0xFFE0F2FE),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: Color(0xFF38BDF8),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l10n.tf('breath_cycle_count', {
                                'count': '${snap.completedCycles + 1}',
                              }),
                              style: const TextStyle(
                                color: Color(0xFFBAE6FD),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      _BlueGlassPill(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: Color(0xFF7DD3FC),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatClock(snap.remainingTotalSeconds),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _BlueIconChip(
                        tooltip: l10n.t('breath_haptics'),
                        icon: _hapticsEnabled
                            ? Icons.vibration_rounded
                            : Icons.do_not_disturb_on_outlined,
                        active: _hapticsEnabled,
                        onTap: () =>
                            setState(() => _hapticsEnabled = !_hapticsEnabled),
                      ),
                      const SizedBox(width: 8),
                      _BlueIconChip(
                        tooltip: _paused
                            ? l10n.t('breath_resume')
                            : l10n.t('breath_pause'),
                        icon: _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        active: !_paused,
                        onTap: () => setState(() => _paused = !_paused),
                      ),
                      const SizedBox(width: 8),
                      _BlueIconChip(
                        tooltip: l10n.t('breath_end_session'),
                        icon: Icons.close_rounded,
                        active: false,
                        onTap: _finishSession,
                      ),
                    ],
                  ),

                  // Center spacious landscape breathing canvas
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 520;
                        final orbSize = math.min(
                          constraints.maxHeight * (isWide ? 0.90 : 0.52),
                          isWide
                              ? constraints.maxWidth * 0.36
                              : constraints.maxWidth * 0.58,
                        );

                        final orbWidget = SizedBox(
                          width: orbSize,
                          height: orbSize,
                          child: CustomPaint(
                            painter: _BlueBreathingOrbPainter(
                              expansion: expansion,
                              phase: snap.phase,
                              paused: _paused,
                            ),
                            child: Center(
                              child: Text(
                                _paused
                                    ? 'II'
                                    : '${snap.remainingPhaseSeconds}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: math.max(26, orbSize * 0.25),
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );

                        final cueWidget = Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: isWide
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            Text(
                              _paused
                                  ? l10n.t('breath_paused')
                                  : _phaseTitle(l10n, snap.phase),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isWide ? 36 : 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _phaseCue(l10n, snap.phase),
                              textAlign:
                                  isWide ? TextAlign.start : TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFBAE6FD),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: isWide ? 240 : 180,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: snap.overallProgress,
                                  minHeight: 6,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.14),
                                  valueColor: const AlwaysStoppedAnimation(
                                    Color(0xFF38BDF8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );

                        if (isWide) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Spacer(flex: 1),
                              orbWidget,
                              const SizedBox(width: 44),
                              Flexible(flex: 4, child: cueWidget),
                              const Spacer(flex: 1),
                            ],
                          );
                        }
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            orbWidget,
                            const SizedBox(height: 18),
                            cueWidget,
                          ],
                        );
                      },
                    ),
                  ),

                  // Bottom compact Live Heart Rate Sparkline Bar
                  _BottomHeartRateStrip(
                    currentBpm: _currentBpm,
                    deviceName: _deviceName,
                    samples: _hrSamples,
                    summary: liveSummary,
                    pulseFresh: pulseFresh,
                    breathExpansion: expansion,
                    phaseProgress: snap.phaseProgress,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlueGlassPill extends StatelessWidget {
  const _BlueGlassPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A2B5E).withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF7DD3FC).withValues(alpha: 0.24),
        ),
      ),
      child: child,
    );
  }
}

class _BlueIconChip extends StatelessWidget {
  const _BlueIconChip({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? const Color(0xFF0284C7).withValues(alpha: 0.45)
            : const Color(0xFF0A2B5E).withValues(alpha: 0.58),
        shape: CircleBorder(
          side: BorderSide(
            color:
                const Color(0xFF7DD3FC).withValues(alpha: active ? 0.5 : 0.24),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Bottom translucent ocean-blue strip displaying live BPM, mini live sparkline
/// chart, and real-time heart-rate delta during the breathing session.
class _BottomHeartRateStrip extends StatelessWidget {
  const _BottomHeartRateStrip({
    required this.currentBpm,
    required this.deviceName,
    required this.samples,
    required this.summary,
    required this.pulseFresh,
    required this.breathExpansion,
    required this.phaseProgress,
  });

  final int? currentBpm;
  final String? deviceName;
  final List<BreathingHrSample> samples;
  final BreathingSessionSummary summary;
  final bool pulseFresh;
  final double breathExpansion;
  final double phaseProgress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasHr = currentBpm != null || samples.isNotEmpty;
    final delta = summary.bpmDelta;

    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF051C3D).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF7DD3FC).withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        children: [
          // Left: Current BPM & sensor label
          SizedBox(
            width: 144,
            child: Row(
              children: [
                AnimatedScale(
                  scale: pulseFresh && hasHr ? 1.18 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: hasHr
                          ? const Color(0xFF0284C7).withValues(alpha: 0.42)
                          : Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasHr ? Icons.favorite_rounded : Icons.bluetooth_rounded,
                      size: 18,
                      color: hasHr
                          ? const Color(0xFF7DD3FC)
                          : const Color(0xFF93C5FD),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            currentBpm != null ? '$currentBpm' : '--',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'BPM',
                            style: TextStyle(
                              color: Color(0xFF7DD3FC),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        deviceName ?? l10n.t('breath_hr_no_sensor'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF93C5FD),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Center: Live Mini Heart Rate Chart (or tranquil breathing wave when idle)
          Expanded(
            child: CustomPaint(
              painter: LiveHeartRateChartPainter(
                samples: samples,
                fallbackWavePhase: phaseProgress,
                fallbackWaveAmplitude: breathExpansion,
              ),
              size: const Size(double.infinity, 56),
            ),
          ),

          const SizedBox(width: 14),

          // Right: Live BPM delta / average pill
          SizedBox(
            width: 126,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (delta != null && samples.length >= 2)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      color: delta <= 0
                          ? const Color(0xFF0EA5E9).withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      delta == 0
                          ? '0 BPM'
                          : '${delta > 0 ? '+' : ''}$delta BPM',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabular(
                        TextStyle(
                          color: delta <= 0
                              ? const Color(0xFF67E8F9)
                              : const Color(0xFFE0F2FE),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    hasHr
                        ? l10n.t('breath_hr_live')
                        : l10n.t('breath_hr_optional'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (summary.avgBpm != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.t('breath_hr_avg')} ${summary.avgBpm} · ${summary.minBpm}–${summary.maxBpm}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 10.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Smooth concentric blue liquid-glass orb painter synchronized with breathing.
class _BlueBreathingOrbPainter extends CustomPainter {
  const _BlueBreathingOrbPainter({
    required this.expansion,
    required this.phase,
    required this.paused,
  });

  final double expansion;
  final BreathingPhaseType phase;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2;
    final coreR = maxR * (0.34 + 0.36 * expansion);

    // Outer ambient luminous halo
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.30 + 0.16 * expansion),
          const Color(0xFF0284C7).withValues(alpha: 0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawCircle(center, maxR, haloPaint);

    // Three concentric soft ocean-blue petals/rings
    for (var i = 2; i >= 1; i--) {
      final ringR = coreR * (1.0 + i * (0.14 + 0.08 * expansion));
      final ringPaint = Paint()
        ..color = const Color(0xFF7DD3FC)
            .withValues(alpha: (0.16 - i * 0.04) * (paused ? 0.5 : 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, math.min(maxR * 0.96, ringR), ringPaint);
    }

    // Core luminous blue sphere with soft top-left specular highlight
    final spherePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.32, -0.35),
        radius: 0.95,
        colors: [
          Color(0xFFBAE6FD),
          Color(0xFF38BDF8),
          Color(0xFF0284C7),
          Color(0xFF0B3B78),
        ],
        stops: [0.0, 0.34, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: coreR));
    canvas.drawCircle(center, coreR, spherePaint);

    // Crisp liquid-glass rim
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, coreR, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _BlueBreathingOrbPainter oldDelegate) {
    return oldDelegate.expansion != expansion ||
        oldDelegate.phase != phase ||
        oldDelegate.paused != paused;
  }
}

/// Reusable 60 FPS mini live heart rate sparkline painter (used both in the
/// full-screen blue bottom bar and the post-session summary card).
class LiveHeartRateChartPainter extends CustomPainter {
  const LiveHeartRateChartPainter({
    required this.samples,
    this.fallbackWavePhase = 0.0,
    this.fallbackWaveAmplitude = 0.5,
    this.lineColor = const Color(0xFF7DD3FC),
    this.fillTopColor = const Color(0x5538BDF8),
  });

  final List<BreathingHrSample> samples;
  final double fallbackWavePhase;
  final double fallbackWaveAmplitude;
  final Color lineColor;
  final Color fillTopColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;

    // Subtle horizontal reference gridlines
    final gridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * 0.22),
      Offset(size.width, size.height * 0.22),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.78),
      Offset(size.width, size.height * 0.78),
      gridPaint,
    );

    // If no BLE HR data yet, draw a tranquil ocean-blue breathing wave
    if (samples.isEmpty) {
      final wavePath = Path();
      final midY = size.height * 0.52;
      final amp = size.height * (0.14 + 0.18 * fallbackWaveAmplitude);
      const steps = 48;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = t * size.width;
        final y = midY -
            math.sin((t * 2 * math.pi * 2.0) -
                    (fallbackWavePhase * math.pi * 2)) *
                amp;
        if (i == 0) {
          wavePath.moveTo(x, y);
        } else {
          wavePath.lineTo(x, y);
        }
      }
      final wavePaint = Paint()
        ..color = lineColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(wavePath, wavePaint);
      return;
    }

    // Show the last 90 samples for a crisp, readable real-time strip
    final visible =
        samples.length > 90 ? samples.sublist(samples.length - 90) : samples;

    var minBpm = visible.first.bpm;
    var maxBpm = visible.first.bpm;
    for (final s in visible) {
      if (s.bpm < minBpm) minBpm = s.bpm;
      if (s.bpm > maxBpm) maxBpm = s.bpm;
    }
    // Guarantee at least a 10 BPM vertical span so small drops look natural
    final pad = math.max(5.0, (maxBpm - minBpm) * 0.25);
    final low = minBpm - pad;
    final high = maxBpm + pad;
    final span = math.max(1.0, high - low);

    final points = <Offset>[];
    final count = visible.length;
    for (var i = 0; i < count; i++) {
      final x = count == 1 ? size.width * 0.5 : (i / (count - 1)) * size.width;
      final norm = ((visible[i].bpm - low) / span).clamp(0.0, 1.0);
      final y = size.height * (0.86 - norm * 0.72);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final ctrlX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(ctrlX, prev.dy, ctrlX, curr.dy, curr.dx, curr.dy);
    }

    // Soft glowing area fill under the heart-rate curve
    if (points.length >= 2) {
      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillTopColor, Colors.transparent],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);
    }

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    // Glowing live dot on latest BPM reading
    final last = points.last;
    canvas.drawCircle(
      last,
      6.5,
      Paint()..color = lineColor.withValues(alpha: 0.30),
    );
    canvas.drawCircle(last, 3.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant LiveHeartRateChartPainter oldDelegate) {
    return oldDelegate.samples.length != samples.length ||
        (samples.isNotEmpty &&
            oldDelegate.samples.isNotEmpty &&
            oldDelegate.samples.last.bpm != samples.last.bpm) ||
        oldDelegate.fallbackWavePhase != fallbackWavePhase ||
        oldDelegate.fallbackWaveAmplitude != fallbackWaveAmplitude;
  }
}
