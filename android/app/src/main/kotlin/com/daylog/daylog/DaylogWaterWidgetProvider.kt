package com.daylog.daylog

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Compact 2×2 Quick Hydration Android Home Screen Widget with instant offline
 * `+250 ml` and `+500 ml` (or `+8 fl oz` / `+16 fl oz`) buttons.
 */
class DaylogWaterWidgetProvider : AppWidgetProvider() {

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
        when (intent.action) {
            ACTION_ADD_WATER_SMALL -> {
                DaylogHomeWidgetStore.incrementPendingWater(context, useDoubleStep = false)
                DaylogHomeWidgetProvider.updateAllWidgetTypes(context)
                MainActivity.notifyWidgetDataChanged()
            }

            ACTION_ADD_WATER_LARGE -> {
                DaylogHomeWidgetStore.incrementPendingWater(context, useDoubleStep = true)
                DaylogHomeWidgetProvider.updateAllWidgetTypes(context)
                MainActivity.notifyWidgetDataChanged()
            }
        }
    }

    companion object {
        const val ACTION_ADD_WATER_SMALL = "com.daylog.daylog.ACTION_WATER_WIDGET_SMALL"
        const val ACTION_ADD_WATER_LARGE = "com.daylog.daylog.ACTION_WATER_WIDGET_LARGE"

        private const val REQ_WATER_OPEN = 201
        private const val REQ_WATER_SMALL = 202
        private const val REQ_WATER_LARGE = 203

        fun updateAllWidgets(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val component = ComponentName(appContext, DaylogWaterWidgetProvider::class.java)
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
            val views = RemoteViews(context.packageName, R.layout.daylog_water_widget)

            views.setTextViewText(R.id.water_widget_title, state.waterLabel)
            views.setTextViewText(R.id.water_widget_value, state.waterValue)
            views.setTextViewText(R.id.water_widget_btn_small, state.waterButtonLabel)
            views.setTextViewText(R.id.water_widget_btn_large, state.waterDoubleButtonLabel)

            val openHome = DaylogHomeWidgetProvider.openRoutePendingIntent(
                context,
                "/home",
                REQ_WATER_OPEN,
            )
            views.setOnClickPendingIntent(R.id.water_widget_header, openHome)

            val smallIntent = Intent(context, DaylogWaterWidgetProvider::class.java).apply {
                action = ACTION_ADD_WATER_SMALL
            }
            views.setOnClickPendingIntent(
                R.id.water_widget_btn_small,
                PendingIntent.getBroadcast(
                    context,
                    REQ_WATER_SMALL,
                    smallIntent,
                    DaylogHomeWidgetProvider.immutableFlags(),
                ),
            )

            val largeIntent = Intent(context, DaylogWaterWidgetProvider::class.java).apply {
                action = ACTION_ADD_WATER_LARGE
            }
            views.setOnClickPendingIntent(
                R.id.water_widget_btn_large,
                PendingIntent.getBroadcast(
                    context,
                    REQ_WATER_LARGE,
                    largeIntent,
                    DaylogHomeWidgetProvider.immutableFlags(),
                ),
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
