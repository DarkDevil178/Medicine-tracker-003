package com.darkdevil178.medicine_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Home-screen widget showing the next dose. Text is pushed from the app. */
class NextDoseWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    companion object {
        private const val PREFS = "medtracker_widget"

        fun save(ctx: Context, title: String, body: String) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("title", title)
                .putString("body", body)
                .apply()
            val manager = AppWidgetManager.getInstance(ctx)
            val ids = manager.getAppWidgetIds(ComponentName(ctx, NextDoseWidget::class.java))
            for (id in ids) render(ctx, manager, id)
        }

        fun render(ctx: Context, manager: AppWidgetManager, id: Int) {
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val views = RemoteViews(ctx.packageName, R.layout.next_dose_widget)
            views.setTextViewText(R.id.widget_title, prefs.getString("title", "Open the app") ?: "")
            views.setTextViewText(R.id.widget_body, prefs.getString("body", "") ?: "")
            val pi = PendingIntent.getActivity(
                ctx, 4242, Intent(ctx, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pi)
            manager.updateAppWidget(id, views)
        }
    }
}
