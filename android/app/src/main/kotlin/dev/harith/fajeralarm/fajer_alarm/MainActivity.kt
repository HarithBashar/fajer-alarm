package dev.harith.fajeralarm.fajer_alarm

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.IntentCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import kotlin.concurrent.thread

/** Hosts Flutter and answers the "fajer_alarm/native" channel. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val shared = mutableListOf<String>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        followRinging()
        receiveShare(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        followRinging()
        receiveShare(intent)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val methods = MethodChannel(engine.dartExecutor.binaryMessenger, "fajer_alarm/native")
        methods.setMethodCallHandler { call, result ->
            when (call.method) {
                "setAlarms" -> {
                    val list = call.arguments as List<*>
                    AlarmStore.save(this, list.map { JSONObject(it as Map<*, *>) })
                    AlarmScheduler.scheduleNext(this)
                    result.success(null)
                }
                "getRinging" -> {
                    // A ring saved by a process that has since died is over.
                    if (!RingService.isRunning) AlarmStore.setRinging(this, null)
                    result.success(AlarmStore.ringing(this)?.let { toMap(it) })
                }
                "stopRinging" -> {
                    RingService.stop(this)
                    result.success(null)
                }
                "permissions" -> result.success(permissions())
                "requestPermission" -> {
                    requestPermission(call.arguments as String)
                    result.success(null)
                }
                "importMedia" -> {
                    val source = call.argument<String>("source")!!
                    val target = call.argument<String>("target")!!
                    thread {
                        MediaImporter.import(
                            this,
                            source,
                            target,
                            done = { length -> runOnUiThread { result.success(length) } },
                            failed = { code -> runOnUiThread { result.error(code, code, null) } },
                        )
                    }
                }
                "updateWidgets" -> {
                    WidgetData.save(this, call.arguments as Map<*, *>)
                    FajerWidget.refreshAll(this)
                    result.success(null)
                }
                "takeShared" -> {
                    result.success(shared.toList())
                    shared.clear()
                }
                else -> result.notImplemented()
            }
        }
        channel = methods
        RingService.listener = { ring ->
            runOnUiThread {
                followRinging()
                methods.invokeMethod("ringing", ring?.let { toMap(it) })
            }
        }
        EventChannel(engine.dartExecutor.binaryMessenger, "fajer_alarm/heading").setStreamHandler(HeadingStream())
    }

    /** Shows the app over the lock screen only while an alarm rings. */
    private fun followRinging() {
        val ringing = RingService.isRunning && AlarmStore.ringing(this) != null
        setShowWhenLocked(ringing)
        setTurnScreenOn(ringing)
    }

    private fun toMap(json: JSONObject): Map<String, Any?> =
        json.keys().asSequence().associateWith { key -> json.get(key).takeIf { it != JSONObject.NULL } }

    private fun permissions(): Map<String, Boolean> {
        val result = linkedMapOf<String, Boolean>()
        if (Build.VERSION.SDK_INT >= 33) {
            result["notifications"] =
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        }
        if (Build.VERSION.SDK_INT in 31..32) {
            result["exactAlarm"] = getSystemService(AlarmManager::class.java).canScheduleExactAlarms()
        }
        if (Build.VERSION.SDK_INT >= 34) {
            result["fullScreen"] = getSystemService(NotificationManager::class.java).canUseFullScreenIntent()
        }
        result["battery"] = getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName)
        return result
    }

    private fun requestPermission(name: String) {
        val app = Uri.parse("package:$packageName")
        when (name) {
            "notifications" -> if (Build.VERSION.SDK_INT >= 33) {
                if (shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS) ||
                    !getSharedPreferences("asked", MODE_PRIVATE).getBoolean("notifications", false)
                ) {
                    getSharedPreferences("asked", MODE_PRIVATE).edit().putBoolean("notifications", true).apply()
                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                } else {
                    // Android no longer shows the prompt, so open the app's settings.
                    startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                }
            }
            "exactAlarm" -> if (Build.VERSION.SDK_INT >= 31) {
                startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, app))
            }
            "fullScreen" -> if (Build.VERSION.SDK_INT >= 34) {
                startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, app))
            }
            "battery" -> startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    /** Copies a clip shared from another app, so Dart can import it. */
    private fun receiveShare(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND) return
        val uri = IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java) ?: return
        intent.action = null
        thread {
            try {
                val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                    if (it.moveToFirst()) it.getString(0) else null
                } ?: "clip"
                val folder = File(cacheDir, "shared").apply { mkdirs() }
                val file = File(folder, name.replace('/', '_'))
                contentResolver.openInputStream(uri)?.use { input -> file.outputStream().use { input.copyTo(it) } }
                runOnUiThread {
                    shared.add(file.absolutePath)
                    channel?.invokeMethod("shared", null)
                }
            } catch (_: Exception) {
                // An unreadable share is ignored; the user can still pick the file.
            }
        }
    }

    /** Magnetic heading in degrees from the rotation vector sensor. */
    private inner class HeadingStream : EventChannel.StreamHandler, SensorEventListener {
        private var sink: EventChannel.EventSink? = null
        private val sensors get() = getSystemService(SensorManager::class.java)

        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            if (sensor == null) {
                events.error("no_compass", null, null)
                return
            }
            sink = events
            sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
        }

        override fun onCancel(arguments: Any?) {
            sensors.unregisterListener(this)
            sink = null
        }

        override fun onSensorChanged(event: SensorEvent) {
            val rotation = FloatArray(9)
            val angles = FloatArray(3)
            SensorManager.getRotationMatrixFromVector(rotation, event.values)
            SensorManager.getOrientation(rotation, angles)
            val degrees = (Math.toDegrees(angles[0].toDouble()) + 360) % 360
            sink?.success(degrees)
        }

        override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit
    }
}
