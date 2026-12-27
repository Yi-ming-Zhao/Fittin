package com.example.fittin

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat

/** What Dart cannot ask: whether Android lets an activity be recorded with the screen off (as in 1.6). */
class MainActivity : FlutterActivity() {
    /** Runs when the lifter has answered whether the app may show notifications. */
    private var answered: (() -> Unit)? = null

    private fun askNotifications(then: () -> Unit) {
        if (Build.VERSION.SDK_INT >= 33 && answered == null &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            answered = then
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7412)
        } else {
            then()
        }
    }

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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fittin/session")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "awake" -> {
                        if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    "allowRest" -> askNotifications {
                        result.success(NotificationManagerCompat.from(this).areNotificationsEnabled())
                    }
                    "rest" -> {
                        if (call.arguments == null) RestNotice.hide(this) else RestNotice.show(this, Bundle().apply {
                            for (key in listOf("title", "overTitle", "text", "channel")) putString(key, call.argument(key))
                            for (key in listOf("since", "end")) putLong(key, call.argument<Number>(key)?.toLong() ?: 0L)
                            for (key in listOf("color", "overColor")) putInt(key, call.argument<Number>(key)?.toInt() ?: 0)
                        })
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fittin/cardio-background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(backgroundStatus())
                    "requestNotification" -> askNotifications { result.success(backgroundStatus()) }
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
            answered?.invoke()
            answered = null
        }
    }

    override fun onDestroy() {
        answered?.invoke()
        answered = null
        super.onDestroy()
    }
}
