package com.daylog.daylog

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Compact 4×1 Quick Mood Check-In Android Home Screen Widget.
 *
 * Lets users tap any of the 5 neutral mood levels directly on the home screen
 * to log today's mood offline, immediately syncing across all widgets and into
 * SQLite on next launch/resume.
 */
class DaylogMoodWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_SET_MOOD) {
            val score = intent.getIntExtra(EXTRA_MOOD_SCORE, 0)
            if (score in 1..5) {
                DaylogHomeWidgetStore.setPendingMood(context, score)
                DaylogHomeWidgetProvider.updateAllWidgetTypes(context)
                MainActivity.notifyWidgetDataChanged()
            }
        }
    }

    companion object {
        const val ACTION_SET_MOOD = "com.daylog.daylog.ACTION_MOOD_WIDGET_SET"
        const val EXTRA_MOOD_SCORE = "mood_score"

        private const val REQ_MOOD_OPEN = 300
        private const val REQ_MOOD_BASE = 301

        private val moodButtonIds = intArrayOf(
            R.id.mood_btn_1,
            R.id.mood_btn_2,
            R.id.mood_btn_3,
            R.id.mood_btn_4,
            R.id.mood_btn_5,
        )

        fun updateAllWidgets(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val component = ComponentName(appContext, DaylogMoodWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            for (id in ids) {
                updateWidget(appContext, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val state = DaylogHomeWidgetStore.loadDisplayState(context)
            val views = RemoteViews(context.packageName, R.layout.daylog_mood_widget)

            views.setTextViewText(R.id.mood_widget_title, state.moodLabel)
            val statusText = when {
                state.hideDetails -> state.privateLabel
                state.moodScore in 1..5 -> state.moodValue
                else -> state.notLoggedLabel
            }
            views.setTextViewText(R.id.mood_widget_status, statusText)

            val openJournal = DaylogHomeWidgetProvider.openRoutePendingIntent(
                context,
                "/journal",
                REQ_MOOD_OPEN,
            )
            views.setOnClickPendingIntent(R.id.mood_widget_header, openJournal)

            val flags = DaylogHomeWidgetProvider.immutableFlags()
            for (idx in moodButtonIds.indices) {
                val score = idx + 1
                val viewId = moodButtonIds[idx]
                val isSelected = !state.hideDetails && state.moodScore == score
                views.setInt(
                    viewId,
                    "setBackgroundResource",
                    if (isSelected) {
                        R.drawable.widget_mood_btn_selected
                    } else {
                        R.drawable.widget_mood_btn_bg
                    },
                )

                val moodIntent = Intent(context, DaylogMoodWidgetProvider::class.java).apply {
                    action = ACTION_SET_MOOD
                    putExtra(EXTRA_MOOD_SCORE, score)
                }
                val pending = PendingIntent.getBroadcast(
                    context,
                    REQ_MOOD_BASE + score,
                    moodIntent,
                    flags,
                )
                views.setOnClickPendingIntent(viewId, pending)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
