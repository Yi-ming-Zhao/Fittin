package com.example.fittin_v2

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat

class MainActivity : FlutterActivity() {
    private var notificationReply: MethodChannel.Result? = null

    private fun backgroundStatus(): Map<String, Boolean> {
        val power = getSystemService(POWER_SERVICE) as PowerManager
        return mapOf(
            "notificationsEnabled" to NotificationManagerCompat.from(this).areNotificationsEnabled(),
            "batteryUnrestricted" to (Build.VERSION.SDK_INT < 23 || power.isIgnoringBatteryOptimizations(packageName)),
            "powerSaveMode" to power.isPowerSaveMode
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fittin/gym-display")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "clipFrameRate" -> {
                        val id = call.argument<String>("id")
                        if (id == null || !id.matches(Regex("[0-9a-f]{64}"))) {
                            result.success(null)
                        } else Thread {
                            val extractor = android.media.MediaExtractor()
                            val fps = try {
                                extractor.setDataSource(java.io.File(filesDir, "set-clips/$id.mp4").absolutePath)
                                (0 until extractor.trackCount).map { extractor.getTrackFormat(it) }
                                    .firstOrNull { it.getString(android.media.MediaFormat.KEY_MIME)?.startsWith("video/") == true }
                                    ?.let { if (it.containsKey(android.media.MediaFormat.KEY_FRAME_RATE))
                                        it.getInteger(android.media.MediaFormat.KEY_FRAME_RATE).toDouble() else null }
                            } catch (_: Exception) { null } finally { extractor.release() }
                            runOnUiThread { result.success(fps) }
                        }.start()
                    }
                    "awake" -> {
                        val flag = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                        if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                        result.success(null)
                    }
                    "rest" -> {
                        val manager = getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager
                        val until = call.argument<Number>("until")?.toLong() ?: 0L
                        val duration = until - System.currentTimeMillis()
                        if (duration <= 0) manager.cancel(7413)
                        else if (NotificationManagerCompat.from(this).areNotificationsEnabled()) {
                            val channel = "fittin_strength_rest"
                            if (Build.VERSION.SDK_INT >= 26) {
                                manager.createNotificationChannel(android.app.NotificationChannel(channel,
                                    "Fittin · Rest", android.app.NotificationManager.IMPORTANCE_LOW))
                            }
                            val notification = androidx.core.app.NotificationCompat.Builder(this, channel)
                                .setSmallIcon(applicationInfo.icon).setContentTitle(call.argument<String>("title"))
                                .setWhen(until).setUsesChronometer(true).setChronometerCountDown(true)
                                .setOnlyAlertOnce(true).setSilent(true).setOngoing(true)
                                .setTimeoutAfter(duration).setVisibility(androidx.core.app.NotificationCompat.VISIBILITY_PUBLIC)
                                .build()
                            try { manager.notify(7413, notification) } catch (_: SecurityException) { }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fittin/cardio-background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(backgroundStatus())
                    "requestNotification" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                            notificationReply == null) {
                            notificationReply = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7412)
                        } else {
                            result.success(backgroundStatus())
                        }
                    }
                    "openSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName")))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7412) {
            notificationReply?.success(backgroundStatus())
            notificationReply = null
        }
    }

    override fun onDestroy() {
        notificationReply?.success(null)
        notificationReply = null
        super.onDestroy()
    }
}
