package com.daylog.daylog

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * 100% offline Android Screen Time reader backed by [UsageStatsManager].
 *
 * Uses exact [UsageEvents] pairing per local calendar day (`00:00`..`23:59`)
 * to compute daily foreground screen time, top apps, night-time usage
 * (`22:00`..`05:00`), and screen wakeups strictly on-device with zero network
 * access. Requires the user to voluntarily grant Android Usage Access
 * (`PACKAGE_USAGE_STATS`) in system settings.
 */
object ScreenTimeManager {
    private const val PREFS_NAME = "daylog_screen_time_prefs"
    private const val KEY_ENABLED = "screen_time_enabled"
    private const val MAX_SINGLE_SESSION_MS = 6L * 60L * 60L * 1000L // 6h safety cap

    private val EXCLUDED_PACKAGES = setOf(
        "com.android.systemui",
        "android",
        "com.android.launcher",
        "com.android.launcher3",
        "com.google.android.apps.nexuslauncher",
        "com.sec.android.app.launcher",
        "com.miui.home",
        "com.huawei.android.launcher",
        "com.oppo.launcher",
        "com.oneplus.launcher",
        "com.nothing.launcher",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller",
    )

    fun todayDateKey(): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
    }

    fun isEnabled(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_ENABLED, false)
    }

    fun setEnabled(context: Context, enabled: Boolean) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_ENABLED, enabled).apply()
    }

    fun hasUsagePermission(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        }
        return if (mode == AppOpsManager.MODE_DEFAULT) {
            context.checkCallingOrSelfPermission(
                android.Manifest.permission.PACKAGE_USAGE_STATS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            mode == AppOpsManager.MODE_ALLOWED
        }
    }

    fun openUsageAccessSettings(context: Context): Boolean {
        // Try package-scoped Usage Access settings first (supported on many modern OEMs).
        try {
            val scoped = Intent(
                Settings.ACTION_USAGE_ACCESS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(scoped)
            return true
        } catch (_: Exception) {
        }

        return try {
            val generic = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(generic)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun buildStatusMap(context: Context, daysBack: Int = 7): Map<String, Any> {
        val hasPermission = hasUsagePermission(context)
        val enabled = isEnabled(context)
        val todayKey = todayDateKey()

        if (!hasPermission || !enabled) {
            return mapOf(
                "hasPermission" to hasPermission,
                "enabled" to enabled,
                "todayKey" to todayKey,
                "todayMinutes" to 0,
                "lateNightMinutes" to 0,
                "screenWakeups" to 0,
                "dailyMinutes" to emptyMap<String, Int>(),
                "topApps" to emptyList<Map<String, Any>>(),
            )
        }

        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
        if (usm == null) {
            return mapOf(
                "hasPermission" to hasPermission,
                "enabled" to enabled,
                "todayKey" to todayKey,
                "todayMinutes" to 0,
                "lateNightMinutes" to 0,
                "screenWakeups" to 0,
                "dailyMinutes" to emptyMap<String, Int>(),
                "topApps" to emptyList<Map<String, Any>>(),
            )
        }

        val excluded = buildExcludedPackageSet(context)
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val nowMillis = System.currentTimeMillis()
        val dailyMinutes = mutableMapOf<String, Int>()
        var todayMinutes = 0
        var todayLateNightMinutes = 0
        var todayWakeups = 0
        var todayTopApps: List<Map<String, Any>> = emptyList()

        val safeDays = daysBack.coerceIn(1, 14)
        for (offset in 0 until safeDays) {
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, -offset)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val dayStart = cal.timeInMillis
            val dayEnd = if (offset == 0) {
                nowMillis
            } else {
                cal.add(Calendar.DAY_OF_YEAR, 1)
                cal.timeInMillis - 1L
            }
            val dateKey = dateFmt.format(Date(dayStart))

            val daySummary = computeDayUsage(
                context = context,
                usm = usm,
                dayStart = dayStart,
                dayEnd = dayEnd,
                excluded = excluded,
                includeTopApps = offset == 0,
            )

            if (daySummary.totalMinutes > 0) {
                dailyMinutes[dateKey] = daySummary.totalMinutes
            }
            if (offset == 0) {
                todayMinutes = daySummary.totalMinutes
                todayLateNightMinutes = daySummary.lateNightMinutes
                todayWakeups = daySummary.screenWakeups
                todayTopApps = daySummary.topApps
            }
        }

        return mapOf(
            "hasPermission" to hasPermission,
            "enabled" to enabled,
            "todayKey" to todayKey,
            "todayMinutes" to todayMinutes,
            "lateNightMinutes" to todayLateNightMinutes,
            "screenWakeups" to todayWakeups,
            "dailyMinutes" to dailyMinutes,
            "topApps" to todayTopApps,
        )
    }

    private data class DayUsageResult(
        val totalMinutes: Int,
        val lateNightMinutes: Int,
        val screenWakeups: Int,
        val topApps: List<Map<String, Any>>,
    )

    private fun computeDayUsage(
        context: Context,
        usm: UsageStatsManager,
        dayStart: Long,
        dayEnd: Long,
        excluded: Set<String>,
        includeTopApps: Boolean,
    ): DayUsageResult {
        if (dayEnd <= dayStart) {
            return DayUsageResult(0, 0, 0, emptyList())
        }

        val events = try {
            usm.queryEvents(dayStart, dayEnd)
        } catch (_: Exception) {
            null
        } ?: return DayUsageResult(0, 0, 0, emptyList())

        val perAppMs = mutableMapOf<String, Long>()
        var lateNightMs = 0L
        var screenWakeups = 0

        var activePkg: String? = null
        var activeStart: Long? = null

        val cal = Calendar.getInstance()
        val event = UsageEvents.Event()

        fun closeSession(endTime: Long) {
            val pkg = activePkg
            val start = activeStart
            if (pkg != null && start != null && endTime > start) {
                val clampedStart = start.coerceAtLeast(dayStart)
                val clampedEnd = endTime.coerceAtMost(dayEnd)
                val duration = (clampedEnd - clampedStart).coerceIn(0L, MAX_SINGLE_SESSION_MS)
                if (duration > 0L && !excluded.contains(pkg)) {
                    perAppMs[pkg] = (perAppMs[pkg] ?: 0L) + duration
                    cal.timeInMillis = clampedStart
                    val hour = cal.get(Calendar.HOUR_OF_DAY)
                    if (hour >= 22 || hour < 5) {
                        lateNightMs += duration
                    }
                }
            }
            activePkg = null
            activeStart = null
        }

        val resumedType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }

        val pausedType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_PAUSED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_BACKGROUND
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val ts = event.timeStamp
            val pkg = event.packageName
            when (event.eventType) {
                resumedType -> {
                    if (activePkg != null && activePkg != pkg) {
                        closeSession(ts)
                    }
                    if (pkg != null && !excluded.contains(pkg)) {
                        if (activePkg == null) {
                            activePkg = pkg
                            activeStart = ts
                        }
                    } else {
                        activePkg = null
                        activeStart = null
                    }
                }

                pausedType -> {
                    if (pkg != null && activePkg == pkg) {
                        closeSession(ts)
                    }
                }

                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.KEYGUARD_SHOWN,
                UsageEvents.Event.DEVICE_SHUTDOWN,
                -> {
                    closeSession(ts)
                }

                UsageEvents.Event.SCREEN_INTERACTIVE -> {
                    screenWakeups++
                }
            }
        }

        // If an app is still in the foreground right now, close up to dayEnd.
        if (activePkg != null && activeStart != null) {
            closeSession(dayEnd)
        }

        val totalMs = perAppMs.values.sum()
        val totalMinutes = ((totalMs + 30_000L) / 60_000L).toInt().coerceIn(0, 1440)
        val lateNightMinutes = ((lateNightMs + 30_000L) / 60_000L).toInt().coerceIn(0, totalMinutes)

        val topApps = if (includeTopApps) {
            perAppMs.entries
                .map { (pkg, ms) -> pkg to ((ms + 30_000L) / 60_000L).toInt() }
                .filter { it.second > 0 }
                .sortedByDescending { it.second }
                .take(8)
                .map { (pkg, mins) ->
                    mapOf(
                        "packageName" to pkg,
                        "appName" to resolveAppLabel(context, pkg),
                        "minutes" to mins,
                    )
                }
        } else {
            emptyList()
        }

        return DayUsageResult(
            totalMinutes = totalMinutes,
            lateNightMinutes = lateNightMinutes,
            screenWakeups = screenWakeups,
            topApps = topApps,
        )
    }

    private fun buildExcludedPackageSet(context: Context): Set<String> {
        val result = EXCLUDED_PACKAGES.toMutableSet()
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val resolved = context.packageManager.resolveActivity(
                homeIntent,
                PackageManager.MATCH_DEFAULT_ONLY,
            )
            val launcherPkg = resolved?.activityInfo?.packageName
            if (!launcherPkg.isNullOrBlank()) {
                result.add(launcherPkg)
            }
        } catch (_: Exception) {
        }
        return result
    }

    private fun resolveAppLabel(context: Context, packageName: String): String {
        try {
            val pm = context.packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            val label = pm.getApplicationLabel(info)?.toString()?.trim()
            if (!label.isNullOrEmpty() && label != packageName) {
                return label
            }
        } catch (_: Exception) {
        }

        // Clean fallback for packages hidden under Android 11+ package visibility.
        val known = mapOf(
            "com.google.android.youtube" to "YouTube",
            "com.android.chrome" to "Chrome",
            "com.instagram.android" to "Instagram",
            "com.whatsapp" to "WhatsApp",
            "org.telegram.messenger" to "Telegram",
            "com.spotify.music" to "Spotify",
            "com.zhiliaoapp.musically" to "TikTok",
            "com.ss.android.ugc.trill" to "TikTok",
            "com.discord" to "Discord",
            "com.reddit.frontpage" to "Reddit",
            "com.twitter.android" to "X",
            "com.facebook.katana" to "Facebook",
            "com.facebook.orca" to "Messenger",
            "com.snapchat.android" to "Snapchat",
            "com.google.android.gm" to "Gmail",
            "com.google.android.apps.maps" to "Google Maps",
            "com.daylog.daylog" to "Daylog",
        )
        known[packageName]?.let { return it }

        val segments = packageName.split('.').filter {
            it.isNotBlank() &&
                it !in setOf("com", "org", "net", "io", "app", "apps", "android", "google")
        }
        val candidate = segments.lastOrNull() ?: packageName
        return candidate.replaceFirstChar {
            if (it.isLowerCase()) it.titlecase(Locale.getDefault()) else it.toString()
        }
    }
}

