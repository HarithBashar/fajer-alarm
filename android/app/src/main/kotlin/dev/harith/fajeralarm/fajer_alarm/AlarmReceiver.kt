package dev.harith.fajeralarm.fajer_alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Fired by AlarmManager: starts the ringing and schedules the next ring. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val at = intent.getLongExtra("at", 0)
        // Up to two minutes late still rings; older rings were missed for good.
        val ring = AlarmStore.rings(context).firstOrNull { it.getLong("at") == at }
        if (ring != null && System.currentTimeMillis() - at < 2 * 60 * 1000) {
            RingService.start(context, ring)
        }
        AlarmScheduler.scheduleNext(context)
    }
}

/** After a restart, an update or a clock change, the schedule is set again. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AlarmScheduler.scheduleNext(context)
    }
}
