package com.daylog.daylog

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.provider.Settings
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * Centralized MethodChannel & EventChannel registration helpers for Daylog's
 * native Android bridges.
 *
 * Keeps [MainActivity] focused on Activity lifecycle, sensor callbacks, and
 * runtime permission dispatch while guaranteeing consistent native error
 * propagation back to Flutter.
 */
object DaylogChannelBridge {
    const val WIDGET_CHANNEL = "com.daylog.daylog/home_widget"
    const val MODULE_CHANNEL = "com.daylog.daylog/modules"
    const val REMINDER_CHANNEL = "com.daylog.daylog/med_reminders"
    const val STEP_CHANNEL = "com.daylog.daylog/steps"
    const val SCREEN_TIME_CHANNEL = "com.daylog.daylog/screen_time"
    const val PULSE_CHANNEL = "com.daylog.daylog/pulse"
    const val PULSE_STREAM_CHANNEL = "com.daylog.daylog/pulse_stream"
    const val BLE_HR_CHANNEL = "com.daylog.daylog/ble_hr"
    const val BLE_HR_STREAM_CHANNEL = "com.daylog.daylog/ble_hr_stream"

    private const val MAX_MODULE_BYTES = 2 * 1024 * 1024

    private inline fun safeHandle(
        result: MethodChannel.Result,
        block: () -> Unit,
    ) {
        try {
            block()
        } catch (e: Exception) {
            result.error(
                "NATIVE_ERROR",
                e.message ?: e::class.java.simpleName,
                null,
            )
        }
    }

    fun registerWidgetChannel(
        activity: Activity,
        messenger: BinaryMessenger,
        mainHandler: Handler,
        consumeLaunchRoute: () -> String?,
    ): MethodChannel {
        val channel = MethodChannel(messenger, WIDGET_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "updateWidget" -> {
                        @Suppress("UNCHECKED_CAST")
                        val args = call.arguments as? Map<String, Any?>
                        if (args != null) {
                            DaylogHomeWidgetStore.saveSnapshot(activity, args)
                            DaylogHomeWidgetProvider.updateAllWidgetTypes(activity)
                            DaylogQuickSettingsHelper.refreshAllTiles(activity)
                        }
                        result.success(true)
                    }

                    "consumePendingWater" -> {
                        val pending = DaylogHomeWidgetStore.consumePendingWater(activity)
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
                        val pending = DaylogHomeWidgetStore.consumePendingMood(activity)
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
                        result.success(consumeLaunchRoute())
                    }

                    "canPinWidget" -> {
                        result.success(DaylogHomeWidgetProvider.canPinWidget(activity))
                    }

                    "requestPinWidget" -> {
                        val widgetType = (call.arguments as? String) ?: "summary"
                        result.success(
                            DaylogHomeWidgetProvider.requestPinWidget(activity, widgetType),
                        )
                    }

                    "canRequestQuickTile" -> {
                        result.success(DaylogQuickSettingsHelper.canRequestAddTile())
                    }

                    "requestAddQuickTile" -> {
                        val tileKey = (call.arguments as? String) ?: ""
                        DaylogQuickSettingsHelper.requestAddTile(activity, tileKey) { added ->
                            mainHandler.post { result.success(added) }
                        }
                    }

                    "setKeepScreenOn" -> {
                        val keepOn = (call.arguments as? Boolean) ?: false
                        mainHandler.post {
                            if (keepOn) {
                                activity.window.addFlags(
                                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
                                )
                            } else {
                                activity.window.clearFlags(
                                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
                                )
                            }
                            result.success(true)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        }
        return channel
    }

    fun registerModuleChannel(
        messenger: BinaryMessenger,
        consumePendingModuleJson: () -> String?,
    ): MethodChannel {
        val channel = MethodChannel(messenger, MODULE_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "consumePendingModuleJson" -> result.success(consumePendingModuleJson())
                    else -> result.notImplemented()
                }
            }
        }
        return channel
    }

