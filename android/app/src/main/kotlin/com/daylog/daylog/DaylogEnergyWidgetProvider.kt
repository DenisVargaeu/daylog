package com.daylog.daylog

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/**
 * 4×2 Energy & Habits Android Home Screen Widget displaying today's rough
 * food intake, activity burn, and habit completion with 1-tap shortcuts to
 * Activity Ideas (`/ideas`) and Daily Journal (`/journal`).
 */
class DaylogEnergyWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        private const val REQ_ENERGY_HOME = 401
        private const val REQ_ENERGY_IDEAS = 402
        private const val REQ_ENERGY_JOURNAL = 403

        fun updateAllWidgets(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val component = ComponentName(appContext, DaylogEnergyWidgetProvider::class.java)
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
            val views = RemoteViews(context.packageName, R.layout.daylog_energy_widget)

            views.setTextViewText(R.id.energy_widget_title, state.energyTitleLabel)
            views.setTextViewText(R.id.energy_widget_date, state.dateLabel)
            views.setTextViewText(
                R.id.energy_widget_est_pill,
                if (state.hideDetails) state.privateLabel else state.estOnlyLabel,
            )

            views.setTextViewText(R.id.energy_intake_value, state.intakeValue)
            views.setTextViewText(R.id.energy_intake_label, state.intakeLabel)
            views.setTextViewText(R.id.energy_burn_value, state.burnValue)
            views.setTextViewText(R.id.energy_burn_label, state.burnLabel)
            views.setTextViewText(R.id.energy_habits_value, state.habitsValue)
            views.setTextViewText(R.id.energy_habits_label, state.habitsLabel)

            views.setTextViewText(R.id.energy_btn_ideas, state.ideasButtonLabel)
            views.setTextViewText(R.id.energy_btn_journal, state.logButtonLabel)

            val homePending = DaylogHomeWidgetProvider.openRoutePendingIntent(
                context,
                "/home",
                REQ_ENERGY_HOME,
            )
            views.setOnClickPendingIntent(R.id.energy_widget_header, homePending)
            views.setOnClickPendingIntent(R.id.energy_widget_metrics, homePending)

            val ideasPending = DaylogHomeWidgetProvider.openRoutePendingIntent(
                context,
                "/ideas",
                REQ_ENERGY_IDEAS,
            )
            views.setOnClickPendingIntent(R.id.energy_btn_ideas, ideasPending)

            val journalPending = DaylogHomeWidgetProvider.openRoutePendingIntent(
                context,
                "/journal",
                REQ_ENERGY_JOURNAL,
            )
            views.setOnClickPendingIntent(R.id.energy_btn_journal, journalPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
