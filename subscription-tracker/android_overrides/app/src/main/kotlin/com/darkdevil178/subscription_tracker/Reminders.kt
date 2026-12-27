package com.darkdevil178.subscription_tracker

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import org.json.JSONArray
import org.json.JSONObject

/** Schedules the reminders the app has planned. Kept on the phone so they survive a restart. */
object Reminders {
    private const val PREFS = "reminders"
    private const val DUE = "due"
    private const val TRIAL = "trial"

    fun createChannels(ctx: Context) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.createNotificationChannel(
            NotificationChannel(DUE, "Upcoming deductions", NotificationManager.IMPORTANCE_DEFAULT)
        )
        val loud = NotificationChannel(TRIAL, "Free trials ending", NotificationManager.IMPORTANCE_HIGH)
        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        loud.setSound(
            sound,
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        )
        loud.enableVibration(true)
        loud.vibrationPattern = longArrayOf(0, 500, 250, 500, 250, 500)
        nm.createNotificationChannel(loud)
    }

    private fun read(ctx: Context): JSONArray = try {
        JSONArray(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("list", "[]"))
    } catch (e: Exception) {
        JSONArray()
    }

    private fun intent(ctx: Context, o: JSONObject): PendingIntent = PendingIntent.getBroadcast(
        ctx, o.optInt("id"),
        Intent(ctx, ReminderReceiver::class.java).putExtra("reminder", o.toString()),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    fun replaceAll(ctx: Context, json: String) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val old = read(ctx)
        for (i in 0 until old.length()) am.cancel(intent(ctx, old.getJSONObject(i)))
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("list", json).apply()
        schedule(ctx)
    }

    fun schedule(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val list = read(ctx)
        val now = System.currentTimeMillis()
        for (i in 0 until list.length()) {
            val o = list.getJSONObject(i)
            val at = o.optLong("at")
            // A reminder missed while the phone was off still shows if it is under 12 hours old.
            if (at < now - 12 * 3600_000L || shown(ctx, o)) continue
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, maxOf(at, now + 2000), intent(ctx, o))
        }
    }

    private fun shown(ctx: Context, o: JSONObject) =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong("last", 0) >= o.optLong("at")

    fun show(ctx: Context, o: JSONObject) {
        createChannels(ctx)
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit().putLong("last", maxOf(prefs.getLong("last", 0), o.optLong("at"))).apply()
        val open = PendingIntent.getActivity(
            ctx, 1, Intent(ctx, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val body = o.optString("body")
        val n = Notification.Builder(ctx, if (o.optBoolean("trial")) TRIAL else DUE)
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(o.optString("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(o.optInt("id"), n)
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val raw = intent.getStringExtra("reminder") ?: return
        val o = try { JSONObject(raw) } catch (e: Exception) { return }
        Reminders.show(context, o)
        WidgetData.refresh(context)
    }
}

/** Puts reminders back after a restart, app update or clock change. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Reminders.schedule(context)
        WidgetData.refresh(context)
    }
}
