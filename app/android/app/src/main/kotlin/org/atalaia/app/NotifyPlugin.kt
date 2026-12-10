// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

package org.atalaia.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Local notifications for the site inbox (lib/platform/local_notifications.dart;
 * draft RFC "player profile, game session and after-action", increment 12,
 * decision PRF-28): kudos received, an achievement earned, a leaderboard
 * published. The app reads the inbox itself while it is open and posts one
 * local notification for each new item; there is no push (no FCM) and no
 * server key. The text comes from Dart, already in the app's language.
 *
 * Channel `org.atalaia.app/notify`:
 *   "post" {id, title, text} -> true when posted, false when the person has
 *       turned notifications off (Android 13 asks for POST_NOTIFICATIONS, which
 *       DevicePlugin's requestPermission does; the manifest declares it).
 *       The channel "inbox" has default importance; a tap opens the app.
 *   "enabled" -> Bool : whether a notification would be shown now.
 */
class NotifyPlugin(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "org.atalaia.app/notify")

    init {
        channel.setMethodCallHandler(this)
    }

    private fun allowed(): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission("android.permission.POST_NOTIFICATIONS") !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.areNotificationsEnabled()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "enabled" -> result.success(allowed())
            "post" -> {
                val id = call.argument<Int>("id")
                val title = call.argument<String>("title")
                val text = call.argument<String>("text")
                if (id == null || title == null || text == null || !allowed()) {
                    result.success(false)
                    return
                }
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.getNotificationChannel(CHANNEL) == null) {
                    nm.createNotificationChannel(
                        NotificationChannel(CHANNEL, "Atalaia inbox", NotificationManager.IMPORTANCE_DEFAULT),
                    )
                }
                val open = PendingIntent.getActivity(
                    context,
                    1,
                    Intent(context, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
                val n = android.app.Notification.Builder(context, CHANNEL)
                    .setSmallIcon(R.drawable.ic_stat_atalaia)
                    .setContentTitle(title)
                    .setContentText(text)
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build()
                nm.notify(BASE_ID + (id and 0xFFFF), n)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private companion object {
        const val CHANNEL = "inbox"
        const val BASE_ID = 7000
    }
}
