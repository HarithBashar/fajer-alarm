package dev.harith.fajeralarm.fajer_alarm

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * The coming rings, as Dart planned them, kept where the phone can read them
 * before the user unlocks it after a restart.
 */
object AlarmStore {
    private const val FILE = "alarms"

    private fun prefs(context: Context) =
        context.createDeviceProtectedStorageContext().getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun save(context: Context, rings: List<JSONObject>) {
        prefs(context).edit().putString("rings", JSONArray(rings).toString()).apply()
    }

    fun rings(context: Context): List<JSONObject> {
        val text = prefs(context).getString("rings", null) ?: return emptyList()
        val array = JSONArray(text)
        return (0 until array.length()).map { array.getJSONObject(it) }.sortedBy { it.getLong("at") }
    }

    /** The ring that is sounding now, if any. */
    fun ringing(context: Context): JSONObject? =
        prefs(context).getString("ringing", null)?.let { JSONObject(it) }

    fun setRinging(context: Context, ring: JSONObject?) {
        prefs(context).edit().putString("ringing", ring?.toString()).commit()
    }
}
