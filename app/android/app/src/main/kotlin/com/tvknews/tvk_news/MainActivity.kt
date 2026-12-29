package com.tvknews.tvk_news

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNewsNotificationChannel()
    }

    /**
     * Creates the "tvk_news" notification channel used by the news pipeline
     * (see ANDROID_NOTIFICATION_CHANNEL in pipeline/main.py). Creating it in the
     * app lets FCM deliver high-importance notifications with sound and vibration
     * on Android 8+.
     */
    private fun createNewsNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return

        // Re-creating an existing channel updates its display name/description
        // (so a renamed app also refreshes the channel shown in system settings).
        val channel = NotificationChannel(
            NEWS_CHANNEL_ID,
            "Arasiyal Seithi",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "தவெக மற்றும் விஜய் செய்தி அறிவிப்புகள்"
            enableVibration(true)
        }
        manager.createNotificationChannel(channel)
    }

    companion object {
        private const val NEWS_CHANNEL_ID = "tvk_news"
    }
}
