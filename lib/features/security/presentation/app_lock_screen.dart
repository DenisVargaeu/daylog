import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../shared/widgets/daylog_logo.dart';
import '../data/app_lock_service.dart';

/// Root lifecycle observer & overlay that locks Daylog on launch and whenever
/// the app moves to the background while App Lock is enabled.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(appLockProvider.notifier).onAppBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(appLockProvider);

    return Stack(
      children: [
        widget.child,
        if (lockState.shouldShowLockScreen)
          const Positioned.fill(
            child: _AppLockScreen(),
          ),
      ],
    );
  }
}

class _AppLockScreen extends ConsumerStatefulWidget {
  const _AppLockScreen();

  @override
  ConsumerState<_AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<_AppLockScreen> {
  String _pin = '';
  bool _hasError = false;
  bool _biometricTriggered = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _syncCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybePromptBiometrics();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _syncCooldown() {
    final remaining =
        ref.read(appLockProvider.notifier).remainingLockoutSeconds();
    if (remaining <= 0) {
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
      _cooldownSeconds = 0;
      return;
    }
    _cooldownSeconds = remaining;
    _cooldownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _cooldownTimer?.cancel();
        return;
      }
      final next = ref.read(appLockProvider.notifier).remainingLockoutSeconds();
      setState(() {
        _cooldownSeconds = next;
        if (next <= 0) {
          _cooldownTimer?.cancel();
          _cooldownTimer = null;
        }
      });
    });
  }

  Future<void> _maybePromptBiometrics() async {
    if (!mounted || _biometricTriggered) return;
    final state = ref.read(appLockProvider);
    if (!state.biometricEnabled) return;
    _biometricTriggered = true;
    await _triggerBiometrics();
  }

  Future<void> _triggerBiometrics() async {
    final reason = context.l10n.t('lock_biometric_reason');
    await ref.read(appLockProvider.notifier).unlockWithBiometrics(reason);
  }

  void _onDigit(String digit) {
    final targetLength = ref.read(appLockProvider).pinLength;
    if (_cooldownSeconds > 0 || _pin.length >= targetLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _hasError = false;
      _pin += digit;
    });

    if (_pin.length == targetLength) {
      final unlocked = ref.read(appLockProvider.notifier).unlockWithPin(_pin);
      if (!unlocked) {
        HapticFeedback.heavyImpact();
        setState(() {
          _hasError = true;
          _pin = '';
          _syncCooldown();
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _hasError = false;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final lockState = ref.watch(appLockProvider);

    return PopScope(
      canPop: false,
      child: Material(
        color: scheme.surface,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const DaylogLogo(size: 64, useThemeColors: false),
                    const SizedBox(height: 18),
                    Text(
                      l10n.t('lock_screen_title'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _cooldownSeconds > 0
                          ? l10n.tf(
                              'lock_cooldown_wait',
                              {'seconds': '$_cooldownSeconds'},
                            )
                          : (_hasError
                              ? l10n.t('lock_wrong_pin')
                              : l10n.tf(
                                  'lock_enter_pin_n',
                                  {'digits': '${lockState.pinLength}'},
                                )),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color:
                            _hasError ? scheme.error : scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 26),
                    PinDotsIndicator(
                      length: lockState.pinLength,
                      filled: _pin.length,
                      isError: _hasError,
                    ),
                    const SizedBox(height: 32),
                    PinNumberPad(
                      onDigit: _onDigit,
                      onBackspace: _onBackspace,
                      canBackspace: _pin.isNotEmpty,
                      showBiometric: lockState.biometricEnabled,
                      onBiometric: _triggerBiometrics,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated 4-dot indicator for PIN entry and setup screens.
class PinDotsIndicator extends StatelessWidget {
  const PinDotsIndicator({
    super.key,
    required this.length,
    required this.filled,
    this.isError = false,
  });

  final int length;
  final int filled;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < length; i++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            width: i < filled ? 18 : 15,
            height: i < filled ? 18 : 15,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isError
                  ? scheme.error
                  : (i < filled ? scheme.primary : Colors.transparent),
              border: Border.all(
                width: 2,
                color: isError
                    ? scheme.error
                    : (i < filled ? scheme.primary : scheme.outline),
              ),
            ),
          ),
          if (i < length - 1) SizedBox(width: length > 4 ? 14 : 18),
        ],
      ],
    );
  }
}

/// Tactile Material 3 Expressive circular numeric keypad.
class PinNumberPad extends StatelessWidget {
  const PinNumberPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.canBackspace,
    this.showBiometric = false,
    this.onBiometric,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool canBackspace;
  final bool showBiometric;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ]) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final digit in row)
                _PadKey(
                  label: digit,
                  onTap: () => onDigit(digit),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (showBiometric && onBiometric != null)
              _PadActionKey(
                icon: Icons.fingerprint_rounded,
                tooltip: context.l10n.t('lock_use_biometrics'),
                onTap: onBiometric!,
              )
            else
              const SizedBox(width: 72, height: 72),
            _PadKey(label: '0', onTap: () => onDigit('0')),
            _PadActionKey(
              icon: Icons.backspace_outlined,
              tooltip: context.l10n.t('common_delete'),
              onTap: canBackspace ? onBackspace : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: scheme.surfaceContainerHigh,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PadActionKey extends StatelessWidget {
  const _PadActionKey({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: SizedBox(
        width: 72,
        height: 72,
        child: Material(
          color: onTap != null
              ? scheme.secondaryContainer.withValues(alpha: 0.7)
              : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: Icon(
                icon,
                size: 26,
                color: onTap != null
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
