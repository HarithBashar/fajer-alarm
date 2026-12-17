package dev.harith.fajeralarm.fajer_alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Hands the next ring to AlarmManager.setAlarmClock, the one API that rings on
 * time through Doze and shows the alarm icon in the status bar. Only the
 * soonest ring is scheduled; each ring schedules the one after it.
 */
object AlarmScheduler {
    private const val REQUEST = 7

    fun scheduleNext(context: Context) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val operation = PendingIntent.getBroadcast(
            context,
            REQUEST,
            Intent(context, AlarmReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.cancel(operation)
        val next = AlarmStore.rings(context).firstOrNull { it.getLong("at") > System.currentTimeMillis() } ?: return
        if (Build.VERSION.SDK_INT in Build.VERSION_CODES.S..Build.VERSION_CODES.S_V2 && !manager.canScheduleExactAlarms()) {
            return
        }
        val show = PendingIntent.getActivity(
            context,
            REQUEST,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val at = next.getLong("at")
        val fire = PendingIntent.getBroadcast(
            context,
            REQUEST,
            Intent(context, AlarmReceiver::class.java).putExtra("at", at),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), fire)
    }
}
