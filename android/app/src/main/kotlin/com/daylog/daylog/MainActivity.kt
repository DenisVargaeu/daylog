package com.daylog.daylog

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var widgetChannel: MethodChannel? = null
    private var reminderChannel: MethodChannel? = null
    private var pendingLaunchRoute: String? = null
    private var pendingNotifPermissionResult: MethodChannel.Result? = null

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
    }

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
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (activeChannel === widgetChannel) {
            activeChannel = null
        }
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        reminderChannel?.setMethodCallHandler(null)
        reminderChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun extractRouteFromIntent(intent: Intent?): String? {
        val route = intent?.getStringExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE)
        if (route == "/home" ||
            route == "/journal" ||
            route == "/ideas" ||
            route == "/more/medications"
        ) {
            pendingLaunchRoute = route
            return route
        }
        return null
    }

    companion object {
        private const val CHANNEL_NAME = "com.daylog.daylog/home_widget"
        private const val REMINDER_CHANNEL_NAME = "com.daylog.daylog/med_reminders"
        private const val REQ_CODE_POST_NOTIFICATIONS = 4201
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
