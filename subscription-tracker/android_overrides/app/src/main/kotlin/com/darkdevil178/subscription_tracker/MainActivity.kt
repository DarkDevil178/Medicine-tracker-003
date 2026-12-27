package com.darkdevil178.subscription_tracker

import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Reminders.createChannels(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "subs/native").setMethodCallHandler { call, result ->
            when (call.method) {
                "syncReminders" -> {
                    Reminders.replaceAll(this, call.arguments as? String ?: "[]")
                    result.success(null)
                }
                "updateWidgets" -> {
                    WidgetData.save(this, call.arguments as? String ?: "{}")
                    result.success(null)
                }
                "notificationsOn" -> {
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    result.success(nm.areNotificationsEnabled())
                }
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT >= 33) {
                        requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1001)
                    }
                    result.success(null)
                }
                "openNotificationSettings" -> {
                    val i = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    try {
                        startActivity(i)
                    } catch (e: Exception) {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                    }
                    result.success(null)
                }
                "pinWidget" -> {
                    val cls = if (call.arguments == "future") FutureWidget::class.java else NextWidget::class.java
                    val m = AppWidgetManager.getInstance(this)
                    result.success(m.isRequestPinAppWidgetSupported && m.requestPinAppWidget(ComponentName(this, cls), null, null))
                }
                "pickText" -> {
                    pick?.success(null)
                    pick = result
                    val i = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }
                    try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(i, 2002)
                    } catch (e: Exception) {
                        pick = null
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 2002) return
        val r = pick ?: return
        pick = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            r.success(null)
            return
        }
        r.success(try {
            contentResolver.openInputStream(uri)?.use { it.readBytes().toString(Charsets.UTF_8) } ?: ""
        } catch (e: Exception) {
            ""
        })
    }
}
