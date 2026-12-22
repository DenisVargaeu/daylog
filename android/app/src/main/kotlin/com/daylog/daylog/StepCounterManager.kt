package com.daylog.daylog

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

/**
 * 100% offline Android hardware step counter (`Sensor.TYPE_STEP_COUNTER`) manager.
 *
 * Tracks incremental daily steps strictly on-device with zero network access,
 * handling device reboots, midnight day rollovers, and low-power periodic
 * background snapshots via [AlarmManager].
 *
 * Note: Hardware step counting only captures steps taken while carrying the
 * phone itself (not steps tracked separately on a watch or without the phone).
 */
object StepCounterManager {
    const val ACTION_STEP_SNAPSHOT = "com.daylog.daylog.ACTION_STEP_SNAPSHOT"
    private const val PREFS_NAME = "daylog_step_counter_prefs"
    private const val KEY_ENABLED = "step_tracking_enabled"
    private const val KEY_LAST_SENSOR_TOTAL = "last_sensor_total"
    private const val KEY_DAILY_STEPS_JSON = "daily_steps_json"
    private const val REQ_CODE_PERIODIC_SNAPSHOT = 4301
    private const val REQ_CODE_MIDNIGHT_SNAPSHOT = 4302
    private const val MAX_RETAINED_DAYS = 90

    private val lock = Any()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun todayDateKey(): String {
        val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return fmt.format(Date())
    }

    fun isSensorAvailable(context: Context): Boolean {
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
            ?: return false
        return sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
    }

