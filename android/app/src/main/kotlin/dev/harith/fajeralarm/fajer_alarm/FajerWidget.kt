package dev.harith.fajeralarm.fajer_alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/** Home screen widgets: the next prayer, the coming alarms, or both. */
abstract class FajerWidget : AppWidgetProvider() {
    enum class Mode { PRAYER, ALARMS, BOTH }

    abstract val mode: Mode

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, views(context, manager.getAppWidgetOptions(it))) }
        scheduleRefresh(context)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        manager.updateAppWidget(id, views(context, options))
    }

    private fun views(context: Context, options: Bundle): RemoteViews {
        val data = WidgetData.load(context)
        if (Build.VERSION.SDK_INT >= 31) {
            // The launcher picks the layout that fits the size the user chose.
            return RemoteViews(
                mapOf(
                    SizeF(110f, 110f) to build(context, data, R.layout.widget_small, 1),
                    SizeF(250f, 110f) to build(context, data, R.layout.widget_medium, 2),
                    SizeF(250f, 250f) to build(context, data, R.layout.widget_large, 4),
                ),
            )
        }
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
        return when {
            width >= 250 && height >= 250 -> build(context, data, R.layout.widget_large, 4)
            width >= 250 -> build(context, data, R.layout.widget_medium, 2)
            else -> build(context, data, R.layout.widget_small, 1)
        }
    }

    private fun build(context: Context, data: WidgetData, layout: Int, alarmRows: Int): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        val rtl = data.language == "ar"
        views.setInt(R.id.root, "setLayoutDirection", if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
        val open = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        views.setOnClickPendingIntent(R.id.root, open)

        // hijri date: its own line on the wider sizes, the label on the small one
        val hijri = data.hijriToday()
        if (layout != R.layout.widget_small) {
            views.setViewVisibility(R.id.hijri, if (hijri == null) View.GONE else View.VISIBLE)
            views.setTextViewText(R.id.hijri, hijri?.optString("text"))
        }

        // next prayer
        val showPrayer = mode != Mode.ALARMS
        views.setViewVisibility(R.id.prayer_block, if (showPrayer) View.VISIBLE else View.GONE)
        val next = data.nextPrayer()
        if (showPrayer && next != null) {
            val small = layout == R.layout.widget_small && hijri != null
            views.setTextViewText(R.id.label, if (small) hijri!!.optString("short") else "${data.nextLabel} · ${data.city}")
            views.setTextViewText(R.id.prayer_name, next.getString("name"))
            views.setTextViewText(R.id.prayer_time, next.getString("time"))
            val left = next.getLong("at") - System.currentTimeMillis()
            views.setChronometer(R.id.countdown, SystemClock.elapsedRealtime() + left, null, true)
            views.setChronometerCountDown(R.id.countdown, true)
        }

        // today's five times, on the wider sizes
        if (layout != R.layout.widget_small) {
            val day = data.dayOf(next)
            val showTimes = showPrayer || layout == R.layout.widget_large && mode == Mode.BOTH
            views.setViewVisibility(R.id.times_row, if (showTimes && day.size == 5) View.VISIBLE else View.GONE)
            val cells = listOf(R.id.cell0, R.id.cell1, R.id.cell2, R.id.cell3, R.id.cell4)
            val names = listOf(R.id.cell0_name, R.id.cell1_name, R.id.cell2_name, R.id.cell3_name, R.id.cell4_name)
            val times = listOf(R.id.cell0_time, R.id.cell1_time, R.id.cell2_time, R.id.cell3_time, R.id.cell4_time)
            day.forEachIndexed { i, prayer ->
                views.setTextViewText(names[i], prayer.getString("name"))
                views.setTextViewText(times[i], prayer.getString("time").substringBefore(' '))
                val active = prayer.getLong("at") == next?.getLong("at")
                views.setInt(cells[i], "setBackgroundResource", if (active) R.drawable.widget_chip_active else R.drawable.widget_chip)
            }
        }

        // alarms
        val showAlarms = mode != Mode.PRAYER
        val rows = if (mode == Mode.BOTH && layout == R.layout.widget_large) 3 else alarmRows
        views.setViewVisibility(R.id.alarm_block, if (showAlarms) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.alarms_label, if (data.alarms.isEmpty()) data.noAlarms else data.alarmsLabel)
        val ids = listOf(
            Triple(R.id.alarm0, R.id.alarm0_time, R.id.alarm0_title),
            Triple(R.id.alarm1, R.id.alarm1_time, R.id.alarm1_title),
            Triple(R.id.alarm2, R.id.alarm2_time, R.id.alarm2_title),
            Triple(R.id.alarm3, R.id.alarm3_time, R.id.alarm3_title),
        ).take(alarmRows)
        ids.forEachIndexed { i, (row, time, title) ->
            val alarm = data.alarms.getOrNull(i)
            views.setViewVisibility(row, if (alarm != null && i < rows) View.VISIBLE else View.GONE)
            if (alarm != null) {
                views.setTextViewText(time, alarm.getString("time"))
                views.setTextViewText(title, "${alarm.getString("title")} · ${alarm.getString("days")}")
            }
        }
        // A small "both" widget gives the room to the prayer when no alarm is set.
        if (mode == Mode.BOTH && layout == R.layout.widget_small && data.alarms.isEmpty()) {
            views.setViewVisibility(R.id.alarm_block, View.GONE)
        }
        return views
    }

    companion object {
        private val providers = listOf(PrayerWidget::class.java, AlarmsWidget::class.java, BothWidget::class.java)

        /** Redraws every widget, after the app changed its data. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            providers.forEach { provider ->
                val ids = manager.getAppWidgetIds(ComponentName(context, provider))
                if (ids.isNotEmpty()) {
                    context.sendBroadcast(
                        Intent(context, provider)
                            .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids),
                    )
                }
            }
        }

        /** Wakes the widgets when the shown prayer has passed, or at midnight for the new date. */
        private fun scheduleRefresh(context: Context) {
            val next = WidgetData.load(context).nextPrayer() ?: return
            val midnight = java.util.Calendar.getInstance().apply {
                add(java.util.Calendar.DAY_OF_YEAR, 1)
                set(java.util.Calendar.HOUR_OF_DAY, 0)
                set(java.util.Calendar.MINUTE, 0)
                set(java.util.Calendar.SECOND, 30)
            }.timeInMillis
            val intent = PendingIntent.getBroadcast(
                context,
                9,
                Intent(context, WidgetRefreshReceiver::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            context.getSystemService(AlarmManager::class.java)
                .setWindow(AlarmManager.RTC, minOf(next.getLong("at") + 1000, midnight), 60_000, intent)
        }
    }
}

class PrayerWidget : FajerWidget() {
    override val mode = Mode.PRAYER
}

class AlarmsWidget : FajerWidget() {
    override val mode = Mode.ALARMS
}

class BothWidget : FajerWidget() {
    override val mode = Mode.BOTH
}

class WidgetRefreshReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = FajerWidget.refreshAll(context)
}

