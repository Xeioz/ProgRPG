package com.example.progress_tracker

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.Activity
import android.content.Intent
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var exportData: String? = null
    private val io = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "progrpg/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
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

    private fun android.content.pm.PackageInfo.longVersionCodeCompat(): Long =
        if (android.os.Build.VERSION.SDK_INT >= 28) longVersionCode else versionCode.toLong()
}
