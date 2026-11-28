package com.darkdevil178.medicine_tracker

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject

/**
 * Schedules and fires all reminders.
 *
 * Each alarm is a JSON object sent from Dart:
 *   code      request code (unique per alarm)
 *   notifId   notification id (retries of the same dose group share it)
 *   at        epoch millis
 *   type      "ring" (call-style) or "info" (normal notification)
 *   attempt   0, 1 or 2 for rings (0 = first ring, then +10 min, then +5 min)
 *   title, body, payload, sound, critical
 */
object AlarmScheduler {
    const val PREFS = "medtracker_alarms"
    const val ACTION_ALARM = "com.darkdevil178.medicine_tracker.ALARM"
    const val EXTRA_TYPE = "medtracker_type"
    const val EXTRA_PAYLOAD = "medtracker_payload"
    private const val INFO_CHANNEL = "info_v1"
    private const val EMERGENCY_CHANNEL = "emergency_v1"
    const val EMERGENCY_NOTIF_ID = 777001

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun alarmIntent(ctx: Context): Intent =
        Intent(ctx, AlarmReceiver::class.java).setAction(ACTION_ALARM)

    private fun stored(ctx: Context): JSONArray =
        try { JSONArray(prefs(ctx).getString("alarms", "[]")) } catch (e: Exception) { JSONArray() }

    private fun store(ctx: Context, arr: JSONArray) {
        prefs(ctx).edit().putString("alarms", arr.toString()).apply()
    }

