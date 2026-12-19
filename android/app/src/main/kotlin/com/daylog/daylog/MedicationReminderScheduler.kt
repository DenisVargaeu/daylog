package com.daylog.daylog

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * 100% offline Android medication & supplement reminder scheduler.
 *
 * Uses native [AlarmManager] + [NotificationManager] with zero network access.
 * Automatically respects weekday schedules, pre-dose lead times (e.g. 20 min
 * before), and temporary course start/end dates (e.g. 7-day illness course).
 */
object MedicationReminderScheduler {
    const val ACTION_MEDICATION_REMINDER =
        "com.daylog.daylog.ACTION_MEDICATION_REMINDER"
    private const val PREFS_NAME = "daylog_med_reminders_prefs"
    private const val KEY_REMINDERS_JSON = "reminders_json"
    private const val KEY_SCHEDULED_IDS = "scheduled_request_codes"
    private const val CHANNEL_ID = "daylog_medication_reminders"

    private const val EXTRA_MED_ID = "med_id"
    private const val EXTRA_MED_NAME = "med_name"
    private const val EXTRA_DOSAGE = "med_dosage"
    private const val EXTRA_NOTES = "med_notes"
    private const val EXTRA_SCHEDULED_TIME = "scheduled_time"
    private const val EXTRA_LEAD_MINUTES = "lead_minutes"
    private const val EXTRA_BODY_TEXT = "body_text"
    private const val EXTRA_CHANNEL_NAME = "channel_name"

    fun hasNotificationPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun syncReminders(context: Context, payloadJson: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        cancelExistingAlarms(context, prefs)
        prefs.edit().putString(KEY_REMINDERS_JSON, payloadJson).apply()
        rescheduleAll(context)
    }

    fun rescheduleAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        cancelExistingAlarms(context, prefs)

