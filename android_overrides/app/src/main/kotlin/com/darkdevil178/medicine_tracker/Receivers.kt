package com.darkdevil178.medicine_tracker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/** Fires when a scheduled alarm time is reached. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val raw = intent.getStringExtra("alarm") ?: return
        val obj = try { JSONObject(raw) } catch (e: Exception) { return }
        AlarmScheduler.onFired(context, obj)
    }
}

/** Puts alarms back after a restart, app update or clock change. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AlarmScheduler.rescheduleStored(context)
    }
}
