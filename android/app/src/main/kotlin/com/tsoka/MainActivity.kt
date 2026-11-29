package com.tsoka

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The channels LuxSav's notifications arrive on (Tanova's GuestPush::CHANNELS),
        // so a traveller can choose which they hear in the phone's settings.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NotificationManager::class.java)
            listOf(
                Triple("luxsav_bookings", "Bookings", "Booked, changed or cancelled"),
                Triple("luxsav_payments", "Payments", "Payment received"),
                Triple("luxsav_trip", "On your trip", "Pick-up reminders and check-in"),
            ).forEach { (id, name, about) ->
                nm.createNotificationChannel(
                    NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH).apply { description = about },
                )
            }
        }
    }
}
