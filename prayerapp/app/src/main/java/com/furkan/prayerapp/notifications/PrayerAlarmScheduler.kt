package com.furkan.prayerapp.notifications

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import com.furkan.prayerapp.data.PrayerTimes
import java.text.SimpleDateFormat
import java.util.*

object PrayerAlarmScheduler {
    fun scheduleAll(context: Context, times: PrayerTimes) {
        val prayers = listOf(
            "Fajr" to times.Fajr,
            "Dhuhr" to times.Dhuhr,
            "Asr" to times.Asr,
            "Maghrib" to times.Maghrib,
            "Isha" to times.Isha
        )
        prayers.forEach { (name, time) -> schedule(context, name, time) }
    }

    private fun schedule(context: Context, prayerName: String, prayerTime: String) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
            putExtra("PRAYER_NAME", prayerName)
            putExtra("PRAYER_TIME", prayerTime)
        }

        val requestCode = prayerName.hashCode()
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val sdf = SimpleDateFormat("HH:mm", Locale.getDefault())
        val calendar = Calendar.getInstance().apply {
            val parsed = runCatching { sdf.parse(prayerTime) }.getOrNull()
            if (parsed != null) {
                val t = Calendar.getInstance()
                t.time = parsed
                set(Calendar.HOUR_OF_DAY, t.get(Calendar.HOUR_OF_DAY))
                set(Calendar.MINUTE, t.get(Calendar.MINUTE))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            } else {
                // Parse edilemezse bir sonraki 1 dakikaya kur (fallback)
                add(Calendar.MINUTE, 1)
            }
        }

        alarmManager.setExactAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            pendingIntent
        )
    }
}
