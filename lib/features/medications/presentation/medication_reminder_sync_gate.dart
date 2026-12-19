import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../shared/models/medication_item.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/medication_reminder_service.dart';

/// Invisible root gate that keeps Android's offline [AlarmManager] medication
/// reminders synchronized whenever active medications or app language change.
class MedicationReminderSyncGate extends ConsumerStatefulWidget {
  const MedicationReminderSyncGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<MedicationReminderSyncGate> createState() =>
      _MedicationReminderSyncGateState();
}

class _MedicationReminderSyncGateState
    extends ConsumerState<MedicationReminderSyncGate> {
  String? _lastSignature;

  void _syncIfNeeded(List<MedicationItem> meds, Locale locale) {
    final sig =
        '${locale.languageCode}|${meds.map((m) => '${m.id}:${m.hashCode}').join(',')}';
    if (sig == _lastSignature) return;
    _lastSignature = sig;
    final service = ref.read(medicationReminderServiceProvider);
    final l10n = AppLocalizations(locale);
    service.syncReminders(meds, l10n: l10n);
  }

  @override
  Widget build(BuildContext context) {
    final medsAsync = ref.watch(activeMedicationsProvider);
    final locale = ref.watch(userPreferencesProvider).language.locale;
    final meds = medsAsync.valueOrNull;
    if (meds != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncIfNeeded(meds, locale);
      });
    }
    return widget.child;
  }
}