    fun canExact(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 31) {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            return am.canScheduleExactAlarms()
        }
        return true
    }

    /** Replaces every scheduled alarm with the list from Dart. */
    fun scheduleAll(ctx: Context, json: String) {
        val old = stored(ctx)
        for (i in 0 until old.length()) {
            cancel(ctx, old.optJSONObject(i)?.optInt("code") ?: continue)
        }
        val now = System.currentTimeMillis()
        val incoming = try { JSONArray(json) } catch (e: Exception) { JSONArray() }
        val keep = JSONArray()
        for (i in 0 until incoming.length()) {
            val obj = incoming.optJSONObject(i) ?: continue
            if (obj.optLong("at") < now - 1000) continue
            schedule(ctx, obj)
            keep.put(obj)
        }
        store(ctx, keep)
    }

    /** After a restart or update: schedule again everything still in the future. */
    fun rescheduleStored(ctx: Context) {
        val now = System.currentTimeMillis()
        val arr = stored(ctx)
        val keep = JSONArray()
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            if (obj.optLong("at") < now - 1000) continue
            schedule(ctx, obj)
            keep.put(obj)
        }
        store(ctx, keep)
    }

    private fun schedule(ctx: Context, obj: JSONObject) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val at = obj.optLong("at")
        val code = obj.optInt("code")
        val pi = PendingIntent.getBroadcast(
            ctx, code,
            alarmIntent(ctx).putExtra("alarm", obj.toString()),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (canExact(ctx)) {
                if (obj.optString("type") == "ring") {
                    val show = PendingIntent.getActivity(
                        ctx, 0, Intent(ctx, MainActivity::class.java),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    am.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), pi)
                } else {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                }
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    private fun cancel(ctx: Context, code: Int) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            ctx, code, alarmIntent(ctx),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (pi != null) {
            am.cancel(pi)
            pi.cancel()
        }
    }

    /** Called by AlarmReceiver when an alarm goes off. */
    fun onFired(ctx: Context, obj: JSONObject) {
        val now = System.currentTimeMillis()
        // Remember when it fired, for the reliability log.
        val log = try { JSONArray(prefs(ctx).getString("fired", "[]")) } catch (e: Exception) { JSONArray() }
        log.put(JSONObject().put("at", obj.optLong("at")).put("fired", now)
            .put("title", obj.optString("title")).put("type", obj.optString("type")))
        val trimmed = JSONArray()
        val start = if (log.length() > 200) log.length() - 200 else 0
        for (i in start until log.length()) trimmed.put(log.get(i))
        prefs(ctx).edit().putString("fired", trimmed.toString()).apply()

        // Drop it from the stored list.
        val code = obj.optInt("code")
        val arr = stored(ctx)
        val keep = JSONArray()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optInt("code") != code) keep.put(o)
        }

        if (obj.optString("type") == "ring") {
            postRing(ctx, obj)
            val attempt = obj.optInt("attempt")
            if (attempt < 2 && !obj.optBoolean("test")) {
                val retry = JSONObject(obj.toString())
                retry.put("attempt", attempt + 1)
                retry.put("code", code + 1)
                retry.put("at", now + (if (attempt == 0) 10 else 5) * 60_000L)
                schedule(ctx, retry)
                keep.put(retry)
            }
        } else {
            postInfo(ctx, obj)
        }
        store(ctx, keep)
    }

    private fun ringChannel(ctx: Context, nm: NotificationManager, sound: Uri): String {
        val id = "ring_" + Integer.toHexString(sound.toString().hashCode())
        if (nm.getNotificationChannel(id) == null) {
            val ch = NotificationChannel(id, "Medicine alarm", NotificationManager.IMPORTANCE_HIGH)
            ch.description = "Call-style ring when medicines are due"
            ch.setSound(
                sound,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            ch.enableVibration(true)
            ch.vibrationPattern = longArrayOf(0, 900, 600, 900, 600, 900)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            ch.setBypassDnd(true)
            nm.createNotificationChannel(ch)
        }
        return id
    }

    private fun defaultAlarmUri(): Uri =
        RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM) ?: Settings.System.DEFAULT_ALARM_ALERT_URI

    fun postRing(ctx: Context, obj: JSONObject) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val soundStr = obj.optString("sound", "")
        val sound = if (soundStr.isEmpty()) defaultAlarmUri() else Uri.parse(soundStr)
        val channelId = ringChannel(ctx, nm, sound)

        if (obj.optBoolean("critical")) {
            try {
                val audio = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audio.setStreamVolume(
                    AudioManager.STREAM_ALARM,
                    audio.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0
                )
            } catch (e: Exception) { }
        }

        val notifId = obj.optInt("notifId")
        val open = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_TYPE, "ring")
            putExtra(EXTRA_PAYLOAD, obj.optString("payload"))
        }
        val pi = PendingIntent.getActivity(
            ctx, notifId, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val body = obj.optString("body")
        val n = Notification.Builder(ctx, channelId)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(obj.optString("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setFullScreenIntent(pi, true)
            .setContentIntent(pi)
            .setOngoing(true)
            .setAutoCancel(false)
            .setTimeoutAfter(60_000L)
            .build()
        n.flags = n.flags or Notification.FLAG_INSISTENT
        nm.notify(notifId, n)
        // If the app is on screen, open the ring screen straight away.
        // (Android blocks this when the app is in the background; the
        // full-screen notification covers that case.)
        try {
            ctx.startActivity(open)
        } catch (e: Exception) {
        }
    }

    private fun infoChannel(nm: NotificationManager) {
        if (nm.getNotificationChannel(INFO_CHANNEL) == null) {
            val ch = NotificationChannel(INFO_CHANNEL, "Reminders and summaries", NotificationManager.IMPORTANCE_DEFAULT)
            ch.description = "Refill, expiry, appointment and nightly summary notifications"
            nm.createNotificationChannel(ch)
        }
    }

    fun postInfo(ctx: Context, obj: JSONObject) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        infoChannel(nm)
        val notifId = obj.optInt("notifId")
        val open = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_TYPE, "info")
            putExtra(EXTRA_PAYLOAD, obj.optString("payload"))
        }
        val pi = PendingIntent.getActivity(
            ctx, notifId, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val body = obj.optString("body")
        val n = Notification.Builder(ctx, INFO_CHANNEL)
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle(obj.optString("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build()
        nm.notify(notifId, n)
    }

    fun stopRinging(ctx: Context, notifId: Int) {
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(notifId)
    }

    fun testRing(ctx: Context, sound: String?) {
        val obj = JSONObject()
            .put("code", 999_990)
            .put("notifId", 999_990)
            .put("at", System.currentTimeMillis() + 10_000L)
            .put("type", "ring")
            .put("attempt", 2)
            .put("test", true)
            .put("title", "Test alarm")
            .put("body", "If you can hear this with the phone locked, reminders will work.")
            .put("payload", "{\"test\":true}")
            .put("sound", sound ?: "")
        schedule(ctx, obj)
        val arr = stored(ctx)
        arr.put(obj)
        store(ctx, arr)
    }

    fun firedLog(ctx: Context): String = prefs(ctx).getString("fired", "[]") ?: "[]"

    fun showEmergency(ctx: Context, title: String, body: String) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(EMERGENCY_CHANNEL) == null) {
            val ch = NotificationChannel(EMERGENCY_CHANNEL, "Emergency card", NotificationManager.IMPORTANCE_LOW)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            ch.setShowBadge(false)
            nm.createNotificationChannel(ch)
        }
        val open = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_TYPE, "emergency")
            putExtra(EXTRA_PAYLOAD, "{}")
        }
        val pi = PendingIntent.getActivity(
            ctx, EMERGENCY_NOTIF_ID, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val n = Notification.Builder(ctx, EMERGENCY_CHANNEL)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setContentIntent(pi)
            .build()
        nm.notify(EMERGENCY_NOTIF_ID, n)
    }

    fun hideEmergency(ctx: Context) {
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(EMERGENCY_NOTIF_ID)
    }
}
