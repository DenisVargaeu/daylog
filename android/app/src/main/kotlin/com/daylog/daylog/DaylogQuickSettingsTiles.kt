package com.daylog.daylog

import android.app.PendingIntent
import android.app.StatusBarManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import java.util.concurrent.Executors

/**
 * Shared utilities for Daylog's Android Control Center Quick Settings Tiles
 * (`+ Water`, `− Water`, `Add Sleep`, `Daylog Entry`, and `Daylog Steps`).
 */
object DaylogQuickSettingsHelper {
    private val tileExecutor = Executors.newSingleThreadExecutor()

    private val allTileClasses: List<Class<out TileService>> = listOf(
        DaylogAddWaterTileService::class.java,
        DaylogLessWaterTileService::class.java,
        DaylogAddSleepTileService::class.java,
        DaylogQuickJournalTileService::class.java,
        DaylogStepsTileService::class.java,
    )

    fun refreshAllTiles(context: Context) {
        val appCtx = context.applicationContext
        for (cls in allTileClasses) {
            try {
                TileService.requestListeningState(
                    appCtx,
                    ComponentName(appCtx, cls),
                )
            } catch (_: Exception) {
            }
        }
    }

    fun canRequestAddTile(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU

    fun requestAddTile(
        context: Context,
        tileKey: String,
        onResult: (Boolean) -> Unit,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            onResult(false)
            return
        }

        val (cls, labelRes, iconRes) = when (tileKey) {
            "add_water" -> Triple(
                DaylogAddWaterTileService::class.java,
                R.string.qs_add_water_label,
                R.drawable.ic_qs_water_add,
            )

            "less_water" -> Triple(
                DaylogLessWaterTileService::class.java,
                R.string.qs_less_water_label,
                R.drawable.ic_qs_water_remove,
            )

            "add_sleep" -> Triple(
                DaylogAddSleepTileService::class.java,
                R.string.qs_add_sleep_label,
                R.drawable.ic_qs_sleep,
            )

            "quick_log" -> Triple(
                DaylogQuickJournalTileService::class.java,
                R.string.qs_quick_log_label,
                R.drawable.ic_qs_journal,
            )

            "steps" -> Triple(
                DaylogStepsTileService::class.java,
                R.string.qs_steps_label,
                R.drawable.ic_qs_steps,
            )

            else -> {
                onResult(false)
                return
            }
        }

        val statusBarManager =
            context.getSystemService(StatusBarManager::class.java)
        if (statusBarManager == null) {
            onResult(false)
            return
        }

        try {
            statusBarManager.requestAddTileService(
                ComponentName(context, cls),
                context.getString(labelRes),
                Icon.createWithResource(context, iconRes),
                tileExecutor,
            ) { resultCode ->
                val ok = resultCode == StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED ||
                    resultCode == StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED
                onResult(ok)
            }
        } catch (_: Exception) {
            onResult(false)
        }
    }

    fun launchAppRoute(service: TileService, route: String, requestCode: Int) {
        val intent = Intent(service, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE, route)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pi = PendingIntent.getActivity(
                service,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            service.startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            service.startActivityAndCollapse(intent)
        }
    }
}

/**
 * Quick Settings Tile: instant 1-tap offline `+250 ml` (or `+8 fl oz`) water add.
 */
class DaylogAddWaterTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }

    override fun onClick() {
        super.onClick()
        DaylogHomeWidgetStore.incrementPendingWater(this, useDoubleStep = false)
        DaylogHomeWidgetProvider.updateAllWidgetTypes(this)
        MainActivity.notifyWidgetDataChanged()
        refreshTile()
        DaylogQuickSettingsHelper.refreshAllTiles(this)
    }

    private fun refreshTile() {
        val tile = qsTile ?: return
        val state = DaylogHomeWidgetStore.loadDisplayState(this)
        tile.label = getString(R.string.qs_add_water_label)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (state.hideDetails) {
                state.privateLabel
            } else if (state.waterValue != "—") {
                "${state.waterValue} (${state.waterButtonLabel})"
            } else {
                state.waterButtonLabel
            }
        }
        tile.state = if (state.waterValue != "—" && !state.hideDetails) {
            Tile.STATE_ACTIVE
        } else {
            Tile.STATE_INACTIVE
        }
        tile.updateTile()
    }
}

