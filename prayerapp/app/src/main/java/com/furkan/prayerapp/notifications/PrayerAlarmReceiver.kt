package com.furkan.prayerapp.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.furkan.prayerapp.R
import com.furkan.prayerapp.data.SettingsPrefs
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

class PrayerAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val rawName = intent.getStringExtra("PRAYER_NAME") ?: return
        val prayerTime = intent.getStringExtra("PRAYER_TIME") ?: ""

        CoroutineScope(Dispatchers.IO).launch {
            val settings = SettingsPrefs.observe(context).first()
            if (!settings.notificationsEnabled) return@launch

            // Dil ayarını uygula
            val locale = java.util.Locale(settings.language)
            val config = android.content.res.Configuration(context.resources.configuration)
            config.setLocale(locale)
            val localizedContext = context.createConfigurationContext(config)

            val displayName = localizePrayerName(localizedContext, rawName)

            NotificationHelper.showPrayerNotification(
                context = localizedContext, // Localized context kullan
                prayerName = rawName,
                title = "🕌 $displayName",
                text = "$displayName ${localizedContext.getString(R.string.prayer_time)} $prayerTime",
                vibrationEnabled = settings.vibrationEnabled,
                settings = settings
            )
        }
    }

    private fun localizePrayerName(ctx: Context, raw: String): String {
        return when (raw.trim().lowercase()) {
            "fajr", "sabah" -> ctx.getString(R.string.fajr)
            "sunrise", "gunes", "shuruq", "shurooq" -> ctx.getString(R.string.sunrise)
            "dhuhr", "zuhr", "ogle" -> ctx.getString(R.string.dhuhr)
            "asr", "ikindi" -> ctx.getString(R.string.asr)
            "maghrib", "maghrub", "maghrip", "aksam" -> ctx.getString(R.string.maghrib)
            "isha", "yatsi", "isha'a", "isha’a" -> ctx.getString(R.string.isha)
            else -> raw
        }
    }
}