    fun registerReminderChannel(
        context: Context,
        messenger: BinaryMessenger,
        requestNotificationPermission: (MethodChannel.Result) -> Unit,
    ): MethodChannel {
        val channel = MethodChannel(messenger, REMINDER_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "syncReminders" -> {
                        val payload = call.arguments as? String
                        if (payload != null) {
                            MedicationReminderScheduler.syncReminders(context, payload)
                        }
                        result.success(true)
                    }

                    "syncWeightGoalReminder" -> {
                        val payload = call.arguments as? String
                        if (payload != null) {
                            WeightGoalReminderScheduler.syncReminder(context, payload)
                        }
                        result.success(true)
                    }

                    "hasNotificationPermission" -> {
                        result.success(
                            MedicationReminderScheduler.hasNotificationPermission(context),
                        )
                    }

                    "requestNotificationPermission" -> {
                        requestNotificationPermission(result)
                    }

                    else -> result.notImplemented()
                }
            }
        }
        return channel
    }

    fun registerStepChannel(
        activity: Activity,
        messenger: BinaryMessenger,
        mainHandler: Handler,
        onToggleForegroundListener: (Boolean) -> Unit,
        requestStepPermission: (MethodChannel.Result) -> Unit,
    ): MethodChannel {
        val channel = MethodChannel(messenger, STEP_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "getStatus", "syncNow" -> {
                        StepCounterManager.captureOneShotReading(activity) { status ->
                            mainHandler.post { result.success(status) }
                        }
                    }

                    "setEnabled" -> {
                        val enabled = (call.arguments as? Boolean) ?: false
                        StepCounterManager.setEnabled(activity, enabled)
                        onToggleForegroundListener(enabled)
                        StepCounterManager.captureOneShotReading(activity) { status ->
                            mainHandler.post { result.success(status) }
                        }
                    }

                    "requestPermission" -> {
                        requestStepPermission(result)
                    }

                    "openAppSettings" -> {
                        result.success(openAppSettings(activity))
                    }

                    else -> result.notImplemented()
                }
            }
        }
        return channel
    }

    fun registerScreenTimeChannel(
        activity: Activity,
        messenger: BinaryMessenger,
    ): MethodChannel {
        val channel = MethodChannel(messenger, SCREEN_TIME_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "getStatus" -> {
                        val daysBack = (call.arguments as? Int) ?: 7
                        result.success(
                            ScreenTimeManager.buildStatusMap(activity, daysBack),
                        )
                    }

                    "setEnabled" -> {
                        val enabled = (call.arguments as? Boolean) ?: false
                        ScreenTimeManager.setEnabled(activity, enabled)
                        result.success(
                            ScreenTimeManager.buildStatusMap(activity, 7),
                        )
                    }

                    "openUsageAccessSettings" -> {
                        result.success(
                            ScreenTimeManager.openUsageAccessSettings(activity),
                        )
                    }

                    else -> result.notImplemented()
                }
            }
        }
        return channel
    }

    fun registerPulseChannels(
        activity: Activity,
        messenger: BinaryMessenger,
        pulseMgr: PulseCameraManager,
        onSinkChanged: (EventChannel.EventSink?) -> Unit,
        requestCameraPermission: (MethodChannel.Result) -> Unit,
    ): Pair<MethodChannel, EventChannel> {
        val eventChannel = EventChannel(messenger, PULSE_STREAM_CHANNEL)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                onSinkChanged(events)
                pulseMgr.setListeners(
                    onFrame = { frame -> events?.success(frame.toMap()) },
                    onError = { err -> events?.error("PULSE_CAMERA_ERROR", err, null) },
                )
            }

            override fun onCancel(arguments: Any?) {
                onSinkChanged(null)
                pulseMgr.setListeners(null, null)
                pulseMgr.stopCapture()
            }
        })

        val methodChannel = MethodChannel(messenger, PULSE_CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "getStatus" -> result.success(pulseMgr.buildStatusMap())

                    "requestPermission" -> requestCameraPermission(result)

                    "startCapture" -> {
                        pulseMgr.startCapture { ok, error ->
                            result.success(mapOf("started" to ok, "error" to error))
                        }
                    }

                    "stopCapture" -> {
                        pulseMgr.stopCapture()
                        result.success(true)
                    }

                    "openAppSettings" -> result.success(openAppSettings(activity))

                    else -> result.notImplemented()
                }
            }
        }
        return methodChannel to eventChannel
    }

    fun registerBleHrChannels(
        activity: Activity,
        messenger: BinaryMessenger,
        bleMgr: BleHeartRateManager,
        onSinkChanged: (EventChannel.EventSink?) -> Unit,
        requestBlePermission: (MethodChannel.Result) -> Unit,
    ): Pair<MethodChannel, EventChannel> {
        val eventChannel = EventChannel(messenger, BLE_HR_STREAM_CHANNEL)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                onSinkChanged(events)
                bleMgr.setEventListener { payload -> events?.success(payload) }
            }

            override fun onCancel(arguments: Any?) {
                onSinkChanged(null)
                bleMgr.setEventListener(null)
            }
        })

        val methodChannel = MethodChannel(messenger, BLE_HR_CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            safeHandle(result) {
                when (call.method) {
                    "getStatus" -> result.success(bleMgr.buildStatusMap())

                    "requestPermission" -> requestBlePermission(result)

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
                        val opened = try {
                            activity.startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                            true
                        } catch (_: Exception) {
                            false
                        }
                        result.success(opened)
                    }

                    else -> result.notImplemented()
                }
            }
        }
        return methodChannel to eventChannel
    }

    fun openAppSettings(activity: Activity): Boolean {
        return try {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", activity.packageName, null),
            )
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Safely reads an incoming `.dlmod` `ACTION_VIEW` URI up to [MAX_MODULE_BYTES]
     * (2 MB) and verifies it contains the Daylog module marker before returning UTF-8 JSON.
     */
    fun extractModuleJsonFromIntent(context: Context, intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val uri = intent.data ?: return null
        return try {
            context.contentResolver.openInputStream(uri)?.use { stream ->
                val buffer = ByteArrayOutputStream()
                val chunk = ByteArray(8192)
                var total = 0
                while (true) {
                    val read = stream.read(chunk)
                    if (read <= 0) break
                    total += read
                    if (total > MAX_MODULE_BYTES) return null
                    buffer.write(chunk, 0, read)
                }
                val text = buffer.toString("UTF-8")
                if (text.contains("\"daylog.module\"")) text else null
            }
        } catch (_: Exception) {
            null
        }
    }
}