/**
 * Quick Settings Tile: instant 1-tap offline `−250 ml` (or `−8 fl oz`) water undo/subtract.
 */
class DaylogLessWaterTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }

    override fun onClick() {
        super.onClick()
        val changed = DaylogHomeWidgetStore.decrementPendingWater(this)
        if (changed) {
            DaylogHomeWidgetProvider.updateAllWidgetTypes(this)
            MainActivity.notifyWidgetDataChanged()
        }
        refreshTile()
        DaylogQuickSettingsHelper.refreshAllTiles(this)
    }

    private fun refreshTile() {
        val tile = qsTile ?: return
        val state = DaylogHomeWidgetStore.loadDisplayState(this)
        tile.label = getString(R.string.qs_less_water_label)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (state.hideDetails) {
                state.privateLabel
            } else if (state.waterValue != "—") {
                state.waterValue
            } else {
                "0 ml"
            }
        }
        tile.state = if (state.waterValue != "—" && !state.hideDetails) {
            Tile.STATE_ACTIVE
        } else {
            Tile.STATE_INACTIVE
        }
        tile.updateTile()
    }
}

/**
 * Quick Settings Tile: shows today's sleep and opens Today's Journal in 1 tap.
 */
class DaylogAddSleepTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        val tile = qsTile ?: return
        val state = DaylogHomeWidgetStore.loadDisplayState(this)
        tile.label = getString(R.string.qs_add_sleep_label)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = if (state.hideDetails) {
                state.privateLabel
            } else if (state.sleepValue != "—") {
                state.sleepValue
            } else {
                state.logButtonLabel
            }
        }
        tile.state = if (state.sleepValue != "—" && !state.hideDetails) {
            Tile.STATE_ACTIVE
        } else {
            Tile.STATE_INACTIVE
        }
        tile.updateTile()
    }

    override fun onClick() {
        super.onClick()
        DaylogQuickSettingsHelper.launchAppRoute(this, "/journal", 5101)
    }
}

/**
 * Quick Settings Tile: instant shortcut into Today's Journal entry.
 */
class DaylogQuickJournalTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        val tile = qsTile ?: return
        val state = DaylogHomeWidgetStore.loadDisplayState(this)
        tile.label = getString(R.string.qs_quick_log_label)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = state.statusLabel
        }
        tile.state = if (state.statusLabel == state.notLoggedLabel) {
            Tile.STATE_INACTIVE
        } else {
            Tile.STATE_ACTIVE
        }
        tile.updateTile()
    }

    override fun onClick() {
        super.onClick()
        DaylogQuickSettingsHelper.launchAppRoute(this, "/journal", 5102)
    }
}

/**
 * Quick Settings Tile: shows today's live hardware steps and opens Steps page.
 */
class DaylogStepsTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        val tile = qsTile ?: return
        val state = DaylogHomeWidgetStore.loadDisplayState(this)
        val nativeTodaySteps = StepCounterManager.getDailyStepsMap(this)[
            StepCounterManager.todayDateKey()
        ] ?: 0
        tile.label = getString(R.string.qs_steps_label)
        val displaySteps = if (state.hideDetails) {
            state.privateLabel
        } else if (nativeTodaySteps > 0) {
            nativeTodaySteps.toString()
        } else if (state.stepsValue != "—") {
            state.stepsValue
        } else {
            "0"
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = displaySteps
        }
        tile.state = if (!state.hideDetails && (nativeTodaySteps > 0 || state.stepsValue != "—")) {
            Tile.STATE_ACTIVE
        } else {
            Tile.STATE_INACTIVE
        }
        tile.updateTile()
    }

    override fun onClick() {
        super.onClick()
        DaylogQuickSettingsHelper.launchAppRoute(this, "/more/steps", 5103)
    }
}
