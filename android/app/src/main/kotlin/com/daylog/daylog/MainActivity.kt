package com.daylog.daylog

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity(), SensorEventListener {
    private var widgetChannel: MethodChannel? = null
    private var reminderChannel: MethodChannel? = null
    private var stepChannel: MethodChannel? = null
    private var screenTimeChannel: MethodChannel? = null
    private var pendingLaunchRoute: String? = null
    private var pendingNotifPermissionResult: MethodChannel.Result? = null
    private var pendingStepPermissionResult: MethodChannel.Result? = null
    private var isListeningSteps: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractRouteFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = extractRouteFromIntent(intent)
        if (route != null) {
            widgetChannel?.invokeMethod("onRouteRequested", route)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        )
        widgetChannel = channel
        activeChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?>
                    if (args != null) {
                        DaylogHomeWidgetStore.saveSnapshot(this, args)
                        DaylogHomeWidgetProvider.updateAllWidgetTypes(this)
                        DaylogQuickSettingsHelper.refreshAllTiles(this)
                    }
                    result.success(true)
                }

                "consumePendingWater" -> {
                    val pending = DaylogHomeWidgetStore.consumePendingWater(this)
                    if (pending != null) {
                        result.success(
                            mapOf(
                                "dateKey" to pending.dateKey,
                                "deltaMl" to pending.deltaMl,
                            ),
                        )
                    } else {
                        result.success(null)
                    }
                }

                "consumePendingMood" -> {
                    val pending = DaylogHomeWidgetStore.consumePendingMood(this)
                    if (pending != null) {
                        result.success(
                            mapOf(
                                "dateKey" to pending.dateKey,
                                "moodScore" to pending.moodScore,
                            ),
                        )
                    } else {
                        result.success(null)
                    }
                }

                "consumeLaunchRoute" -> {
                    val route = pendingLaunchRoute
                    pendingLaunchRoute = null
                    result.success(route)
                }

                "canPinWidget" -> {
                    result.success(DaylogHomeWidgetProvider.canPinWidget(this))
                }

                "requestPinWidget" -> {
                    val widgetType = (call.arguments as? String) ?: "summary"
                    result.success(
                        DaylogHomeWidgetProvider.requestPinWidget(this, widgetType),
                    )
                }

                "canRequestQuickTile" -> {
                    result.success(DaylogQuickSettingsHelper.canRequestAddTile())
                }

                "requestAddQuickTile" -> {
                    val tileKey = (call.arguments as? String) ?: ""
                    DaylogQuickSettingsHelper.requestAddTile(this, tileKey) { added ->
                        mainHandler.post { result.success(added) }
                    }
                }

                else -> result.notImplemented()
            }
        }

        val medChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            REMINDER_CHANNEL_NAME,
        )
        reminderChannel = medChannel
        medChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "syncReminders" -> {
                    val payload = call.arguments as? String
                    if (payload != null) {
                        MedicationReminderScheduler.syncReminders(this, payload)
                    }
                    result.success(true)
                }

                "hasNotificationPermission" -> {
                    result.success(
                        MedicationReminderScheduler.hasNotificationPermission(this),
                    )
                }

                "requestNotificationPermission" -> {
                    if (MedicationReminderScheduler.hasNotificationPermission(this)) {
                        result.success(true)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pendingNotifPermissionResult?.success(false)
                        pendingNotifPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_CODE_POST_NOTIFICATIONS,
                        )
                    } else {
                        result.success(true)
                    }
                }

                else -> result.notImplemented()
            }
        }

        val stepsCh = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STEP_CHANNEL_NAME,
        )
        stepChannel = stepsCh
        stepsCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> {
                    StepCounterManager.captureOneShotReading(this) { status ->
                        mainHandler.post { result.success(status) }
                    }
                }

                "syncNow" -> {
                    StepCounterManager.captureOneShotReading(this) { status ->
                        mainHandler.post { result.success(status) }
                    }
                }

                "setEnabled" -> {
                    val enabled = (call.arguments as? Boolean) ?: false
                    StepCounterManager.setEnabled(this, enabled)
                    if (enabled) {
                        startForegroundStepListener()
                    } else {
                        stopForegroundStepListener()
                    }
                    StepCounterManager.captureOneShotReading(this) { status ->
                        mainHandler.post { result.success(status) }
                    }
                }

                "requestPermission" -> {
                    if (StepCounterManager.hasPermission(this)) {
                        result.success(true)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        pendingStepPermissionResult?.success(false)
                        pendingStepPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                            REQ_CODE_ACTIVITY_RECOGNITION,
                        )
                    } else {
                        result.success(true)
                    }
                }

                "openAppSettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        )
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }

        val stChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCREEN_TIME_CHANNEL_NAME,
        )
        screenTimeChannel = stChannel
        stChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> {
                    val daysBack = (call.arguments as? Int) ?: 7
                    result.success(
                        ScreenTimeManager.buildStatusMap(this, daysBack),
                    )
                }

                "setEnabled" -> {
                    val enabled = (call.arguments as? Boolean) ?: false
                    ScreenTimeManager.setEnabled(this, enabled)
                    result.success(
                        ScreenTimeManager.buildStatusMap(this, 7),
                    )
                }

                "openUsageAccessSettings" -> {
                    result.success(
                        ScreenTimeManager.openUsageAccessSettings(this),
                    )
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        startForegroundStepListener()
    }

    override fun onPause() {
        stopForegroundStepListener()
        super.onPause()
    }

    private fun startForegroundStepListener() {
        if (isListeningSteps) return
        if (!StepCounterManager.isEnabled(this) ||
            !StepCounterManager.hasPermission(this) ||
            !StepCounterManager.isSensorAvailable(this)
        ) {
            return
        }
        val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        val sensor = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: return
        try {
            if (sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)) {
                isListeningSteps = true
            }
        } catch (_: Exception) {
        }
    }

    private fun stopForegroundStepListener() {
        if (!isListeningSteps) return
        val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        try {
            sm?.unregisterListener(this)
        } catch (_: Exception) {
        }
        isListeningSteps = false
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type != Sensor.TYPE_STEP_COUNTER) return
        val rawTotal = event.values.firstOrNull()?.toLong() ?: return
        StepCounterManager.recordSensorReading(this, rawTotal)
        val status = StepCounterManager.buildStatusMap(this)
        mainHandler.post {
            stepChannel?.invokeMethod("onStepsUpdated", status)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == REQ_CODE_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifPermissionResult?.success(granted)
            pendingNotifPermissionResult = null
            if (granted) {
                MedicationReminderScheduler.rescheduleAll(this)
            }
            return
        }
        if (requestCode == REQ_CODE_ACTIVITY_RECOGNITION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingStepPermissionResult?.success(granted)
            pendingStepPermissionResult = null
            if (granted && StepCounterManager.isEnabled(this)) {
                StepCounterManager.scheduleSnapshots(this)
                startForegroundStepListener()
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        stopForegroundStepListener()
        if (activeChannel === widgetChannel) {
            activeChannel = null
        }
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        reminderChannel?.setMethodCallHandler(null)
        reminderChannel = null
        stepChannel?.setMethodCallHandler(null)
        stepChannel = null
        screenTimeChannel?.setMethodCallHandler(null)
        screenTimeChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun extractRouteFromIntent(intent: Intent?): String? {
        val route = intent?.getStringExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE)
        if (route == "/home" ||
            route == "/journal" ||
            route == "/ideas" ||
            route == "/more/medications" ||
            route == "/more/steps" ||
            route == "/more/screen-time"
        ) {
            pendingLaunchRoute = route
            return route
        }
        return null
    }

    companion object {
        private const val CHANNEL_NAME = "com.daylog.daylog/home_widget"
        private const val REMINDER_CHANNEL_NAME = "com.daylog.daylog/med_reminders"
        private const val STEP_CHANNEL_NAME = "com.daylog.daylog/steps"
        private const val SCREEN_TIME_CHANNEL_NAME = "com.daylog.daylog/screen_time"
        private const val REQ_CODE_POST_NOTIFICATIONS = 4201
        private const val REQ_CODE_ACTIVITY_RECOGNITION = 4202
        private val mainHandler = Handler(Looper.getMainLooper())

        @Volatile
        private var activeChannel: MethodChannel? = null

        fun notifyWidgetDataChanged() {
            mainHandler.post {
                activeChannel?.invokeMethod("onPendingWidgetDataChanged", null)
            }
        }
    }
}
