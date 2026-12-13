package com.daylog.daylog

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

/**
 * Native Material 3 Expressive Android Home Screen Widget for Daylog.
 *
 * Displays today's water, mood, movement, and habit summary with Material You
 * dynamic colors (Android 12+) and supports instant offline +250 ml logging.
 */
class DaylogHomeWidgetProvider : AppWidgetProvider() {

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
        if (intent.action == ACTION_ADD_WATER) {
            DaylogHomeWidgetStore.incrementPendingWater(context)
            updateAllWidgets(context)
            MainActivity.notifyWidgetWaterAdded()
        }
    }

    companion object {
        const val ACTION_ADD_WATER = "com.daylog.daylog.ACTION_WIDGET_ADD_WATER"
        const val EXTRA_ROUTE = "daylog_widget_route"

        private const val REQ_OPEN_HOME = 101
        private const val REQ_OPEN_JOURNAL = 102
        private const val REQ_ADD_WATER = 103

        fun updateAllWidgets(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val component = ComponentName(appContext, DaylogHomeWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            for (id in ids) {
                updateWidget(appContext, manager, id)
            }
        }

        fun canPinWidget(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context.applicationContext)
            return manager.isRequestPinAppWidgetSupported
        }

        fun requestPinWidget(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            if (!manager.isRequestPinAppWidgetSupported) return false
            val provider = ComponentName(appContext, DaylogHomeWidgetProvider::class.java)
            return manager.requestPinAppWidget(provider, null, null)
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val state = DaylogHomeWidgetStore.loadDisplayState(context)
            val views = RemoteViews(context.packageName, R.layout.daylog_home_widget)

            views.setTextViewText(R.id.widget_date, state.dateLabel)
            views.setTextViewText(R.id.widget_status_pill, state.statusLabel)

            views.setTextViewText(R.id.widget_water_value, state.waterValue)
            views.setTextViewText(R.id.widget_water_label, state.waterLabel)
            views.setTextViewText(R.id.widget_mood_value, state.moodValue)
            views.setTextViewText(R.id.widget_mood_label, state.moodLabel)
            views.setTextViewText(R.id.widget_activity_value, state.activityValue)
            views.setTextViewText(R.id.widget_activity_label, state.activityLabel)
            views.setTextViewText(R.id.widget_habits_value, state.habitsValue)
            views.setTextViewText(R.id.widget_habits_label, state.habitsLabel)

            views.setTextViewText(R.id.widget_btn_water, state.waterButtonLabel)
            views.setTextViewText(R.id.widget_btn_journal, state.logButtonLabel)

            val immutableFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }

            // Tapping header or metrics opens Home
            val homeIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_ROUTE, "/home")
            }
            val homePending = PendingIntent.getActivity(context, REQ_OPEN_HOME, homeIntent, immutableFlags)
            views.setOnClickPendingIntent(R.id.widget_header, homePending)
            views.setOnClickPendingIntent(R.id.widget_metrics_row, homePending)

            // Tapping "Log today" opens Daily Journal
            val journalIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_ROUTE, "/journal")
            }
            val journalPending = PendingIntent.getActivity(context, REQ_OPEN_JOURNAL, journalIntent, immutableFlags)
            views.setOnClickPendingIntent(R.id.widget_btn_journal, journalPending)

            // Tapping "+250 ml" triggers offline instant water increment broadcast
            val waterIntent = Intent(context, DaylogHomeWidgetProvider::class.java).apply {
                action = ACTION_ADD_WATER
            }
            val waterPending = PendingIntent.getBroadcast(context, REQ_ADD_WATER, waterIntent, immutableFlags)
            views.setOnClickPendingIntent(R.id.widget_btn_water, waterPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
