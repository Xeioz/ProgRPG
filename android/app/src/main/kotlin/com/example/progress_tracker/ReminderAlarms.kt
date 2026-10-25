package com.example.progress_tracker

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneId

/** Durable alarms contain primitive JSON only; no Flutter engine or reflective
 * plugin model decoding is needed when Android wakes the receiver. */
object ReminderAlarms {
    const val CHANNEL = "progrpg_reminders_chime_v2"
    const val TAP = "progrpgReminderPayload"
    private const val STORE = "progrpg_native_reminders_v1"
    private val receiverWork = java.util.concurrent.Executors.newSingleThreadExecutor()
    fun dispatch(c: Context, id: Int?, finish: () -> Unit) {
        receiverWork.execute {
            try { if (id == null) restore(c) else receive(c, id) }
            catch (e: Exception) { event(c, id ?: -1, "receiver_error", e.javaClass.simpleName) }
            finally { finish() }
        }
    }
    private const val TEST_ID = 2147483003
    private fun prefs(c: Context) = c.getSharedPreferences(STORE, Context.MODE_PRIVATE)
    private fun manager(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    private fun intent(c: Context, id: Int) = Intent(c, ReminderAlarmReceiver::class.java)
        .setAction("${c.packageName}.REMINDER.$id").putExtra("id", id)
    private fun token(c: Context, id: Int, create: Boolean) = PendingIntent.getBroadcast(
        c, id, intent(c, id), PendingIntent.FLAG_IMMUTABLE or
            if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE)
    private fun read(c: Context, id: Int): JSONObject? = prefs(c).getString("alarm_$id", null)?.let {
        try { JSONObject(it) } catch (_: Exception) { null }
    }
    private fun save(c: Context, r: JSONObject) {
        check(prefs(c).edit().putString("alarm_${r.getInt("id")}", r.toString()).commit()) {
            "Could not save the reminder."
        }
    }

    @Synchronized fun schedule(c: Context, args: Map<*, *>): Map<String, Any> {
        val id = (args["id"] as Number).toInt()
        require(id in 1 until 2147483000 || id == TEST_ID)
        val minute = (args["dailyMinute"] as? Number)?.toInt()
        val epoch = if (minute != null) ReminderTiming.nextDaily(minute, System.currentTimeMillis(), args["skipToday"] == true)
            else (args["epoch"] as Number).toLong()
        require(epoch > System.currentTimeMillis()) { "Reminder time must be in the future." }
        val r = JSONObject().put("id", id).put("epoch", epoch)
            .put("title", args["title"]).put("body", args["body"])
            .put("payload", args["payload"] ?: "").put("kind", args["kind"] ?: "deadline")
            .put("dailyMinute", minute ?: -1).put("zone", ZoneId.systemDefault().id)
            .put("deadline", (args["deadline"] as? Number)?.toLong() ?: 0L)
            .put("skipDate", if (args["skipToday"] == true) java.time.LocalDate.now().toString() else "")
        try { arm(c, r) }
        catch (e: Exception) {
            cancel(c, id)
            event(c, id, "registration_error", e.javaClass.simpleName)
            throw e
        }
        event(c, id, "registered", "${r.getLong("epoch")} (${r.getString("timing")})")
        return mapOf("id" to id, "epoch" to r.getLong("epoch"), "timing" to r.getString("timing"))
    }

    private fun arm(c: Context, r: JSONObject) {
        val am = manager(c)
        val pi = requireNotNull(token(c, r.getInt("id"), true))
        val exact = Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()
        r.put("timing", if (exact) "precise" else "approximate")
        // Persist before registration so a receiver can always read its record.
        save(c, r)
        try {
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, r.getLong("epoch"), pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, r.getLong("epoch"), pi)
        } catch (e: SecurityException) {
            r.put("timing", "approximate")
            save(c, r)
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, r.getLong("epoch"), pi)
        } catch (e: Exception) {
            cancel(c, r.getInt("id"))
            event(c, r.getInt("id"), "registration_error", e.javaClass.simpleName)
            throw e
        }
    }

    @Synchronized fun cancel(c: Context, id: Int) {
        token(c, id, false)?.let { manager(c).cancel(it); it.cancel() }
        check(prefs(c).edit().remove("alarm_$id").commit())
        NotificationManagerCompat.from(c).cancel(id)
    }
    @Synchronized fun clear(c: Context) {
        pending(c).forEach { cancel(c, it["id"] as Int) }
    }
    @Synchronized fun pending(c: Context): List<Map<String, Any>> = prefs(c).all.keys
        .filter { it.startsWith("alarm_") }.mapNotNull { key ->
            val id = key.removePrefix("alarm_").toIntOrNull() ?: return@mapNotNull null
            val r = read(c, id) ?: return@mapNotNull null
            mapOf("id" to id, "title" to r.optString("title"), "body" to r.optString("body"),
                "payload" to r.optString("payload"), "epoch" to r.getLong("epoch"),
                "kind" to r.optString("kind"), "timing" to r.optString("timing"),
                "tokenPresent" to (token(c, id, false) != null))
        }

    @Synchronized private fun event(c: Context, id: Int, state: String, detail: String) {
        val p = prefs(c)
        val old = try { JSONArray(p.getString("events", "[]")) } catch (_: Exception) { JSONArray() }
        val next = JSONArray()
        for (i in maxOf(0, old.length() - 19) until old.length()) next.put(old.get(i))
        val entry = JSONObject().put("id", id).put("state", state)
            .put("at", System.currentTimeMillis()).put("detail", detail)
        next.put(entry)
        val edit = p.edit().putString("events", next.toString())
        if (state.endsWith("error") || state == "blocked") edit.putString("last_error", entry.toString())
        edit.commit()
    }

    fun health(c: Context): Map<String, Any> {
        val pm = c.getSystemService(Context.POWER_SERVICE) as PowerManager
        return mapOf("engine" to "Native Android AlarmManager v1",
            "device" to "${Build.MANUFACTURER} ${Build.MODEL} · Android ${Build.VERSION.RELEASE}",
            "batteryUnrestricted" to pm.isIgnoringBatteryOptimizations(c.packageName),
            "events" to (prefs(c).getString("events", "[]") ?: "[]"),
            "lastError" to (prefs(c).getString("last_error", "") ?: ""))
    }

    @Synchronized fun receive(c: Context, id: Int) {
        val r = read(c, id) ?: return
        // Ignore a superseded broadcast already queued when a quest was edited.
        if (r.getLong("epoch") > System.currentTimeMillis() + 1000) return
        event(c, id, "receiver_started", "expected=${r.getLong("epoch")}")
        val minute = r.optInt("dailyMinute", -1)
        if (minute >= 0) {
            try {
                val next = JSONObject(r.toString()).put("epoch", ReminderTiming.nextDaily(minute, System.currentTimeMillis(), false))
                arm(c, next)
            } catch (e: Exception) { event(c, id, "repeat_error", e.javaClass.simpleName) }
        } else {
            prefs(c).edit().remove("alarm_$id").commit()
            token(c, id, false)?.cancel()
        }
        try {
            val nm = NotificationManagerCompat.from(c)
            if (!nm.areNotificationsEnabled()) {
                event(c, id, "blocked", "Android notifications disabled")
                return
            }
            val systemNm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                systemNm.createNotificationChannel(NotificationChannel(CHANNEL, "ProgRPG quest reminders", NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(android.net.Uri.parse("android.resource://${c.packageName}/${R.raw.reminder_chime}"),
                        android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_NOTIFICATION).build())
                    enableVibration(true)
                })
                if (systemNm.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) {
                    event(c, id, "blocked", "Quest reminder channel disabled")
                    return
                }
            }
            val launch = Intent(c, MainActivity::class.java)
                .setAction("${c.packageName}.OPEN_REMINDER.$id")
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(TAP, r.optString("payload"))
            val tap = PendingIntent.getActivity(c, id, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val logo = android.graphics.BitmapFactory.decodeResource(c.resources, R.drawable.progrpg_notification_large,
                android.graphics.BitmapFactory.Options().apply { inSampleSize = 4 })
            val notification = NotificationCompat.Builder(c, CHANNEL)
                .setLargeIcon(logo)
                .setSmallIcon(R.drawable.ic_notification).setContentTitle(r.getString("title"))
                .setContentText(r.getString("body")).setStyle(NotificationCompat.BigTextStyle().bigText(r.getString("body")))
                .setPriority(NotificationCompat.PRIORITY_HIGH).setAutoCancel(true).setContentIntent(tap).build()
            nm.notify(id, notification)
            event(c, id, "posted", "Android accepted notify(); visibility/sound not confirmed")
        } catch (e: Exception) { event(c, id, "delivery_error", e.javaClass.simpleName) }
    }

    @Synchronized fun restore(c: Context) {
        pending(c).forEach { item ->
            val id = item["id"] as Int
            val r = read(c, id) ?: return@forEach
            try {
                val now = System.currentTimeMillis()
                val minute = r.optInt("dailyMinute", -1)
                if (minute >= 0) {
                    // Only an explicitly completed day is excluded; a time-zone
                    // change must not preserve the old zone's next calendar date.
                    var next = Instant.ofEpochMilli(ReminderTiming.nextDaily(minute, now, false)).atZone(ZoneId.systemDefault())
                    val skipped = r.optString("skipDate", "")
                    if (skipped.isNotEmpty()) {
                        val skippedDate = java.time.LocalDate.parse(skipped)
                        if (!next.toLocalDate().isAfter(skippedDate)) next = skippedDate.plusDays(1)
                            .atTime(minute / 60, minute % 60).atZone(ZoneId.systemDefault())
                    }
                    r.put("epoch", next.toInstant().toEpochMilli()).put("zone", ZoneId.systemDefault().id)
                } else if (r.getLong("epoch") <= now) {
                    if (r.optLong("deadline", 0) > now) r.put("epoch", now + 1500)
                    else { cancel(c, id); event(c, id, "expired", "Past test or deadline removed after restart"); return@forEach }
                }
                arm(c, r)
                event(c, id, "restored", r.getLong("epoch").toString())
            } catch (e: Exception) { event(c, id, "restore_error", e.javaClass.simpleName) }
        }
    }
}

class ReminderAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        ReminderAlarms.dispatch(context.applicationContext, intent.getIntExtra("id", -1)) { pending.finish() }
    }
}

class ReminderRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action in setOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
                Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
                AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED)) {
            val pending = goAsync()
            ReminderAlarms.dispatch(context.applicationContext, null) { pending.finish() }
        }
    }
}
