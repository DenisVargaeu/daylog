package com.daylog.daylog

import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingLaunchRoute: String? = null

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
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (activeChannel === widgetChannel) {
            activeChannel = null
        }
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun extractRouteFromIntent(intent: Intent?): String? {
        val route = intent?.getStringExtra(DaylogHomeWidgetProvider.EXTRA_ROUTE)
        if (route == "/home" || route == "/journal" || route == "/ideas") {
            pendingLaunchRoute = route
            return route
        }
        return null
    }

    companion object {
        private const val CHANNEL_NAME = "com.daylog.daylog/home_widget"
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
