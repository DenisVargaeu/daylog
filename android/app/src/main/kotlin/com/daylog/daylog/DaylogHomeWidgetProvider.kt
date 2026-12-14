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
 * Primary 4×2 Daylog Today Summary Android Home Screen Widget.
 *
 * Also hosts shared helpers to refresh and pin all 4 Daylog widgets
 * (`summary`, `water`, `mood`, `energy`).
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
            DaylogHomeWidgetStore.incrementPendingWater(context, useDoubleStep = false)
            updateAllWidgetTypes(context)
            MainActivity.notifyWidgetDataChanged()
        }
    }

    companion object {
        const val ACTION_ADD_WATER = "com.daylog.daylog.ACTION_WIDGET_ADD_WATER"
        const val EXTRA_ROUTE = "daylog_widget_route"

        private const val REQ_OPEN_HOME = 101
        private const val REQ_OPEN_JOURNAL = 102
        private const val REQ_ADD_WATER = 103

        fun immutableFlags(): Int {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        }

        fun openRoutePendingIntent(
            context: Context,
            route: String,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_ROUTE, route)
            }
            return PendingIntent.getActivity(context, requestCode, intent, immutableFlags())
        }

        /** Updates every active instance of all 4 Daylog home screen widgets. */
        fun updateAllWidgetTypes(context: Context) {
            updateAllWidgets(context)
            DaylogWaterWidgetProvider.updateAllWidgets(context)
            DaylogMoodWidgetProvider.updateAllWidgets(context)
            DaylogEnergyWidgetProvider.updateAllWidgets(context)
        }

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

        fun requestPinWidget(context: Context, widgetType: String = "summary"): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            if (!manager.isRequestPinAppWidgetSupported) return false

            val providerClass = when (widgetType) {
                "water" -> DaylogWaterWidgetProvider::class.java
                "mood" -> DaylogMoodWidgetProvider::class.java
                "energy" -> DaylogEnergyWidgetProvider::class.java
                else -> DaylogHomeWidgetProvider::class.java
            }
            val provider = ComponentName(appContext, providerClass)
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

            val homePending = openRoutePendingIntent(context, "/home", REQ_OPEN_HOME)
            views.setOnClickPendingIntent(R.id.widget_header, homePending)
            views.setOnClickPendingIntent(R.id.widget_metrics_row, homePending)

            val journalPending = openRoutePendingIntent(context, "/journal", REQ_OPEN_JOURNAL)
            views.setOnClickPendingIntent(R.id.widget_btn_journal, journalPending)

            val waterIntent = Intent(context, DaylogHomeWidgetProvider::class.java).apply {
                action = ACTION_ADD_WATER
            }
            val waterPending = PendingIntent.getBroadcast(
                context,
                REQ_ADD_WATER,
                waterIntent,
                immutableFlags(),
            )
            views.setOnClickPendingIntent(R.id.widget_btn_water, waterPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