        val raw = prefs.getString(KEY_REMINDERS_JSON, null) ?: return
        val root = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return
        }

        val channelName = root.optString("channelName", "Medications & Supplements")
        val channelDesc = root.optString(
            "channelDescription",
            "Offline pre-dose reminders for your scheduled medications and supplements",
        )
        ensureChannel(context, channelName, channelDesc)

        val items = root.optJSONArray("items") ?: JSONArray()
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val nowMillis = System.currentTimeMillis()
        val scheduledCodes = mutableSetOf<String>()

        for (i in 0 until items.length()) {
            val item = items.optJSONObject(i) ?: continue
            if (!item.optBoolean("reminderEnabled", false)) continue
            if (item.optBoolean("isArchived", false)) continue

            val medId = item.optInt("id", -1)
            val name = item.optString("name", "").trim()
            if (medId <= 0 || name.isEmpty()) continue

            val dosage = item.optString("dosage", "").trim()
            val notes = item.optString("notes", "").trim()
            val leadMinutes = item.optInt("reminderMinutesBefore", 20).coerceIn(0, 180)
            val isTemporary = item.optBoolean("isTemporary", false)
            val startDateKey = item.optString("startDateKey", "").trim().ifEmpty { null }
            val endDateKey = item.optString("endDateKey", "").trim().ifEmpty { null }
            val bodyTemplateLead =
                item.optString("bodyTemplateLead", "In {min} min ({time})")
            val bodyTemplateNow =
                item.optString("bodyTemplateNow", "Scheduled for {time}")

            val daysArray = item.optJSONArray("daysOfWeek") ?: JSONArray()
            val allowedDays = mutableSetOf<Int>()
            for (d in 0 until daysArray.length()) {
                val dayNum = daysArray.optInt(d, -1)
                if (dayNum in 1..7) allowedDays.add(dayNum)
            }
            if (allowedDays.isEmpty()) {
                allowedDays.addAll(listOf(1, 2, 3, 4, 5, 6, 7))
            }

            val timesArray = item.optJSONArray("scheduleTimes") ?: JSONArray()
            for (t in 0 until timesArray.length()) {
                val timeStr = timesArray.optString(t, "").trim()
                val triggerMillis = computeNextTriggerMillis(
                    timeStr = timeStr,
                    leadMinutes = leadMinutes,
                    allowedIsoDays = allowedDays,
                    isTemporary = isTemporary,
                    startDateKey = startDateKey,
                    endDateKey = endDateKey,
                    nowMillis = nowMillis,
                ) ?: continue

                val requestCode = buildRequestCode(medId, t)
                val bodyText = buildBodyText(
                    leadMinutes = leadMinutes,
                    scheduledTime = timeStr,
                    dosage = dosage,
                    notes = notes,
                    bodyTemplateLead = bodyTemplateLead,
                    bodyTemplateNow = bodyTemplateNow,
                )

                val intent = Intent(context, MedicationReminderReceiver::class.java).apply {
                    action = ACTION_MEDICATION_REMINDER
                    putExtra(EXTRA_MED_ID, medId)
                    putExtra(EXTRA_MED_NAME, name)
                    putExtra(EXTRA_DOSAGE, dosage)
                    putExtra(EXTRA_NOTES, notes)
                    putExtra(EXTRA_SCHEDULED_TIME, timeStr)
                    putExtra(EXTRA_LEAD_MINUTES, leadMinutes)
                    putExtra(EXTRA_BODY_TEXT, bodyText)
                    putExtra(EXTRA_CHANNEL_NAME, channelName)
                }

                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )

                scheduleSingleAlarm(alarmManager, triggerMillis, pendingIntent)
                scheduledCodes.add(requestCode.toString())
            }
        }

        prefs.edit().putStringSet(KEY_SCHEDULED_IDS, scheduledCodes).apply()
    }

    private fun scheduleSingleAlarm(
        alarmManager: AlarmManager,
        triggerAtMillis: Long,
        pendingIntent: PendingIntent,
    ) {
        val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
        try {
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent,
            )
        }
    }

    private fun cancelExistingAlarms(
        context: Context,
        prefs: android.content.SharedPreferences,
    ) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val existing = prefs.getStringSet(KEY_SCHEDULED_IDS, emptySet()) ?: emptySet()
        for (codeStr in existing) {
            val code = codeStr.toIntOrNull() ?: continue
            val intent = Intent(context, MedicationReminderReceiver::class.java).apply {
                action = ACTION_MEDICATION_REMINDER
            }
            val pi = PendingIntent.getBroadcast(
                context,
                code,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }
        prefs.edit().remove(KEY_SCHEDULED_IDS).apply()
    }

    internal fun showNotification(context: Context, intent: Intent) {
        if (!hasNotificationPermission(context)) return

        val medId = intent.getIntExtra(EXTRA_MED_ID, 1)
        val medName = intent.getStringExtra(EXTRA_MED_NAME) ?: return
        val scheduledTime = intent.getStringExtra(EXTRA_SCHEDULED_TIME) ?: ""
        val bodyText = intent.getStringExtra(EXTRA_BODY_TEXT) ?: scheduledTime
        val channelName =
            intent.getStringExtra(EXTRA_CHANNEL_NAME) ?: "Medications & Supplements"

        ensureChannel(context, channelName, "")

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE, "/more/medications")
        }
        val contentIntent = PendingIntent.getActivity(
            context,
            medId * 100 + scheduledTime.hashCode().and(0x3F),
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(medName)
            .setContentText(bodyText)
            .setStyle(NotificationCompat.BigTextStyle().bigText(bodyText))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        val nm =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
        val notifId = (medId * 31 + scheduledTime.hashCode()) and 0x7FFFFFFF
        nm.notify(notifId, notification)
    }

    private fun ensureChannel(
        context: Context,
        name: String,
        description: String,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            name,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            if (description.isNotEmpty()) {
                this.description = description
            }
            enableVibration(true)
        }
        nm.createNotificationChannel(channel)
    }

    private fun buildRequestCode(medId: Int, slotIndex: Int): Int {
        return (medId * 100 + slotIndex).coerceAtLeast(1)
    }

    private fun buildBodyText(
        leadMinutes: Int,
        scheduledTime: String,
        dosage: String,
        notes: String,
        bodyTemplateLead: String,
        bodyTemplateNow: String,
    ): String {
        val timing = if (leadMinutes > 0) {
            bodyTemplateLead
                .replace("{min}", leadMinutes.toString())
                .replace("{time}", scheduledTime)
        } else {
            bodyTemplateNow.replace("{time}", scheduledTime)
        }
        val parts = mutableListOf(timing)
        if (dosage.isNotEmpty()) parts.add(dosage)
        if (notes.isNotEmpty()) parts.add(notes)
        return parts.joinToString(" · ")
    }

    private fun computeNextTriggerMillis(
        timeStr: String,
        leadMinutes: Int,
        allowedIsoDays: Set<Int>,
        isTemporary: Boolean,
        startDateKey: String?,
        endDateKey: String?,
        nowMillis: Long,
    ): Long? {
        val parts = timeStr.split(":")
        if (parts.size != 2) return null
        val hour = parts[0].toIntOrNull() ?: return null
        val minute = parts[1].toIntOrNull() ?: return null
        if (hour !in 0..23 || minute !in 0..59) return null

        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        for (offset in 0..370) {
            val dayCal = (cal.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, offset)
            }
            val dateKey = dateFmt.format(dayCal.time)
            if (isTemporary) {
                if (endDateKey != null && dateKey > endDateKey) return null
                if (startDateKey != null && dateKey < startDateKey) continue
            }

            // Convert Calendar.DAY_OF_WEEK (Sun=1..Sat=7) -> ISO (Mon=1..Sun=7).
            val calDow = dayCal.get(Calendar.DAY_OF_WEEK)
            val isoDow = if (calDow == Calendar.SUNDAY) 7 else calDow - 1
            if (!allowedIsoDays.contains(isoDow)) continue

            val triggerCal = (dayCal.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                add(Calendar.MINUTE, -leadMinutes)
            }
            if (triggerCal.timeInMillis > nowMillis + 1500L) {
                return triggerCal.timeInMillis
            }
        }
        return null
    }
}

class MedicationReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            MedicationReminderScheduler.ACTION_MEDICATION_REMINDER -> {
                MedicationReminderScheduler.showNotification(context, intent)
                // Automatically schedule the next occurrence (respecting weekdays & end date).
                MedicationReminderScheduler.rescheduleAll(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> {
                MedicationReminderScheduler.rescheduleAll(context)
            }
        }
    }
}