    fun hasPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACTIVITY_RECOGNITION,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun isEnabled(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_ENABLED, false)
    }

    fun setEnabled(context: Context, enabled: Boolean) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        synchronized(lock) {
            prefs.edit().putBoolean(KEY_ENABLED, enabled).apply()
            if (!enabled) {
                // Reset baseline so re-enabling later starts cleanly from the
                // sensor value at that moment instead of attributing paused time.
                prefs.edit().putLong(KEY_LAST_SENSOR_TOTAL, -1L).apply()
            }
        }
        if (enabled && hasPermission(context) && isSensorAvailable(context)) {
            scheduleSnapshots(context)
            captureOneShotReading(context)
        } else {
            cancelSnapshots(context)
        }
    }

    fun getDailyStepsMap(context: Context): Map<String, Int> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        synchronized(lock) {
            return parseDailySteps(prefs.getString(KEY_DAILY_STEPS_JSON, null))
        }
    }

    fun buildStatusMap(context: Context): Map<String, Any> {
        val today = todayDateKey()
        val daily = getDailyStepsMap(context)
        return mapOf(
            "sensorAvailable" to isSensorAvailable(context),
            "hasPermission" to hasPermission(context),
            "enabled" to isEnabled(context),
            "todayKey" to today,
            "todaySteps" to (daily[today] ?: 0),
            "dailySteps" to daily,
        )
    }

    /**
     * Records a raw cumulative `Sensor.TYPE_STEP_COUNTER` value (steps since
     * last device boot) and adds the positive delta to today's bucket.
     */
    fun recordSensorReading(context: Context, rawTotal: Long): Map<String, Int> {
        if (rawTotal < 0L) return getDailyStepsMap(context)
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        synchronized(lock) {
            if (!prefs.getBoolean(KEY_ENABLED, false)) {
                return parseDailySteps(prefs.getString(KEY_DAILY_STEPS_JSON, null))
            }

            val today = todayDateKey()
            val daily = parseDailySteps(prefs.getString(KEY_DAILY_STEPS_JSON, null))
                .toMutableMap()
            val lastTotal = prefs.getLong(KEY_LAST_SENSOR_TOTAL, -1L)

            val delta: Long = when {
                // First reading after enabling: establish baseline without
                // dumping steps accumulated since boot from earlier days.
                lastTotal < 0L -> 0L
                // Device rebooted: hardware counter reset to 0 after boot.
                rawTotal < lastTotal -> rawTotal
                else -> (rawTotal - lastTotal).coerceAtLeast(0L)
            }

            if (delta > 0L) {
                val updated = ((daily[today] ?: 0).toLong() + delta)
                    .coerceAtMost(250_000L)
                    .toInt()
                daily[today] = updated
            } else if (!daily.containsKey(today)) {
                // Ensure today key is not fabricated with 0 unless steps exist.
            }

            pruneOldEntries(daily)

            val jsonObj = JSONObject()
            for ((dateKey, steps) in daily) {
                if (steps > 0) {
                    jsonObj.put(dateKey, steps)
                }
            }

            prefs.edit()
                .putLong(KEY_LAST_SENSOR_TOTAL, rawTotal)
                .putString(KEY_DAILY_STEPS_JSON, jsonObj.toString())
                .apply()

            return daily.filterValues { it > 0 }
        }
    }

    /**
     * Performs a lightweight one-shot read of `Sensor.TYPE_STEP_COUNTER` and
     * immediately unregisters the listener to keep battery impact near zero.
     */
    fun captureOneShotReading(
        context: Context,
        onComplete: ((Map<String, Any>) -> Unit)? = null,
    ) {
        val appContext = context.applicationContext
        if (!isEnabled(appContext) ||
            !hasPermission(appContext) ||
            !isSensorAvailable(appContext)
        ) {
            onComplete?.invoke(buildStatusMap(appContext))
            return
        }

        val sm = appContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val sensor = sm?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (sm == null || sensor == null) {
            onComplete?.invoke(buildStatusMap(appContext))
            return
        }

        val finished = AtomicBoolean(false)
        lateinit var listener: SensorEventListener

        val timeoutRunnable = Runnable {
            if (finished.compareAndSet(false, true)) {
                try {
                    sm.unregisterListener(listener)
                } catch (_: Exception) {
                }
                onComplete?.invoke(buildStatusMap(appContext))
            }
        }

        listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                val value = event?.values?.firstOrNull()?.toLong() ?: return
                if (finished.compareAndSet(false, true)) {
                    mainHandler.removeCallbacks(timeoutRunnable)
                    try {
                        sm.unregisterListener(this)
                    } catch (_: Exception) {
                    }
                    recordSensorReading(appContext, value)
                    onComplete?.invoke(buildStatusMap(appContext))
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        val registered = try {
            sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL)
        } catch (_: Exception) {
            false
        }

        if (!registered) {
            if (finished.compareAndSet(false, true)) {
                onComplete?.invoke(buildStatusMap(appContext))
            }
            return
        }

        mainHandler.postDelayed(timeoutRunnable, 2500L)
    }

    fun scheduleSnapshots(context: Context) {
        val appContext = context.applicationContext
        if (!isEnabled(appContext) ||
            !hasPermission(appContext) ||
            !isSensorAvailable(appContext)
        ) {
            return
        }

        val alarmManager =
            appContext.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

        // 1. Battery-friendly inexact repeating snapshot every ~30 minutes.
        val periodicIntent = Intent(appContext, StepSnapshotReceiver::class.java).apply {
            action = ACTION_STEP_SNAPSHOT
        }
        val periodicPi = PendingIntent.getBroadcast(
            appContext,
            REQ_CODE_PERIODIC_SNAPSHOT,
            periodicIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.setInexactRepeating(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + AlarmManager.INTERVAL_HALF_HOUR,
            AlarmManager.INTERVAL_HALF_HOUR,
            periodicPi,
        )

        // 2. End-of-day snapshot near 23:55 to preserve the day's final count
        // right before midnight rollover.
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 23)
            set(Calendar.MINUTE, 55)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis() + 10_000L) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }
        val midnightIntent = Intent(appContext, StepSnapshotReceiver::class.java).apply {
            action = ACTION_STEP_SNAPSHOT
        }
        val midnightPi = PendingIntent.getBroadcast(
            appContext,
            REQ_CODE_MIDNIGHT_SNAPSHOT,
            midnightIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            cal.timeInMillis,
            midnightPi,
        )
    }

    fun cancelSnapshots(context: Context) {
        val appContext = context.applicationContext
        val alarmManager =
            appContext.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

        for (reqCode in listOf(REQ_CODE_PERIODIC_SNAPSHOT, REQ_CODE_MIDNIGHT_SNAPSHOT)) {
            val intent = Intent(appContext, StepSnapshotReceiver::class.java).apply {
                action = ACTION_STEP_SNAPSHOT
            }
            val pi = PendingIntent.getBroadcast(
                appContext,
                reqCode,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }
    }

    private fun parseDailySteps(raw: String?): Map<String, Int> {
        if (raw.isNullOrBlank()) return emptyMap()
        return try {
            val obj = JSONObject(raw)
            val result = mutableMapOf<String, Int>()
            val keys = obj.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                val value = obj.optInt(key, 0)
                if (key.length == 10 && value > 0) {
                    result[key] = value
                }
            }
            result
        } catch (_: Exception) {
            emptyMap()
        }
    }

    private fun pruneOldEntries(daily: MutableMap<String, Int>) {
        if (daily.size <= MAX_RETAINED_DAYS) return
        val sortedKeys = daily.keys.sorted()
        val toRemove = sortedKeys.take(daily.size - MAX_RETAINED_DAYS)
        for (k in toRemove) {
            daily.remove(k)
        }
    }
}

/**
 * Receives periodic snapshot alarms, device boot events, and date/time changes
 * to keep automatic offline daily step counting accurate.
 */
class StepSnapshotReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        when (action) {
            StepCounterManager.ACTION_STEP_SNAPSHOT,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> {
                if (!StepCounterManager.isEnabled(context) ||
                    !StepCounterManager.hasPermission(context) ||
                    !StepCounterManager.isSensorAvailable(context)
                ) {
                    return
                }
                val pending = goAsync()
                StepCounterManager.scheduleSnapshots(context)
                StepCounterManager.captureOneShotReading(context) {
                    pending.finish()
                }
            }
        }
    }
}
