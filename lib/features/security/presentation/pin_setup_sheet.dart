import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/app_localizations.dart';
import '../data/app_lock_service.dart';
import 'app_lock_screen.dart';

/// Modal sheet for creating a new 4-digit PIN (enter + confirm) or verifying
/// the current PIN before changing/disabling App Lock.
class PinSetupSheet extends StatefulWidget {
  const PinSetupSheet._({
    required this.isVerifyOnly,
    this.verifyCallback,
  });

  final bool isVerifyOnly;
  final bool Function(String pin)? verifyCallback;

  /// Prompts the user to choose and confirm a new 4-digit PIN.
  /// Returns the confirmed PIN or `null` if cancelled.
  static Future<String?> showCreate(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const PinSetupSheet._(isVerifyOnly: false),
    );
  }

  /// Prompts the user to enter their current 4-digit PIN.
  /// Returns `true` if verified, or `false`/`null` if cancelled.
  static Future<bool> showVerify(
    BuildContext context, {
    required bool Function(String pin) verify,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PinSetupSheet._(
        isVerifyOnly: true,
        verifyCallback: verify,
      ),
    );
    return result == true;
  }

  @override
  State<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<PinSetupSheet> {
  String _currentInput = '';
  String? _firstPin;
  String? _errorKey;

  void _onDigit(String digit) {
    if (_currentInput.length >= AppLockService.pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorKey = null;
      _currentInput += digit;
    });

    if (_currentInput.length < AppLockService.pinLength) return;

    if (widget.isVerifyOnly) {
      final ok = widget.verifyCallback?.call(_currentInput) ?? false;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _errorKey = 'lock_wrong_pin';
          _currentInput = '';
        });
      }
      return;
    }

    if (_firstPin == null) {
      setState(() {
        _firstPin = _currentInput;
        _currentInput = '';
      });
    } else if (_firstPin == _currentInput) {
      Navigator.of(context).pop(_currentInput);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorKey = 'lock_pin_mismatch';
        _firstPin = null;
        _currentInput = '';
      });
    }
  }

  void _onBackspace() {
    if (_currentInput.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorKey = null;
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    final title = widget.isVerifyOnly
        ? l10n.t('lock_verify_current_pin')
        : (_firstPin == null
            ? l10n.t('lock_create_pin_title')
            : l10n.t('lock_confirm_pin_title'));

    final subtitle = _errorKey != null
        ? l10n.t(_errorKey!)
        : (widget.isVerifyOnly
            ? l10n.t('lock_enter_pin')
            : (_firstPin == null
                ? l10n.t('lock_create_pin_sub')
                : l10n.t('lock_confirm_pin_sub')));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.t('common_cancel')),
              ),
            ],
          ),
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: _errorKey != null ? scheme.error : scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          PinDotsIndicator(
            length: AppLockService.pinLength,
            filled: _currentInput.length,
            isError: _errorKey != null,
          ),
          const SizedBox(height: 28),
          PinNumberPad(
            onDigit: _onDigit,
            onBackspace: _onBackspace,
            canBackspace: _currentInput.isNotEmpty,
          ),
        ],
      ),
    );
  }
}
