package com.daylog.daylog

import android.content.Context
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Unified offline SharedPreferences backing store powering all 4 Daylog
 * Android Home Screen Widgets (Today Summary, Quick Hydration, Quick Mood,
 * and Energy & Habits).
 *
 * Maintains today's snapshot pushed from Flutter plus atomic pending offline
 * queues for hydration increments (+250/+500 ml) and 1-tap mood check-ins so
 * every widget responds instantaneously even while the app is closed.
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
    private const val KEY_WATER_DOUBLE_STEP_ML = "water_double_step_ml"
    private const val KEY_WATER_DOUBLE_STEP_LABEL = "water_double_step_label"
    private const val KEY_MOOD_SCORE = "mood_score"
    private const val KEY_MOOD_TEXT = "mood_text"
    private const val KEY_ACTIVITY_TEXT = "activity_text"
    private const val KEY_SLEEP_TEXT = "sleep_text"
    private const val KEY_STEPS_TEXT = "steps_text"
    private const val KEY_HABITS_TEXT = "habits_text"
    private const val KEY_INTAKE_TEXT = "intake_text"
    private const val KEY_BURN_TEXT = "burn_text"
    private const val KEY_HIDE_DETAILS = "hide_details"

    private const val KEY_LABEL_WATER = "label_water"
    private const val KEY_LABEL_MOOD = "label_mood"
    private const val KEY_LABEL_ACTIVITY = "label_activity"
    private const val KEY_LABEL_HABITS = "label_habits"
    private const val KEY_LABEL_LOG_TODAY = "label_log_today"
    private const val KEY_LABEL_LOGGED = "label_logged"
    private const val KEY_LABEL_NOT_LOGGED = "label_not_logged"
    private const val KEY_LABEL_PRIVATE = "label_private"
    private const val KEY_LABEL_ENERGY_HABITS = "label_energy_habits"
    private const val KEY_LABEL_INTAKE = "label_intake"
    private const val KEY_LABEL_BURN = "label_burn"
    private const val KEY_LABEL_IDEAS = "label_ideas"
    private const val KEY_LABEL_EST_ONLY = "label_est_only"

    private const val KEY_MOOD_LABEL_PREFIX = "mood_label_"

    private const val KEY_PENDING_WATER_DATE = "pending_water_date"
    private const val KEY_PENDING_WATER_ML = "pending_water_ml"
    private const val KEY_PENDING_MOOD_DATE = "pending_mood_date"
    private const val KEY_PENDING_MOOD_SCORE = "pending_mood_score"

    private const val ML_PER_FL_OZ = 29.5735

    data class WidgetDisplayState(
        val dateLabel: String,
        val statusLabel: String,
        val waterValue: String,
        val moodScore: Int,
        val moodValue: String,
        val activityValue: String,
        val sleepValue: String,
        val stepsValue: String,
        val habitsValue: String,
        val intakeValue: String,
        val burnValue: String,
        val hideDetails: Boolean,
        val waterLabel: String,
        val moodLabel: String,
        val activityLabel: String,
        val habitsLabel: String,
        val waterButtonLabel: String,
        val waterDoubleButtonLabel: String,
        val logButtonLabel: String,
        val energyTitleLabel: String,
        val intakeLabel: String,
        val burnLabel: String,
        val ideasButtonLabel: String,
        val estOnlyLabel: String,
        val privateLabel: String,
        val notLoggedLabel: String,
    )

    data class PendingWater(
        val dateKey: String,
        val deltaMl: Int,
    )

    data class PendingMood(
        val dateKey: String,
        val moodScore: Int,
    )

    fun todayDateKey(): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
    }

    private fun fallbackTodayLabel(): String {
        return SimpleDateFormat("EEE, MMM d", Locale.getDefault()).format(Date())
    }

    private fun defaultMoodLabel(score: Int): String = when (score) {
        1 -> "Very low"
        2 -> "Low"
        3 -> "Steady"
        4 -> "Good"
        5 -> "Great"
        else -> "—"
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
        (data["waterDoubleStepMl"] as? Number)?.let { editor.putInt(KEY_WATER_DOUBLE_STEP_ML, it.toInt().coerceIn(100, 2000)) }
        (data["waterDoubleStepLabel"] as? String)?.let { editor.putString(KEY_WATER_DOUBLE_STEP_LABEL, it) }
        (data["moodScore"] as? Number)?.let { editor.putInt(KEY_MOOD_SCORE, it.toInt().coerceIn(0, 5)) }
        (data["moodText"] as? String)?.let { editor.putString(KEY_MOOD_TEXT, it) }
        (data["activityText"] as? String)?.let { editor.putString(KEY_ACTIVITY_TEXT, it) }
        (data["sleepText"] as? String)?.let { editor.putString(KEY_SLEEP_TEXT, it) }
        (data["stepsText"] as? String)?.let { editor.putString(KEY_STEPS_TEXT, it) }
        (data["habitsText"] as? String)?.let { editor.putString(KEY_HABITS_TEXT, it) }
        (data["intakeText"] as? String)?.let { editor.putString(KEY_INTAKE_TEXT, it) }
        (data["burnText"] as? String)?.let { editor.putString(KEY_BURN_TEXT, it) }
        (data["hideDetails"] as? Boolean)?.let { editor.putBoolean(KEY_HIDE_DETAILS, it) }

        (data["labelWater"] as? String)?.let { editor.putString(KEY_LABEL_WATER, it) }
        (data["labelMood"] as? String)?.let { editor.putString(KEY_LABEL_MOOD, it) }
        (data["labelActivity"] as? String)?.let { editor.putString(KEY_LABEL_ACTIVITY, it) }
        (data["labelHabits"] as? String)?.let { editor.putString(KEY_LABEL_HABITS, it) }
        (data["labelLogToday"] as? String)?.let { editor.putString(KEY_LABEL_LOG_TODAY, it) }
        (data["labelLogged"] as? String)?.let { editor.putString(KEY_LABEL_LOGGED, it) }
        (data["labelNotLogged"] as? String)?.let { editor.putString(KEY_LABEL_NOT_LOGGED, it) }
        (data["labelPrivate"] as? String)?.let { editor.putString(KEY_LABEL_PRIVATE, it) }
        (data["labelEnergyHabits"] as? String)?.let { editor.putString(KEY_LABEL_ENERGY_HABITS, it) }
        (data["labelIntake"] as? String)?.let { editor.putString(KEY_LABEL_INTAKE, it) }
        (data["labelBurn"] as? String)?.let { editor.putString(KEY_LABEL_BURN, it) }
        (data["labelIdeas"] as? String)?.let { editor.putString(KEY_LABEL_IDEAS, it) }
        (data["labelEstOnly"] as? String)?.let { editor.putString(KEY_LABEL_EST_ONLY, it) }

        for (score in 1..5) {
            (data["moodLabel$score"] as? String)?.let {
                editor.putString("$KEY_MOOD_LABEL_PREFIX$score", it)
            }
        }

        editor.apply()
    }

    @Synchronized
    fun incrementPendingWater(context: Context, useDoubleStep: Boolean = false) {
        val p = prefs(context)
        val today = todayDateKey()
        val smallStep = p.getInt(KEY_WATER_STEP_ML, 250).coerceIn(50, 1000)
        val largeStep = p.getInt(KEY_WATER_DOUBLE_STEP_ML, smallStep * 2).coerceIn(100, 2000)
        val stepMl = if (useDoubleStep) largeStep else smallStep

        val storedDate = p.getString(KEY_DATE_KEY, null)
        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null)
        val currentPending = if (pendingDate == today) p.getInt(KEY_PENDING_WATER_ML, 0) else 0
        val nextPending = (currentPending + stepMl).coerceAtMost(20000)

        val editor = p.edit()
        if (storedDate != today) {
            resetForNewDay(editor, today)
        }
        editor.putBoolean(KEY_HAS_ENTRY, true)
        editor.putString(KEY_PENDING_WATER_DATE, today)
        editor.putInt(KEY_PENDING_WATER_ML, nextPending)
        editor.apply()
    }

    @Synchronized
    fun decrementPendingWater(context: Context): Boolean {
        val p = prefs(context)
        val today = todayDateKey()
        val smallStep = p.getInt(KEY_WATER_STEP_ML, 250).coerceIn(50, 1000)

        val storedDate = p.getString(KEY_DATE_KEY, null)
        val isToday = storedDate == today
        val baseTodayMl = if (isToday) p.getInt(KEY_BASE_WATER_ML, 0) else 0
        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null)
        val currentPending = if (pendingDate == today) p.getInt(KEY_PENDING_WATER_ML, 0) else 0
        val currentTotal = (baseTodayMl + currentPending).coerceAtLeast(0)
        if (currentTotal <= 0) return false

        val appliedDelta = -smallStep.coerceAtMost(currentTotal)
        val nextPending = currentPending + appliedDelta

        val editor = p.edit()
        if (!isToday) {
            resetForNewDay(editor, today)
        }
        editor.putString(KEY_PENDING_WATER_DATE, today)
        editor.putInt(KEY_PENDING_WATER_ML, nextPending)
        editor.apply()
        return true
    }

    @Synchronized
    fun setPendingMood(context: Context, score: Int) {
        if (score !in 1..5) return
        val p = prefs(context)
        val today = todayDateKey()
        val storedDate = p.getString(KEY_DATE_KEY, null)
        val label = p.getString("$KEY_MOOD_LABEL_PREFIX$score", null) ?: defaultMoodLabel(score)

        val editor = p.edit()
        if (storedDate != today) {
            resetForNewDay(editor, today)
        }
        editor.putBoolean(KEY_HAS_ENTRY, true)
        editor.putInt(KEY_MOOD_SCORE, score)
        editor.putString(KEY_MOOD_TEXT, label)
        editor.putString(KEY_PENDING_MOOD_DATE, today)
        editor.putInt(KEY_PENDING_MOOD_SCORE, score)
        editor.apply()
    }

    @Synchronized
    fun consumePendingWater(context: Context): PendingWater? {
        val p = prefs(context)
        val pendingDate = p.getString(KEY_PENDING_WATER_DATE, null) ?: return null
        val pendingMl = p.getInt(KEY_PENDING_WATER_ML, 0)
        if (pendingMl == 0) return null

        val storedDate = p.getString(KEY_DATE_KEY, null)
        val editor = p.edit()
        if (storedDate == pendingDate) {
            val baseWater = p.getInt(KEY_BASE_WATER_ML, 0)
            val updated = (baseWater + pendingMl).coerceIn(0, 20000)
            editor.putInt(KEY_BASE_WATER_ML, updated)
            if (updated > 0) {
                editor.putBoolean(KEY_HAS_ENTRY, true)
            }
        }
        editor.putInt(KEY_PENDING_WATER_ML, 0)
        editor.remove(KEY_PENDING_WATER_DATE)
        editor.apply()

        return PendingWater(dateKey = pendingDate, deltaMl = pendingMl)
    }

    @Synchronized
    fun consumePendingMood(context: Context): PendingMood? {
        val p = prefs(context)
        val pendingDate = p.getString(KEY_PENDING_MOOD_DATE, null) ?: return null
        val score = p.getInt(KEY_PENDING_MOOD_SCORE, 0)
        if (score !in 1..5) return null

        val editor = p.edit()
        editor.putInt(KEY_PENDING_MOOD_SCORE, 0)
        editor.remove(KEY_PENDING_MOOD_DATE)
        editor.apply()

        return PendingMood(dateKey = pendingDate, moodScore = score)
    }

    private fun resetForNewDay(
        editor: android.content.SharedPreferences.Editor,
        today: String,
    ) {
        editor.putString(KEY_DATE_KEY, today)
        editor.putString(KEY_DATE_LABEL, fallbackTodayLabel())
        editor.putInt(KEY_BASE_WATER_ML, 0)
        editor.putInt(KEY_MOOD_SCORE, 0)
        editor.putString(KEY_MOOD_TEXT, "—")
        editor.putString(KEY_ACTIVITY_TEXT, "—")
        editor.putString(KEY_SLEEP_TEXT, "—")
        editor.putString(KEY_STEPS_TEXT, "—")
        editor.putString(KEY_HABITS_TEXT, "—")
        editor.putString(KEY_INTAKE_TEXT, "—")
        editor.putString(KEY_BURN_TEXT, "—")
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
        val labelPrivate = p.getString(KEY_LABEL_PRIVATE, "Private") ?: "Private"
        val labelEnergyHabits = p.getString(KEY_LABEL_ENERGY_HABITS, "Energy & Habits") ?: "Energy & Habits"
        val labelIntake = p.getString(KEY_LABEL_INTAKE, "Intake") ?: "Intake"
        val labelBurn = p.getString(KEY_LABEL_BURN, "Burn") ?: "Burn"
        val labelIdeas = p.getString(KEY_LABEL_IDEAS, "Ideas") ?: "Ideas"
        val labelEstOnly = p.getString(KEY_LABEL_EST_ONLY, "Est. only") ?: "Est. only"

        val waterStepLabel = p.getString(KEY_WATER_STEP_LABEL, "+250 ml") ?: "+250 ml"
        val waterDoubleStepLabel = p.getString(KEY_WATER_DOUBLE_STEP_LABEL, "+500 ml") ?: "+500 ml"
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
        val totalWaterMl = (baseTodayMl + pendingTodayMl).coerceIn(0, 20000)

        val pendingMoodDate = p.getString(KEY_PENDING_MOOD_DATE, null)
        val effectiveMoodScore = when {
            pendingMoodDate == today && p.getInt(KEY_PENDING_MOOD_SCORE, 0) in 1..5 ->
                p.getInt(KEY_PENDING_MOOD_SCORE, 0)
            isToday -> p.getInt(KEY_MOOD_SCORE, 0).coerceIn(0, 5)
            else -> 0
        }

        val hasEntry = (isToday && p.getBoolean(KEY_HAS_ENTRY, false)) ||
            totalWaterMl > 0 ||
            effectiveMoodScore in 1..5

        if (hideDetails) {
            return WidgetDisplayState(
                dateLabel = dateLabel,
                statusLabel = labelPrivate,
                waterValue = "•••",
                moodScore = 0,
                moodValue = "•••",
                activityValue = "•••",
                sleepValue = "•••",
                stepsValue = "•••",
                habitsValue = "•••",
                intakeValue = "•••",
                burnValue = "•••",
                hideDetails = true,
                waterLabel = labelWater,
                moodLabel = labelMood,
                activityLabel = labelActivity,
                habitsLabel = labelHabits,
                waterButtonLabel = waterStepLabel,
                waterDoubleButtonLabel = waterDoubleStepLabel,
                logButtonLabel = labelLogToday,
                energyTitleLabel = labelEnergyHabits,
                intakeLabel = labelIntake,
                burnLabel = labelBurn,
                ideasButtonLabel = labelIdeas,
                estOnlyLabel = labelEstOnly,
                privateLabel = labelPrivate,
                notLoggedLabel = labelNotLogged,
            )
        }

        val waterValue = if (totalWaterMl > 0) formatWater(totalWaterMl, waterUnit) else "—"
        val moodValue = if (effectiveMoodScore in 1..5) {
            p.getString("$KEY_MOOD_LABEL_PREFIX$effectiveMoodScore", null)
                ?: (if (isToday) p.getString(KEY_MOOD_TEXT, null) else null)
                ?: defaultMoodLabel(effectiveMoodScore)
        } else {
            "—"
        }
        val activityValue = if (isToday) (p.getString(KEY_ACTIVITY_TEXT, "—") ?: "—") else "—"
        val sleepValue = if (isToday) (p.getString(KEY_SLEEP_TEXT, "—") ?: "—") else "—"
        val stepsValue = if (isToday) (p.getString(KEY_STEPS_TEXT, "—") ?: "—") else "—"
        val habitsValue = if (isToday) (p.getString(KEY_HABITS_TEXT, "—") ?: "—") else "—"
        val intakeValue = if (isToday) (p.getString(KEY_INTAKE_TEXT, "—") ?: "—") else "—"
        val burnValue = if (isToday) (p.getString(KEY_BURN_TEXT, "—") ?: "—") else "—"

        return WidgetDisplayState(
            dateLabel = dateLabel,
            statusLabel = if (hasEntry) labelLogged else labelNotLogged,
            waterValue = waterValue,
            moodScore = effectiveMoodScore,
            moodValue = moodValue,
            activityValue = activityValue,
            sleepValue = sleepValue,
            stepsValue = stepsValue,
            habitsValue = habitsValue,
            intakeValue = intakeValue,
            burnValue = burnValue,
            hideDetails = false,
            waterLabel = labelWater,
            moodLabel = labelMood,
            activityLabel = labelActivity,
            habitsLabel = labelHabits,
            waterButtonLabel = waterStepLabel,
            waterDoubleButtonLabel = waterDoubleStepLabel,
            logButtonLabel = labelLogToday,
            energyTitleLabel = labelEnergyHabits,
            intakeLabel = labelIntake,
            burnLabel = labelBurn,
            ideasButtonLabel = labelIdeas,
            estOnlyLabel = labelEstOnly,
            privateLabel = labelPrivate,
            notLoggedLabel = labelNotLogged,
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
