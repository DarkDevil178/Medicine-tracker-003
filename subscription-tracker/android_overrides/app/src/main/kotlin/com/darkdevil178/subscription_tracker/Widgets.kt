package com.darkdevil178.subscription_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale

/** What the app last saved for the widgets. Dates are worked out here, so they stay right each day. */
object WidgetData {
    private const val PREFS = "widgets"

    fun save(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("data", json).apply()
        refresh(ctx)
    }

    fun read(ctx: Context): JSONObject = try {
        JSONObject(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", "{}") ?: "{}")
    } catch (e: Exception) {
        JSONObject()
    }

    fun refresh(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        for (id in m.getAppWidgetIds(ComponentName(ctx, NextWidget::class.java))) NextWidget.render(ctx, m, id)
        for (id in m.getAppWidgetIds(ComponentName(ctx, FutureWidget::class.java))) FutureWidget.render(ctx, m, id)
    }

    fun open(ctx: Context): PendingIntent = PendingIntent.getActivity(
        ctx, 2, Intent(ctx, MainActivity::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    fun background(data: JSONObject): Int = when (data.optString("mood")) {
        "forest" -> R.drawable.widget_forest
        "cobalt" -> R.drawable.widget_cobalt
        "rose" -> R.drawable.widget_rose
        else -> R.drawable.widget_dusk
    }

    private val colors = intArrayOf(
        R.color.s0, R.color.s1, R.color.s2, R.color.s3, R.color.s4, R.color.s5, R.color.s6, R.color.s7
    )

    fun color(ctx: Context, i: Int): Int = ctx.getColor(if (i in 0..7) colors[i] else R.color.w_rest)

    /** Same grouping as the app: 1,55,760 for rupees, 155,760 for the rest. */
    fun money(v: Double, symbol: String): String {
        val cents = Math.round(v * 100)
        val s = (cents / 100).toString()
        val head = s.dropLast(3)
        val step = if (symbol == "₹") 2 else 3
        val grouped = if (head.isEmpty()) s
        else head.reversed().chunked(step).joinToString(",").reversed() + "," + s.takeLast(3)
        val frac = cents % 100
        return if (frac == 0L || cents >= 1_000_000) symbol + grouped
        else symbol + grouped + "." + frac.toString().padStart(2, '0')
    }
}

/** Next three deductions, plus what is left this month. */
class NextWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    companion object {
        private val rows = intArrayOf(R.id.row0, R.id.row1, R.id.row2)
        private val dots = intArrayOf(R.id.dot0, R.id.dot1, R.id.dot2)
        private val names = intArrayOf(R.id.name0, R.id.name1, R.id.name2)
        private val whens = intArrayOf(R.id.when0, R.id.when1, R.id.when2)
        private val amts = intArrayOf(R.id.amt0, R.id.amt1, R.id.amt2)

        private fun whenText(d: LocalDate, now: LocalDate): String =
            when (val n = ChronoUnit.DAYS.between(now, d)) {
                0L -> "Today"
                1L -> "Tomorrow"
                in 2L..7L -> "In $n days"
                else -> d.format(DateTimeFormatter.ofPattern("d MMM", Locale.ENGLISH))
            }

        fun render(ctx: Context, m: AppWidgetManager, id: Int) {
            val v = RemoteViews(ctx.packageName, R.layout.widget_next)
            v.setOnClickPendingIntent(R.id.root, WidgetData.open(ctx))
            val data = WidgetData.read(ctx)
            v.setInt(R.id.root, "setBackgroundResource", WidgetData.background(data))
            val now = LocalDate.now()
            val pays = data.optJSONArray("pays")
            var left = 0.0
            var shown = 0
            for (i in 0 until (pays?.length() ?: 0)) {
                val o = pays!!.getJSONObject(i)
                val d = LocalDate.parse(o.getString("day"))
                if (d.isBefore(now)) continue
                if (d.year == now.year && d.month == now.month) left += o.getDouble("amount")
                if (shown < 3) {
                    v.setViewVisibility(rows[shown], View.VISIBLE)
                    v.setInt(dots[shown], "setColorFilter", WidgetData.color(ctx, o.getInt("color")))
                    v.setTextViewText(names[shown], o.getString("name"))
                    val w = whenText(d, now)
                    v.setTextViewText(whens[shown], if (o.optBoolean("trial")) "$w, trial ends" else w)
                    v.setTextViewText(amts[shown], o.getString("text"))
                    shown++
                }
            }
            for (i in shown until 3) v.setViewVisibility(rows[i], View.GONE)
            v.setTextViewText(R.id.left, WidgetData.money(left, data.optString("symbol", "₹")))
            v.setViewVisibility(R.id.empty, if (shown == 0) View.VISIBLE else View.GONE)
            m.updateAppWidget(id, v)
        }
    }
}

/** The 20-year total over its stacked graph. */
class FutureWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    companion object {
        fun render(ctx: Context, m: AppWidgetManager, id: Int) {
            val v = RemoteViews(ctx.packageName, R.layout.widget_future)
            v.setOnClickPendingIntent(R.id.root, WidgetData.open(ctx))
            val data = WidgetData.read(ctx)
            v.setInt(R.id.root, "setBackgroundResource", WidgetData.background(data))
            val layers = data.optJSONArray("layers")
            if (layers == null || layers.length() == 0) {
                v.setTextViewText(R.id.label, "In 20 years")
                v.setTextViewText(R.id.total, "Nothing yet")
                v.setTextViewText(R.id.goal, "Add a subscription to see its real cost")
                v.setViewVisibility(R.id.graph, View.GONE)
                m.updateAppWidget(id, v)
                return
            }
            v.setTextViewText(R.id.label, "By ${data.optInt("year")} you will have paid")
            v.setTextViewText(R.id.total, data.optString("total"))
            v.setTextViewText(R.id.goal, data.optString("goal"))
            v.setViewVisibility(R.id.goal, if (data.optString("goal").isEmpty()) View.GONE else View.VISIBLE)
            v.setViewVisibility(R.id.graph, View.VISIBLE)

            val w = 720
            val h = 220
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            val stacks = (0 until layers.length()).map { i ->
                val o = layers.getJSONObject(i)
                val cum = o.getJSONArray("cum")
                o.getInt("color") to DoubleArray(cum.length()) { cum.getDouble(it) }
            }
            val n = stacks[0].second.size - 1
            val max = stacks.sumOf { it.second[n] }.coerceAtLeast(1.0)
            fun x(i: Int) = w * i.toFloat() / n
            fun y(value: Double) = (h - value / max * (h - 4)).toFloat()
            var base = DoubleArray(n + 1)
            val fill = Paint(Paint.ANTI_ALIAS_FLAG)
            val gap = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR)
                style = Paint.Style.STROKE
                strokeWidth = 4f
            }
            for ((color, cum) in stacks) {
                val top = DoubleArray(n + 1) { base[it] + cum[it] }
                val p = Path()
                p.moveTo(x(0), y(top[0]))
                for (i in 1..n) p.lineTo(x(i), y(top[i]))
                for (i in n downTo 0) p.lineTo(x(i), y(base[i]))
                p.close()
                fill.color = WidgetData.color(ctx, color)
                c.drawPath(p, fill)
                val line = Path()
                line.moveTo(x(0), y(top[0]))
                for (i in 1..n) line.lineTo(x(i), y(top[i]))
                c.drawPath(line, gap)
                base = top
            }
            v.setImageViewBitmap(R.id.graph, bmp)
            m.updateAppWidget(id, v)
        }
    }
}
