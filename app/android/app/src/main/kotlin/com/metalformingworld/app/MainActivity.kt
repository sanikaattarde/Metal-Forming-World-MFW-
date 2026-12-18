package com.metalformingworld.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    // The channel the manifest names as FCM's default, so a notification
    // shows under the app's own channel and not Firebase's fallback one.
    // Creating it again updates only its name and description, and Android
    // keeps the reader's choices for it.
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val channel = NotificationChannel(
            getString(R.string.default_notification_channel_id),
            getString(R.string.notification_channel_name),
            NotificationManager.IMPORTANCE_DEFAULT,
        )
        channel.description = getString(R.string.notification_channel_description)
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Issue file storage for MOD-06 (CODING_STANDARDS.md section 8.2):
        // app-specific internal storage that Auto Backup leaves out, and the
        // free space before a download (RS FR-STATE-004).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mfw/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "issueDirectory" -> {
                        val dir = File(noBackupFilesDir, "issues")
                        if (dir.isDirectory || dir.mkdirs()) {
                            result.success(dir.absolutePath)
                        } else {
                            result.error("storage", null, null)
                        }
                    }
                    "freeBytes" -> {
                        val path = call.arguments as? String ?: noBackupFilesDir.absolutePath
                        try {
                            result.success(StatFs(path).availableBytes)
                        } catch (error: IllegalArgumentException) {
                            result.error("storage", null, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
