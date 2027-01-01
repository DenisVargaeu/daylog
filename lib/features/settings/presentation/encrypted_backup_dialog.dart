import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../data/encrypted_backup_service.dart';

/// Dedicated stateful dialog for setting a new `.dlbak` backup password
/// (with confirmation) or entering an existing password during restore.
///
/// Owns its [TextEditingController] instances cleanly so they are disposed
/// only after the closing animation unmounts.
class EncryptedBackupPasswordDialog extends StatefulWidget {
  const EncryptedBackupPasswordDialog._({required this.isExport});

  final bool isExport;

  static Future<String?> showForExport(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const EncryptedBackupPasswordDialog._(isExport: true),
    );
  }

  static Future<String?> showForImport(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const EncryptedBackupPasswordDialog._(isExport: false),
    );
  }

  @override
  State<EncryptedBackupPasswordDialog> createState() =>
      _EncryptedBackupPasswordDialogState();
}

class _EncryptedBackupPasswordDialogState
    extends State<EncryptedBackupPasswordDialog> {
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _obscure = true;
  String? _errorText;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final pass = _passwordCtrl.text;

    if (widget.isExport) {
      if (pass.length < EncryptedBackupService.minPasswordLength) {
        setState(() => _errorText = l10n.t('enc_backup_pass_too_short'));
        return;
      }
      if (pass != _confirmCtrl.text) {
        setState(() => _errorText = l10n.t('enc_backup_pass_mismatch'));
        return;
      }
    } else if (pass.isEmpty) {
      setState(() => _errorText = l10n.t('enc_backup_pass_required'));
      return;
    }

    Navigator.of(context).pop(pass);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AlertDialog(
      icon: Icon(
        widget.isExport
            ? Icons.enhanced_encryption_rounded
            : Icons.lock_open_rounded,
        color: scheme.primary,
      ),
      title: Text(
        widget.isExport
            ? l10n.t('enc_backup_export_dialog_title')
            : l10n.t('enc_backup_import_dialog_title'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isExport
                  ? l10n.t('enc_backup_export_dialog_sub')
                  : l10n.t('enc_backup_import_dialog_sub'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordCtrl,
              autofocus: true,
              obscureText: _obscure,
              textInputAction:
                  widget.isExport ? TextInputAction.next : TextInputAction.done,
              onSubmitted: widget.isExport ? null : (_) => _submit(),
              onChanged: (_) => setState(() => _errorText = null),
              decoration: InputDecoration(
                labelText: l10n.t('enc_backup_password_label'),
                suffixIcon: IconButton(
                  tooltip: l10n.t('enc_backup_toggle_visibility'),
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (widget.isExport) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onChanged: (_) => setState(() => _errorText = null),
                decoration: InputDecoration(
                  labelText: l10n.t('enc_backup_confirm_label'),
                ),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('common_cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            widget.isExport
                ? l10n.t('enc_backup_encrypt_btn')
                : l10n.t('enc_backup_decrypt_btn'),
          ),
        ),
      ],
    );
  }
}
