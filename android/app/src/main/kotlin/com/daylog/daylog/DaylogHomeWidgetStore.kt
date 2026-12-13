package com.daylog.daylog

import android.content.Context
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Offline SharedPreferences backing store for the Daylog Android Home Screen Widget.
 *
 * Keeps a lightweight snapshot of today's summary pushed from Flutter plus an atomic
 * pending hydration delta so tapping "+250 ml" on the home screen works instantly
 * even while the app is closed, then syncs cleanly into Drift/SQLite on next launch.
 */
object DaylogHomeWidgetStore {
    private const val PREFS_NAME = "daylog_home_widget_prefs"

    private const val KEY_DATE_KEY = "date_key"
    private const val KEY_DATE_LABEL = "date_label"
    private const val KEY_HAS_ENTRY = "has_entry"
    private const val KEY_BASE_WATER_ML = "base_water_ml"
    private const val KEY_WATER_UNIT = "water_unit"
    private const val KEY_WATER_STEP_ML = "water_step_ml"
    private const val KEY_WATER_STEP_LABEL = "water_step_label"
    private const val KEY_MOOD_TEXT = "mood_text"
    private const val KEY_ACTIVITY_TEXT = "activity_text"
    private const val KEY_HABITS_TEXT = "habits_text"
    private const val KEY_HIDE_DETAILS = "hide_details"

    private const val KEY_LABEL_WATER = "label_water"
    private const val KEY_LABEL_MOOD = "label_mood"
    private const val KEY_LABEL_ACTIVITY = "label_activity"
    private const val KEY_LABEL_HABITS = "label_habits"
    private const val KEY_LABEL_LOG_TODAY = "label_log_today"
    private const val KEY_LABEL_LOGGED = "label_logged"
    private const val KEY_LABEL_NOT_LOGGED = "label_not_logged"
    private const val KEY_LABEL_PRIVATE = "label_private"

    private const val KEY_PENDING_WATER_DATE = "pending_water_date"
    private const val KEY_PENDING_WATER_ML = "pending_water_ml"

    private const val ML_PER_FL_OZ = 29.5735

    data class WidgetDisplayState(
        val dateLabel: String,
        val statusLabel: String,
        val waterValue: String,
        val moodValue: String,
        val activityValue: String,
        val habitsValue: String,
        val waterLabel: String,
        val moodLabel: String,
        val activityLabel: String,
        val habitsLabel: String,
        val waterButtonLabel: String,
        val logButtonLabel: String,
    )

    data class PendingWater(
        val dateKey: String,
        val deltaMl: Int,
    )

