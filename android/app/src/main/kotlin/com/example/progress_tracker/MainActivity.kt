package com.example.progress_tracker

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.view.WindowManager
import android.app.Activity
import android.content.Intent
import android.provider.Settings
import android.os.Build
import android.net.Uri
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var keepScreenRequested = false
    override fun onPause() {
        audio?.setForeground(false)
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        super.onPause()
    }
    override fun onResume() {
        super.onResume()
        audio?.setForeground(true)
        if (keepScreenRequested) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
    private var audio: RpgAudio? = null
    private var pending: MethodChannel.Result? = null
    private var exportData: String? = null
    private val io = Executors.newSingleThreadExecutor()
    private var reminders: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(ReminderAlarms.TAP)?.let {
            reminders?.invokeMethod("reminderTap", it, object : MethodChannel.Result {
                override fun success(result: Any?) { intent.removeExtra(ReminderAlarms.TAP) }
                override fun error(code: String, message: String?, details: Any?) { }
                override fun notImplemented() { }
            })
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        reminders = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "progrpg/reminders").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method in setOf("schedule", "pending", "cancel", "cancelAll", "health")) {
                    // Persisting and restoring alarms must not block Flutter's UI thread.
                    io.execute {
                        try {
                            val response: Any? = when (call.method) {
                                "schedule" -> ReminderAlarms.schedule(applicationContext, call.arguments as Map<*, *>)
                                "pending" -> ReminderAlarms.pending(applicationContext)
                                "cancel" -> { ReminderAlarms.cancel(applicationContext, (call.arguments as Number).toInt()); null }
                                "cancelAll" -> { ReminderAlarms.clear(applicationContext); null }
                                else -> ReminderAlarms.health(applicationContext)
                            }
                            runOnUiThread { result.success(response) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("REMINDER_${e.javaClass.simpleName}",
                                "Android reminder operation failed (${e.javaClass.simpleName}).", null) }
                        }
                    }
                } else {
                    try {
                        when (call.method) {
                            "launchPayload" -> { val payload = intent.getStringExtra(ReminderAlarms.TAP); intent.removeExtra(ReminderAlarms.TAP); result.success(payload) }
                            "backgroundSettings" -> { startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))); result.success(null) }
                            else -> result.notImplemented()
                        }
                    } catch (e: Exception) {
                        result.error("REMINDER_${e.javaClass.simpleName}", "Android reminder operation failed (${e.javaClass.simpleName}).", null)
                    }
                }
            }
        }
        audio = RpgAudio(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "progrpg/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "timeZone" -> result.success(java.util.TimeZone.getDefault().id)
                    "setKeepScreenOn" -> {
                        keepScreenRequested = call.arguments == true
                        if (keepScreenRequested) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    "playClick", "playChime", "playFeedback" -> {
                        val cue = when (call.method) {
                            "playClick" -> "click"
                            "playChime" -> "reminder"
                            else -> call.arguments as? String ?: ""
                        }
                        audio?.play(cue, result) ?: result.error("AUDIO_UNAVAILABLE", "Audio is not ready.", null)
                    }
                    "reminderSettings" -> {
                        val intent = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            .putExtra(Settings.EXTRA_CHANNEL_ID, "progrpg_reminders_chime_v2")
                        else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        startActivity(intent)
                        result.success(true)
                    }
                    "notificationSettings" -> {
                        val intent = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        startActivity(intent)
                        result.success(true)
                    }
                    "version" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        result.success("${info.versionName} (${info.longVersionCodeCompat()})")
                    }
                    "openBackup", "saveBackup" -> {
                        if (pending != null) {
                            result.error("BUSY", "A file picker is already open.", null)
                        } else {
                            val saving = call.method == "saveBackup"
                            val data = call.argument<String>("data")
                            if (saving && (data == null || data.toByteArray(Charsets.UTF_8).size > 20 * 1024 * 1024)) {
                                result.error("SIZE", "Backup exceeds the supported size.", null)
                            } else {
                                pending = result
                                exportData = data
                                val intent = Intent(if (saving) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
                                    .addCategory(Intent.CATEGORY_OPENABLE)
                                    .setType(if (saving) "application/json" else "*/*")
                                if (saving) intent.putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "ProgRPG-backup.json")
                                try {
                                    startActivityForResult(intent, if (saving) 7401 else 7402)
                                } catch (e: Exception) {
                                    pending = null
                                    exportData = null
                                    result.error("PICKER", "Could not open the document picker.", null)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Android document picker compatibility callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 7401 && requestCode != 7402) return
        val result = pending ?: return
        val content = exportData
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending = null
            exportData = null
            result.success(if (requestCode == 7401) false else null)
            return
        }
        io.execute {
            try {
                val response: Any = if (requestCode == 7401) {
                    val stream = contentResolver.openOutputStream(uri, "wt")
                        ?: throw IllegalStateException("No output stream")
                    stream.use { it.write(requireNotNull(content).toByteArray(Charsets.UTF_8)); it.flush() }
                    true
                } else {
                    val stream = contentResolver.openInputStream(uri)
                        ?: throw IllegalStateException("No input stream")
                    stream.use {
                        val buffer = java.io.ByteArrayOutputStream()
                        val chunk = ByteArray(8192)
                        var count = it.read(chunk)
                        while (count != -1) {
                            if (buffer.size() + count > 20 * 1024 * 1024) throw IllegalArgumentException("File too large")
                            buffer.write(chunk, 0, count)
                            count = it.read(chunk)
                        }
                        buffer.toString("UTF-8")
                    }
                }
                runOnUiThread { pending = null; exportData = null; result.success(response) }
            } catch (e: Exception) {
                runOnUiThread {
                    pending = null
                    exportData = null
                    result.error("FILE_IO", "Could not read or save the file. Check its size, storage space and location.", null)
                }
            }
        }
    }

    override fun onDestroy() {
        audio?.release()
        audio = null
        io.shutdown()
        super.onDestroy()
    }

    private fun android.content.pm.PackageInfo.longVersionCodeCompat(): Long =
        if (android.os.Build.VERSION.SDK_INT >= 28) longVersionCode else versionCode.toLong()
}
