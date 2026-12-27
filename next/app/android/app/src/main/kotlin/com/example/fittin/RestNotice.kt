package com.example.fittin

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * The rest between two sets on the lock screen: one silent notification that Android counts up
 * by itself. When the planned rest is over, an alarm shows it again with the other title and
 * colour, also when the app sleeps. The alarm may come a little late: exact ones need a
 * permission that a rest is not worth.
 */
object RestNotice {
    private const val ID = 7413
    private const val CHANNEL = "fittin_rest"

    /** Nobody rests longer: the workout was left open. */
    private const val LONGEST = 3_600_000L

    fun show(context: Context, notice: Bundle) {
        val now = System.currentTimeMillis()
        val since = notice.getLong("since")
        val end = notice.getLong("end")
        val over = end in 1..now
        val left = since + LONGEST - now
        if (left <= 0 || !NotificationManagerCompat.from(context).areNotificationsEnabled()) {
            return hide(context)
        }
        val manager = manager(context)
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, notice.getString("channel"), NotificationManager.IMPORTANCE_LOW)
            )
        }
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_rest)
            .setColor(notice.getInt(if (over) "overColor" else "color"))
            .setContentTitle(notice.getString(if (over) "overTitle" else "title"))
            .setContentText(notice.getString("text"))
            .setContentIntent(open?.let { PendingIntent.getActivity(context, 0, it, flags) })
            .setWhen(since)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setOngoing(true)
            .setTimeoutAfter(left)
            .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()
        try {
            manager.notify(ID, notification)
        } catch (_: SecurityException) {
            return
        }
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val alarm = alarm(context, notice)
        if (end > now) alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, end, alarm) else alarms.cancel(alarm)
    }

    fun hide(context: Context) {
        manager(context).cancel(ID)
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarm(context, Bundle()))
    }

    private fun manager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private const val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    private fun alarm(context: Context, notice: Bundle) = PendingIntent.getBroadcast(
        context, 0, Intent(context, RestOver::class.java).putExtras(notice), flags
    )
}

/** The planned rest is over. */
class RestOver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        intent.extras?.let { RestNotice.show(context, it) }
    }
}