/** The data Dart sent for the widgets, kept in the app's preferences. */
class WidgetData(private val json: JSONObject) {
    val language: String = json.optString("language", "ar")
    val city: String = json.optString("city")
    val nextLabel: String = json.optString("nextPrayer")
    val noAlarms: String = json.optString("noAlarms")
    val alarmsLabel: String = json.optString("alarmsTitle")
    private val prayers: List<JSONObject> = list("prayers")
    val alarms: List<JSONObject> = list("alarms").filter { it.getLong("at") > System.currentTimeMillis() }

    private fun list(key: String): List<JSONObject> {
        val array = json.optJSONArray(key) ?: JSONArray()
        return (0 until array.length()).map { array.getJSONObject(it) }
    }

    /** Today's Hijri date, as Dart wrote it for each coming day. */
    fun hijriToday(): JSONObject? {
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
        return list("hijri").firstOrNull { it.optString("date") == today }
    }

    fun nextPrayer(): JSONObject? = prayers.firstOrNull { it.getLong("at") > System.currentTimeMillis() }

    /** The five prayers of the day that [prayer] belongs to. */
    fun dayOf(prayer: JSONObject?): List<JSONObject> {
        val index = prayers.indexOf(prayer ?: return emptyList())
        val start = index - index % 5
        return prayers.subList(start, minOf(start + 5, prayers.size))
    }

    companion object {
        fun save(context: Context, data: Map<*, *>) {
            context.getSharedPreferences("widgets", Context.MODE_PRIVATE).edit()
                .putString("data", JSONObject(data).toString()).apply()
        }

        fun load(context: Context): WidgetData {
            val text = context.getSharedPreferences("widgets", Context.MODE_PRIVATE).getString("data", null)
            return WidgetData(if (text == null) JSONObject() else JSONObject(text))
        }
    }
}