    fun todayDateKey(): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
    }

    private fun fallbackTodayLabel(): String {
        return SimpleDateFormat("EEE, MMM d", Locale.getDefault()).format(Date())
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun saveSnapshot(context: Context, data: Map<String, Any?>) {
        val p = prefs(context)
        val editor = p.edit()

        (data["dateKey"] as? String)?.let { editor.putString(KEY_DATE_KEY, it) }
        (data["dateLabel"] as? String)?.let { editor.putString(KEY_DATE_LABEL, it) }
        (data["hasEntry"] as? Boolean)?.let { editor.putBoolean(KEY_HAS_ENTRY, it) }
        (data["waterMl"] as? Number)?.let { editor.putInt(KEY_BASE_WATER_ML, it.toInt().coerceAtLeast(0)) }
        (data["waterUnit"] as? String)?.let { editor.putString(KEY_WATER_UNIT, it) }
        (data["waterStepMl"] as? Number)?.let { editor.putInt(KEY_WATER_STEP_ML, it.toInt().coerceIn(50, 1000)) }
        (data["waterStepLabel"] as? String)?.let { editor.putString(KEY_WATER_STEP_LABEL, it) }
        (data["moodText"] as? String)?.let { editor.putString(KEY_MOOD_TEXT, it) }
        (data["activityText"] as? String)?.let { editor.putString(KEY_ACTIVITY_TEXT, it) }
        (data["habitsText"] as? String)?.let { editor.putString(KEY_HABITS_TEXT, it) }
        (data["hideDetails"] as? Boolean)?.let { editor.putBoolean(KEY_HIDE_DETAILS, it) }

        (data["labelWater"] as? String)?.let { editor.putString(KEY_LABEL_WATER, it) }
        (data["labelMood"] as? String)?.let { editor.putString(KEY_LABEL_MOOD, it) }
        (data["labelActivity"] as? String)?.let { editor.putString(KEY_LABEL_ACTIVITY, it) }
        (data["labelHabits"] as? String)?.let { editor.putString(KEY_LABEL_HABITS, it) }
        (data["labelLogToday"] as? String)?.let { editor.putString(KEY_LABEL_LOG_TODAY, it) }
        (data["labelLogged"] as? String)?.let { editor.putString(KEY_LABEL_LOGGED, it) }
        (data["labelNotLogged"] as? String)?.let { editor.putString(KEY_LABEL_NOT_LOGGED, it) }
        (data["labelPrivate"] as? String)?.let { editor.putString(KEY_LABEL_PRIVATE, it) }

        editor.apply()
    }

    @Synchronized
    fun incrementPendingWater(context: Context) {
        val p = prefs(context)
        val today = todayDateKey()
        val stepMl = p.getInt(KEY_WATER_STEP_ML, 250).coerceIn(50, 1000)
        val storedDate = p.getString(KEY_DATE_KEY, null)
        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null)
        val currentPending = if (pendingDate == today) p.getInt(KEY_PENDING_WATER_ML, 0) else 0
        val nextPending = (currentPending + stepMl).coerceAtMost(20000)

        val editor = p.edit()
        if (storedDate != today) {
            // New day since last Flutter sync: start today cleanly.
            editor.putString(KEY_DATE_KEY, today)
            editor.putString(KEY_DATE_LABEL, fallbackTodayLabel())
            editor.putInt(KEY_BASE_WATER_ML, 0)
            editor.putString(KEY_MOOD_TEXT, "—")
            editor.putString(KEY_ACTIVITY_TEXT, "—")
            editor.putString(KEY_HABITS_TEXT, "—")
        }
        editor.putBoolean(KEY_HAS_ENTRY, true)
        editor.putString(KEY_PENDING_WATER_DATE, today)
        editor.putInt(KEY_PENDING_WATER_ML, nextPending)
        editor.apply()
    }

    @Synchronized
    fun consumePendingWater(context: Context): PendingWater? {
        val p = prefs(context)
        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null) ?: return null
        val pendingMl = p.getInt(KEY_PENDING_WATER_ML, 0)
        if (pendingMl <= 0) return null

        val storedDate = p.getString(KEY_DATE_KEY, null)
        val editor = p.edit()
        if (storedDate == pendingDate) {
            val baseWater = p.getInt(KEY_BASE_WATER_ML, 0)
            editor.putInt(KEY_BASE_WATER_ML, (baseWater + pendingMl).coerceAtMost(20000))
            editor.putBoolean(KEY_HAS_ENTRY, true)
        }
        editor.putInt(KEY_PENDING_WATER_ML, 0)
        editor.remove(KEY_PENDING_WATER_DATE)
        editor.apply()

        return PendingWater(dateKey = pendingDate, deltaMl = pendingMl)
    }

    @Synchronized
    fun loadDisplayState(context: Context): WidgetDisplayState {
        val p = prefs(context)
        val today = todayDateKey()
        val storedDate = p.getString(KEY_DATE_KEY, null)
        val isToday = storedDate == today

        val labelWater = p.getString(KEY_LABEL_WATER, "Water") ?: "Water"
        val labelMood = p.getString(KEY_LABEL_MOOD, "Mood") ?: "Mood"
        val labelActivity = p.getString(KEY_LABEL_ACTIVITY, "Activity") ?: "Activity"
        val labelHabits = p.getString(KEY_LABEL_HABITS, "Habits") ?: "Habits"
        val labelLogToday = p.getString(KEY_LABEL_LOG_TODAY, "Log today") ?: "Log today"
        val labelLogged = p.getString(KEY_LABEL_LOGGED, "Logged today") ?: "Logged today"
        val labelNotLogged = p.getString(KEY_LABEL_NOT_LOGGED, "Not logged yet") ?: "Not logged yet"
        val labelPrivate = p.getString(KEY_LABEL_PRIVATE, "Locked") ?: "Locked"
        val waterStepLabel = p.getString(KEY_WATER_STEP_LABEL, "+250 ml") ?: "+250 ml"
        val waterUnit = p.getString(KEY_WATER_UNIT, "ml") ?: "ml"
        val hideDetails = p.getBoolean(KEY_HIDE_DETAILS, false)

        val dateLabel = if (isToday) {
            p.getString(KEY_DATE_LABEL, null)?.takeIf { it.isNotBlank() } ?: fallbackTodayLabel()
        } else {
            fallbackTodayLabel()
        }

        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null)
        val pendingTodayMl = if (pendingDate == today) p.getInt(KEY_PENDING_WATER_ML, 0) else 0
        val baseTodayMl = if (isToday) p.getInt(KEY_BASE_WATER_ML, 0) else 0
        val totalWaterMl = (baseTodayMl + pendingTodayMl).coerceAtMost(20000)

        val hasEntry = (isToday && p.getBoolean(KEY_HAS_ENTRY, false)) || totalWaterMl > 0

        if (hideDetails) {
            return WidgetDisplayState(
                dateLabel = dateLabel,
                statusLabel = labelPrivate,
                waterValue = "•••",
                moodValue = "•••",
                activityValue = "•••",
                habitsValue = "•••",
                waterLabel = labelWater,
                moodLabel = labelMood,
                activityLabel = labelActivity,
                habitsLabel = labelHabits,
                waterButtonLabel = waterStepLabel,
                logButtonLabel = labelLogToday,
            )
        }

        val waterValue = if (totalWaterMl > 0) formatWater(totalWaterMl, waterUnit) else "—"
        val moodValue = if (isToday) (p.getString(KEY_MOOD_TEXT, "—") ?: "—") else "—"
        val activityValue = if (isToday) (p.getString(KEY_ACTIVITY_TEXT, "—") ?: "—") else "—"
        val habitsValue = if (isToday) (p.getString(KEY_HABITS_TEXT, "—") ?: "—") else "—"

        return WidgetDisplayState(
            dateLabel = dateLabel,
            statusLabel = if (hasEntry) labelLogged else labelNotLogged,
            waterValue = waterValue,
            moodValue = moodValue,
            activityValue = activityValue,
            habitsValue = habitsValue,
            waterLabel = labelWater,
            moodLabel = labelMood,
            activityLabel = labelActivity,
            habitsLabel = labelHabits,
            waterButtonLabel = waterStepLabel,
            logButtonLabel = labelLogToday,
        )
    }

    private fun formatWater(ml: Int, unit: String): String {
        if (unit == "flOz") {
            val oz = (ml / ML_PER_FL_OZ).roundToInt()
            return "$oz fl oz"
        }
        return if (ml >= 1000) {
            val liters = ml / 1000.0
            val formatted = if (ml % 100 == 0) {
                String.format(Locale.US, "%.1f", liters)
            } else {
                String.format(Locale.US, "%.2f", liters)
            }
            "$formatted L"
        } else {
            "$ml ml"
        }
    }
}
