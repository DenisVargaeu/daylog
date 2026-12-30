package com.daylog.daylog

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * 100% offline Android daily weight/BMI trend summary notification scheduler.
 *
 * Uses native [AlarmManager] + [NotificationManager] with zero network access.
 * Delivers today's latest localized trend projection when the user logged a
 * weight today, or a calm prompt to log today's weight otherwise.
 */
object WeightGoalReminderScheduler {
    const val ACTION_WEIGHT_GOAL_SUMMARY =
        "com.daylog.daylog.ACTION_WEIGHT_GOAL_SUMMARY"

    private const val PREFS_NAME = "daylog_weight_goal_reminder_prefs"
    private const val KEY_PAYLOAD_JSON = "payload_json"
    private const val CHANNEL_ID = "daylog_weight_goal_summary"
    private const val REQUEST_CODE = 82401
    private const val NOTIFICATION_ID = 82402

    fun syncReminder(context: Context, payloadJson: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        cancelExistingAlarm(context)
        prefs.edit().putString(KEY_PAYLOAD_JSON, payloadJson).apply()
        reschedule(context)
    }

    fun reschedule(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        cancelExistingAlarm(context)

        val raw = prefs.getString(KEY_PAYLOAD_JSON, null) ?: return
        val root = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return
        }

        if (!root.optBoolean("enabled", false)) return

        val hour = root.optInt("hour", 20).coerceIn(0, 23)
        val minute = root.optInt("minute", 0).coerceIn(0, 59)
        val channelName = root.optString("channelName", "Weight & BMI Trend Summary")
        val channelDesc = root.optString(
            "channelDescription",
            "Optional offline daily trend summary for your personal weight or BMI goal",
        )
        ensureChannel(context, channelName, channelDesc)

        val triggerMillis = computeNextTriggerMillis(hour, minute, System.currentTimeMillis())
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

        val intent = Intent(context, WeightGoalReminderReceiver::class.java).apply {
            action = ACTION_WEIGHT_GOAL_SUMMARY
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            piFlags,
        )

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerMillis,
                        pendingIntent,
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerMillis,
                        pendingIntent,
                    )
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerMillis, pendingIntent)
        }
    }

    internal fun showSummaryNotification(context: Context) {
        if (!MedicationReminderScheduler.hasNotificationPermission(context)) return

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_PAYLOAD_JSON, null) ?: return
        val root = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return
        }
        if (!root.optBoolean("enabled", false)) return

        val channelName = root.optString("channelName", "Weight & BMI Trend Summary")
        val channelDesc = root.optString(
            "channelDescription",
            "Optional offline daily trend summary for your personal weight or BMI goal",
        )
        ensureChannel(context, channelName, channelDesc)

        val todayKey = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            .format(Calendar.getInstance().time)
        val loggedDateKey = root.optString("loggedDateKey", "")
        val loggedToday = loggedDateKey == todayKey

        val title = root.optString("title", "Daylog trend summary")
        val body = if (loggedToday) {
            root.optString("summaryBody", root.optString("unloggedBody", ""))
        } else {
            root.optString("unloggedBody", root.optString("summaryBody", ""))
        }.trim()
        if (body.isEmpty()) return

        val targetRoute = if (loggedToday) "/analytics" else "/journal"
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE, targetRoute)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val contentIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            launchIntent,
            piFlags,
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        nm.notify(NOTIFICATION_ID, notification)
    }

    private fun cancelExistingAlarm(context: Context) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, WeightGoalReminderReceiver::class.java).apply {
            action = ACTION_WEIGHT_GOAL_SUMMARY
        }
        val piFlags = PendingIntent.FLAG_NO_CREATE or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val existing = PendingIntent.getBroadcast(context, REQUEST_CODE, intent, piFlags)
        if (existing != null) {
            alarmManager.cancel(existing)
            existing.cancel()
        }
    }

    private fun computeNextTriggerMillis(hour: Int, minute: Int, nowMillis: Long): Long {
        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMillis
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (cal.timeInMillis <= nowMillis + 5_000L) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return cal.timeInMillis
    }

    private fun ensureChannel(context: Context, name: String, description: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            name,
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            this.description = description
        }
        nm.createNotificationChannel(channel)
    }
}

class WeightGoalReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            WeightGoalReminderScheduler.ACTION_WEIGHT_GOAL_SUMMARY -> {
                WeightGoalReminderScheduler.showSummaryNotification(context)
                WeightGoalReminderScheduler.reschedule(context)
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> {
                WeightGoalReminderScheduler.reschedule(context)
            }
        }
    }
}
