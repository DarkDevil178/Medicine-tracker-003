package com.darkdevil178.medicine_tracker

import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingType: String? = null
    private var pendingPayload: String? = null
    private var ringtoneResult: MethodChannel.Result? = null
    private var fileResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        val type = intent?.getStringExtra(AlarmScheduler.EXTRA_TYPE) ?: return
        pendingType = type
        pendingPayload = intent.getStringExtra(AlarmScheduler.EXTRA_PAYLOAD) ?: "{}"
        intent.removeExtra(AlarmScheduler.EXTRA_TYPE)
        if (type == "ring" || type == "emergency") showOverLock(true)
        channel?.invokeMethod("launchAvailable", null)
    }

    private fun showOverLock(on: Boolean) {
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
    }

    private fun open(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (e: Exception) {
        false
    }

    private fun appSettings(): Intent =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))

    private fun status(): Map<String, Any> {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        val fullScreen = if (Build.VERSION.SDK_INT >= 34) nm.canUseFullScreenIntent() else true
        return mapOf(
            "notifications" to nm.areNotificationsEnabled(),
            "exactAlarms" to AlarmScheduler.canExact(this),
            "fullScreen" to fullScreen,
            "battery" to pm.isIgnoringBatteryOptimizations(packageName),
            "manufacturer" to Build.MANUFACTURER.lowercase(),
            "sdk" to Build.VERSION.SDK_INT
        )
    }

    private fun openAutostart(): Boolean {
        val candidates = listOf(
            ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
            ComponentName("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
            ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
            ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
            ComponentName("com.samsung.android.lool", "com.samsung.android.sm.ui.battery.BatteryActivity"),
            ComponentName("com.oneplus.security", "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity")
        )
        for (c in candidates) {
            val i = Intent().setComponent(c).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                startActivity(i)
                return true
            } catch (e: ActivityNotFoundException) {
            } catch (e: SecurityException) {
            }
        }
        return open(appSettings())
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "medtracker/native")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAll" -> {
                    AlarmScheduler.scheduleAll(this, call.argument<String>("alarms") ?: "[]")
                    result.success(null)
                }
                "takeLaunch" -> {
                    val t = pendingType
                    val p = pendingPayload
                    pendingType = null
                    pendingPayload = null
                    result.success(if (t == null) null else mapOf("type" to t, "payload" to p))
                }
                "stopRinging" -> {
                    AlarmScheduler.stopRinging(this, call.argument<Int>("notifId") ?: 0)
                    result.success(null)
                }
                "releaseLock" -> {
                    showOverLock(false)
                    result.success(null)
                }
                "moveToBack" -> {
                    showOverLock(false)
                    moveTaskToBack(true)
                    result.success(null)
                }
                "status" -> result.success(status())
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT >= 33) {
                        requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1001)
                    } else {
                        open(appSettings())
                    }
                    result.success(null)
                }
                "openNotificationSettings" -> {
                    val i = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    result.success(open(i) || open(appSettings()))
                }
                "openExactAlarmSettings" -> {
                    val ok = if (Build.VERSION.SDK_INT >= 31) {
                        open(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
                    } else false
                    result.success(ok || open(appSettings()))
                }
                "openFullScreenSettings" -> {
                    val ok = if (Build.VERSION.SDK_INT >= 34) {
                        open(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                    } else false
                    result.success(ok || open(appSettings()))
                }
                "openBatterySettings" -> {
                    @Suppress("BatteryLife")
                    val i = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))
                    result.success(open(i) || open(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)))
                }
                "openAppSettings" -> result.success(open(appSettings()))
                "openAutostart" -> result.success(openAutostart())
                "testRing" -> {
                    AlarmScheduler.testRing(this, call.argument<String>("sound"))
                    result.success(null)
                }
                "firedLog" -> result.success(AlarmScheduler.firedLog(this))
                "pickRingtone" -> {
                    val current = call.argument<String>("current")
                    val i = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                        putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALL)
                        putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                        putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                        putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Alarm sound")
                        if (!current.isNullOrEmpty()) {
                            putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(current))
                        }
                    }
                    ringtoneResult = result
                    try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(i, 2001)
                    } catch (e: Exception) {
                        ringtoneResult = null
                        result.success(null)
                    }
                }
                "pickFile" -> {
                    val mime = call.argument<String>("mime") ?: "*/*"
                    val i = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = mime
                    }
                    fileResult = result
                    try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(i, 2002)
                    } catch (e: Exception) {
                        fileResult = null
                        result.success(null)
                    }
                }
                "showEmergency" -> {
                    AlarmScheduler.showEmergency(
                        this,
                        call.argument<String>("title") ?: "Emergency card",
                        call.argument<String>("body") ?: ""
                    )
                    result.success(null)
                }
                "hideEmergency" -> {
                    AlarmScheduler.hideEmergency(this)
                    result.success(null)
                }
                "updateWidget" -> {
                    NextDoseWidget.save(
                        this,
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: ""
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 2002) {
            val r = fileResult ?: return
            fileResult = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                r.success(null)
                return
            }
            r.success(copyToCache(uri))
            return
        }
        if (requestCode != 2001) return
        val r = ringtoneResult ?: return
        ringtoneResult = null
        if (resultCode != RESULT_OK || data == null) {
            r.success(null)
            return
        }
        val uri: Uri? = if (Build.VERSION.SDK_INT >= 33) {
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        }
        if (uri == null) {
            r.success(null)
            return
        }
        val title = try {
            RingtoneManager.getRingtone(this, uri)?.getTitle(this) ?: "Custom sound"
        } catch (e: Exception) {
            "Custom sound"
        }
        r.success(mapOf("uri" to uri.toString(), "title" to title))
    }

    /** Copies a picked document into the app cache and returns its path. */
    private fun copyToCache(uri: Uri): String? {
        return try {
            var name = "picked"
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) name = c.getString(0) ?: name
            }
            val safe = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
            val out = File(cacheDir, "picked_${System.currentTimeMillis()}_$safe")
            contentResolver.openInputStream(uri)?.use { input ->
                out.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            out.absolutePath
        } catch (e: Exception) {
            null
        }
    }
}
