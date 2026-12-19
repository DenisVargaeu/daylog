import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../shared/models/medication_item.dart';

/// Bridges Daylog's medication & supplement schedules to Android's native
/// offline [AlarmManager] / [NotificationManager] scheduler via MethodChannel.
///
/// Safe no-op on non-Android platforms and in headless widget tests.
class MedicationReminderService {
  const MedicationReminderService({
    MethodChannel? channel,
  }) : _channel = channel ?? _defaultChannel;

  static const MethodChannel _defaultChannel =
      MethodChannel('com.daylog.daylog/med_reminders');

  final MethodChannel _channel;

  Future<bool> hasNotificationPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// Serializes all active medications and syncs their pre-dose reminders
  /// with the native offline Android scheduler.
  Future<void> syncReminders(
    List<MedicationItem> medications, {
    required AppLocalizations l10n,
  }) async {
    final payload = buildSyncPayload(medications, l10n: l10n);
    try {
      await _channel.invokeMethod<bool>('syncReminders', jsonEncode(payload));
    } on MissingPluginException {
      // Headless / test environment without Android platform channel.
    } on PlatformException {
      // Ignore platform scheduling errors gracefully so journal saves never fail.
    }
  }

  static Map<String, dynamic> buildSyncPayload(
    List<MedicationItem> medications, {
    required AppLocalizations l10n,
  }) {
    return {
      'channelName': l10n.t('med_notif_channel_name'),
      'channelDescription': l10n.t('med_notif_channel_desc'),
      'items': [
        for (final med in medications)
          if (!med.isArchived && med.reminderEnabled)
            {
              'id': med.id,
              'name': med.name,
              'dosage': med.dosage ?? '',
              'notes': med.notes ?? '',
              'scheduleTimes': med.scheduleTimes,
              'daysOfWeek': med.daysOfWeek.toList()..sort(),
              'reminderEnabled': med.reminderEnabled,
              'reminderMinutesBefore': med.reminderMinutesBefore,
              'isTemporary': med.isTemporary,
              'startDateKey': med.startDateKey ?? '',
              'endDateKey': med.endDateKey ?? '',
              'isArchived': med.isArchived,
              'bodyTemplateLead': l10n.t('med_notif_body_lead'),
              'bodyTemplateNow': l10n.t('med_notif_body_now'),
            },
      ],
    };
  }
}

final medicationReminderServiceProvider = Provider<MedicationReminderService>(
  (ref) => const MedicationReminderService(),
);
