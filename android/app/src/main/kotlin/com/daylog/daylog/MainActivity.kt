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
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity(), SensorEventListener {
    private var widgetChannel: MethodChannel? = null
    private var moduleChannel: MethodChannel? = null
    private var reminderChannel: MethodChannel? = null
    private var stepChannel: MethodChannel? = null
    private var screenTimeChannel: MethodChannel? = null
    private var pulseChannel: MethodChannel? = null
    private var pulseEventChannel: EventChannel? = null
    private var pulseCameraManager: PulseCameraManager? = null
    private var pulseEventSink: EventChannel.EventSink? = null
    private var bleHrChannel: MethodChannel? = null
    private var bleHrEventChannel: EventChannel? = null
    private var bleHeartRateManager: BleHeartRateManager? = null
    private var bleHrEventSink: EventChannel.EventSink? = null
    private var pendingLaunchRoute: String? = null
    private var pendingModuleJson: String? = null
    private var pendingNotifPermissionResult: MethodChannel.Result? = null
    private var pendingStepPermissionResult: MethodChannel.Result? = null
    private var pendingCameraPermissionResult: MethodChannel.Result? = null
    private var pendingBlePermissionResult: MethodChannel.Result? = null
    private var isListeningSteps: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractRouteFromIntent(intent)
        extractModuleFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = extractRouteFromIntent(intent)
        if (route != null) {
            widgetChannel?.invokeMethod("onRouteRequested", route)
        }
        val modJson = extractModuleFromIntent(intent)
        if (modJson != null) {
            pendingModuleJson = null
            moduleChannel?.invokeMethod("onModuleFileOpened", modJson)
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

        val modCh = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MODULE_CHANNEL_NAME,
        )
        moduleChannel = modCh
        modCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingModuleJson" -> {
                    val json = pendingModuleJson
                    pendingModuleJson = null
                    result.success(json)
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

                "syncWeightGoalReminder" -> {
                    val payload = call.arguments as? String
                    if (payload != null) {
                        WeightGoalReminderScheduler.syncReminder(this, payload)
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

        val pulseMgr = PulseCameraManager(this)
        pulseCameraManager = pulseMgr

        val pEventCh = EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PULSE_STREAM_CHANNEL_NAME,
        )
        pulseEventChannel = pEventCh
        pEventCh.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                pulseEventSink = events
                pulseMgr.setListeners(
                    onFrame = { frame ->
                        pulseEventSink?.success(frame.toMap())
                    },
                    onError = { err ->
                        pulseEventSink?.error("PULSE_CAMERA_ERROR", err, null)
                    },
                )
            }

            override fun onCancel(arguments: Any?) {
                pulseEventSink = null
                pulseMgr.setListeners(null, null)
                pulseMgr.stopCapture()
            }
        })

        val pCh = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PULSE_CHANNEL_NAME,
        )
        pulseChannel = pCh
        pCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> {
                    result.success(pulseMgr.buildStatusMap())
                }

                "requestPermission" -> {
                    if (pulseMgr.hasCameraPermission()) {
                        result.success(true)
                    } else {
                        pendingCameraPermissionResult?.success(false)
                        pendingCameraPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.CAMERA),
                            REQ_CODE_CAMERA,
                        )
                    }
                }

                "startCapture" -> {
                    pulseMgr.startCapture { ok, error ->
                        result.success(
                            mapOf(
                                "started" to ok,
                                "error" to error,
                            ),
                        )
                    }
                }

                "stopCapture" -> {
                    pulseMgr.stopCapture()
                    result.success(true)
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

        val bleMgr = BleHeartRateManager(this)
        bleHeartRateManager = bleMgr

        val bleEvCh = EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_HR_STREAM_CHANNEL_NAME,
        )
        bleHrEventChannel = bleEvCh
        bleEvCh.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                bleHrEventSink = events
                bleMgr.setEventListener { payload ->
                    bleHrEventSink?.success(payload)
                }
            }

            override fun onCancel(arguments: Any?) {
                bleHrEventSink = null
                bleMgr.setEventListener(null)
            }
        })

        val bleCh = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLE_HR_CHANNEL_NAME,
        )
        bleHrChannel = bleCh
        bleCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> {
                    result.success(bleMgr.buildStatusMap())
                }

                "requestPermission" -> {
                    if (bleMgr.hasRequiredPermissions()) {
                        result.success(true)
                    } else {
                        pendingBlePermissionResult?.success(false)
                        pendingBlePermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            bleMgr.requiredPermissions(),
                            REQ_CODE_BLE_HR,
                        )
                    }
                }

                "startScan" -> {
                    val (ok, err) = bleMgr.startScan()
                    result.success(mapOf("started" to ok, "error" to err))
                }

                "stopScan" -> {
                    bleMgr.stopScan()
                    result.success(true)
                }

                "connect" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?>
                    val address = args?.get("address") as? String
                    val name = args?.get("name") as? String
                    if (address.isNullOrBlank()) {
                        result.success(mapOf("started" to false, "error" to "invalid_address"))
                    } else {
                        val (ok, err) = bleMgr.connect(address, name)
                        result.success(mapOf("started" to ok, "error" to err))
                    }
                }

                "disconnect" -> {
                    bleMgr.disconnect()
                    result.success(true)
                }

                "openBluetoothSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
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
        pulseCameraManager?.stopCapture()
        bleHeartRateManager?.stopScan()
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
                WeightGoalReminderScheduler.reschedule(this)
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
        if (requestCode == REQ_CODE_CAMERA) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingCameraPermissionResult?.success(granted)
            pendingCameraPermissionResult = null
            return
        }
        if (requestCode == REQ_CODE_BLE_HR) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingBlePermissionResult?.success(granted)
            pendingBlePermissionResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        stopForegroundStepListener()
        pulseCameraManager?.stopCapture()
        pulseCameraManager?.setListeners(null, null)
        pulseCameraManager = null
        pulseEventSink = null
        pulseEventChannel?.setStreamHandler(null)
        pulseEventChannel = null
        pulseChannel?.setMethodCallHandler(null)
        pulseChannel = null
        bleHeartRateManager?.release()
        bleHeartRateManager = null
        bleHrEventSink = null
        bleHrEventChannel?.setStreamHandler(null)
        bleHrEventChannel = null
        bleHrChannel?.setMethodCallHandler(null)
        bleHrChannel = null
        if (activeChannel === widgetChannel) {
            activeChannel = null
        }
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        moduleChannel?.setMethodCallHandler(null)
        moduleChannel = null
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
            route == "/analytics" ||
            route == "/ideas" ||
            route == "/more/medications" ||
            route == "/more/steps" ||
            route == "/more/screen-time" ||
            route == "/more/modules"
        ) {
            pendingLaunchRoute = route
            return route
        }
        return null
    }

    private fun extractModuleFromIntent(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val uri = intent.data ?: return null
        return try {
            val maxBytes = 2 * 1024 * 1024
            contentResolver.openInputStream(uri)?.use { stream ->
                val buffer = java.io.ByteArrayOutputStream()
                val chunk = ByteArray(8192)
                var total = 0
                while (true) {
                    val read = stream.read(chunk)
                    if (read <= 0) break
                    total += read
                    if (total > maxBytes) return null
                    buffer.write(chunk, 0, read)
                }
                val text = buffer.toString("UTF-8")
                if (text.contains("\"daylog.module\"")) {
                    pendingModuleJson = text
                    text
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    companion object {
        private const val CHANNEL_NAME = "com.daylog.daylog/home_widget"
        private const val MODULE_CHANNEL_NAME = "com.daylog.daylog/modules"
        private const val REMINDER_CHANNEL_NAME = "com.daylog.daylog/med_reminders"
        private const val STEP_CHANNEL_NAME = "com.daylog.daylog/steps"
        private const val SCREEN_TIME_CHANNEL_NAME = "com.daylog.daylog/screen_time"
        private const val PULSE_CHANNEL_NAME = "com.daylog.daylog/pulse"
        private const val PULSE_STREAM_CHANNEL_NAME = "com.daylog.daylog/pulse_stream"
        private const val BLE_HR_CHANNEL_NAME = "com.daylog.daylog/ble_hr"
        private const val BLE_HR_STREAM_CHANNEL_NAME = "com.daylog.daylog/ble_hr_stream"
        private const val REQ_CODE_POST_NOTIFICATIONS = 4201
        private const val REQ_CODE_ACTIVITY_RECOGNITION = 4202
        private const val REQ_CODE_CAMERA = 4203
        private const val REQ_CODE_BLE_HR = 4204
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
