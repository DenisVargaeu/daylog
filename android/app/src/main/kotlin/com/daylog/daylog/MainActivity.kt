package com.daylog.daylog

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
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
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val wCh = DaylogChannelBridge.registerWidgetChannel(
            activity = this,
            messenger = messenger,
            mainHandler = mainHandler,
            consumeLaunchRoute = {
                val route = pendingLaunchRoute
                pendingLaunchRoute = null
                route
            },
        )
        widgetChannel = wCh
        activeChannel = wCh

        moduleChannel = DaylogChannelBridge.registerModuleChannel(
            messenger = messenger,
            consumePendingModuleJson = {
                val json = pendingModuleJson
                pendingModuleJson = null
                json
            },
        )

        reminderChannel = DaylogChannelBridge.registerReminderChannel(
            context = this,
            messenger = messenger,
            requestNotificationPermission = { result ->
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
            },
        )

        stepChannel = DaylogChannelBridge.registerStepChannel(
            activity = this,
            messenger = messenger,
            mainHandler = mainHandler,
            onToggleForegroundListener = { enabled ->
                if (enabled) startForegroundStepListener() else stopForegroundStepListener()
            },
            requestStepPermission = { result ->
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
            },
        )

        screenTimeChannel = DaylogChannelBridge.registerScreenTimeChannel(
            activity = this,
            messenger = messenger,
        )

        val pulseMgr = PulseCameraManager(this)
        pulseCameraManager = pulseMgr
        val (pCh, pEvCh) = DaylogChannelBridge.registerPulseChannels(
            activity = this,
            messenger = messenger,
            pulseMgr = pulseMgr,
            onSinkChanged = { sink -> pulseEventSink = sink },
            requestCameraPermission = { result ->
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
            },
        )
        pulseChannel = pCh
        pulseEventChannel = pEvCh

        val bleMgr = BleHeartRateManager(this)
        bleHeartRateManager = bleMgr
        val (bCh, bEvCh) = DaylogChannelBridge.registerBleHrChannels(
            activity = this,
            messenger = messenger,
            bleMgr = bleMgr,
            onSinkChanged = { sink -> bleHrEventSink = sink },
            requestBlePermission = { result ->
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
            },
        )
        bleHrChannel = bCh
        bleHrEventChannel = bEvCh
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
        val text = DaylogChannelBridge.extractModuleJsonFromIntent(this, intent)
        if (text != null) {
            pendingModuleJson = text
        }
        return text
    }

    companion object {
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
