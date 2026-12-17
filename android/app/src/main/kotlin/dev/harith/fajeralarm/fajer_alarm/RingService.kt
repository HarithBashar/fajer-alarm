package dev.harith.fajeralarm.fajer_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import org.json.JSONObject
import java.io.File

/**
 * Plays the alarm until it is stopped: looping sound that grows louder,
 * vibration, and a notification that opens the full-screen ringing page.
 */
class RingService : Service() {
    companion object {
        private const val CHANNEL = "alarm_ringing"
        private const val NOTIFICATION = 41
        private const val ACTION_STOP = "stop"
        private const val LIMIT_MS = 15 * 60 * 1000L

        /** False after the app's process was restarted, whatever was saved. */
        var isRunning = false

        /** Told when ringing starts or stops, so an open app can follow. */
        var listener: ((JSONObject?) -> Unit)? = null

        fun start(context: Context, ring: JSONObject) {
            AlarmStore.setRinging(context, ring)
            context.startForegroundService(Intent(context, RingService::class.java))
        }

        fun stop(context: Context) {
            context.startService(Intent(context, RingService::class.java).setAction(ACTION_STOP))
        }
    }

    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private var volume = .15f

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val ring = AlarmStore.ringing(this)
        if (intent?.action == ACTION_STOP || ring == null) {
            finish()
            return START_NOT_STICKY
        }
        ServiceCompat.startForeground(
            this,
            NOTIFICATION,
            notification(ring),
            if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED else 0,
        )
        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "fajer:ringing")
            .apply { acquire(LIMIT_MS) }
        isRunning = true
        play(ring)
        if (ring.optBoolean("vibrate", true)) vibrate()
        handler.postDelayed({ finish() }, LIMIT_MS)
        listener?.invoke(ring)
        return START_NOT_STICKY
    }

    private fun play(ring: JSONObject) {
        player?.release()
        val media = MediaPlayer()
        media.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build(),
        )
        try {
            setSource(media, ring)
        } catch (_: Exception) {
            // A missing or locked user file falls back to the first Fajr sound.
            media.reset()
            media.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build())
            setAsset(media, "assets/sounds/fajr_ya_qawmana.mp3")
        }
        media.isLooping = true
        media.setVolume(volume, volume)
        media.prepare()
        media.start()
        player = media
        rampVolume()
    }

    private fun setSource(media: MediaPlayer, ring: JSONObject) {
        val file = ring.optString("file").takeIf { it.isNotEmpty() && it != "null" }
        if (file != null) {
            media.setDataSource(File(file).absolutePath)
        } else {
            setAsset(media, ring.getString("asset"))
        }
    }

    private fun setAsset(media: MediaPlayer, asset: String) {
        assets.openFd("flutter_assets/$asset").use {
            media.setDataSource(it.fileDescriptor, it.startOffset, it.length)
        }
    }

    /** From quiet to full over thirty seconds, a gentler way to wake up. */
    private fun rampVolume() {
        handler.postDelayed({
            val media = player ?: return@postDelayed
            volume = (volume + .03f).coerceAtMost(1f)
            media.setVolume(volume, volume)
            if (volume < 1f) rampVolume()
        }, 1000)
    }

    private fun vibrate() {
        val device = if (Build.VERSION.SDK_INT >= 31) {
            getSystemService(VibratorManager::class.java).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Vibrator::class.java)
        }
        val pattern = longArrayOf(0, 600, 900)
        device.vibrate(
            VibrationEffect.createWaveform(pattern, 0),
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build(),
        )
        vibrator = device
    }

    private fun notification(ring: JSONObject): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(CHANNEL, getString(R.string.channel_alarm), NotificationManager.IMPORTANCE_HIGH)
        channel.setSound(null, null)
        channel.enableVibration(false)
        channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        manager.createNotificationChannel(channel)

        val open = PendingIntent.getActivity(
            this,
            1,
            Intent(this, MainActivity::class.java)
                .putExtra("ringing", true)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(ring.optString("title"))
            .setContentText(ring.optString("body"))
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
        // With the challenge on, stopping only happens on the ringing page.
        if (!ring.optBoolean("challenge")) {
            val stop = PendingIntent.getService(
                this,
                2,
                Intent(this, RingService::class.java).setAction(ACTION_STOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            builder.addAction(0, ring.optString("stopLabel", getString(R.string.stop)), stop)
        }
        return builder.build()
    }

    private fun finish() {
        isRunning = false
        handler.removeCallbacksAndMessages(null)
        player?.release()
        player = null
        vibrator?.cancel()
        vibrator = null
        wakeLock?.takeIf { it.isHeld }?.release()
        AlarmStore.setRinging(this, null)
        listener?.invoke(null)
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacksAndMessages(null)
        player?.release()
        vibrator?.cancel()
        wakeLock?.takeIf { it.isHeld }?.release()
        super.onDestroy()
    }
}
