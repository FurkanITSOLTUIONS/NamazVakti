package com.furkan.prayerapp.notifications

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.furkan.prayerapp.R

object NotificationHelper {
    // Kanal ID'lerini versiyonluyoruz ki eski ayarlar (sessiz vs) takılı kalmasın
    const val CHANNEL_ID_PREFIX = "prayer_channel_v3_"

    private fun canPostNotifications(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context, Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else true
    }

    /**
     * Tüm vakitler için kanalları oluşturur/günceller.
     */
    fun recreateAllChannels(
        context: Context,
        settings: com.furkan.prayerapp.data.Settings
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        
        createChannel(context, "fajr", context.getString(R.string.fajr), settings.adhanSoundFajr, settings.vibrationEnabled)
        createChannel(context, "dhuhr", context.getString(R.string.dhuhr), settings.adhanSoundDhuhr, settings.vibrationEnabled)
        createChannel(context, "asr", context.getString(R.string.asr), settings.adhanSoundAsr, settings.vibrationEnabled)
        createChannel(context, "maghrib", context.getString(R.string.maghrib), settings.adhanSoundMaghrib, settings.vibrationEnabled)
        createChannel(context, "isha", context.getString(R.string.isha), settings.adhanSoundIsha, settings.vibrationEnabled)
    }

    private fun createChannel(
        context: Context,
        prayerKey: String,
        channelName: String,
        soundUriString: String,
        vibrationEnabled: Boolean
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Generate ID based on sound to force recreation if sound changes
        val channelId = "${CHANNEL_ID_PREFIX}${prayerKey}_${soundUriString.hashCode()}"

        // Eski kanalı silmeye gerek yok, yeni ID ile yeni kanal açılacak.
        // Ancak temizlik için eski versiyonları silmek iyi olabilir ama şimdilik kalsın.

        val audioAttrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val soundUri = resolveSoundUri(context, soundUriString)

        val channel = NotificationChannel(
            channelId,
            channelName,
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Prayer time notification for $channelName"
            enableVibration(vibrationEnabled)
            vibrationPattern = if (vibrationEnabled) longArrayOf(0, 500, 200, 500) else null
            setSound(soundUri, audioAttrs)
        }
        nm.createNotificationChannel(channel)
    }

    /**
     * Ses URI'sini çözümler (kanal ve bildirim için ortak)
     */
    private fun resolveSoundUri(context: Context, soundUriString: String): Uri {
        return when (soundUriString) {
            "default" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            "nasip_sabah" -> Uri.parse("android.resource://${context.packageName}/${R.raw.nasip_sabah}")
            "nasip_ogle" -> Uri.parse("android.resource://${context.packageName}/${R.raw.nasip_ogle}")
            "nasip_ikindi" -> Uri.parse("android.resource://${context.packageName}/${R.raw.nasip_ikindi}")
            "nasip_aksam" -> Uri.parse("android.resource://${context.packageName}/${R.raw.nasip_aksam}")
            "nasip_yatsi" -> Uri.parse("android.resource://${context.packageName}/${R.raw.nasip_yatsi}")
            "adhan" -> Uri.parse("android.resource://${context.packageName}/${R.raw.adhan}")
            else -> {
                if (soundUriString.startsWith("nasip_")) {
                    // Fallback for dynamic names if any
                    @Suppress("DiscouragedApi")
                    val resId = context.resources.getIdentifier(soundUriString, "raw", context.packageName)
                    if (resId != 0) {
                        Uri.parse("android.resource://${context.packageName}/$resId")
                    } else {
                        RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    }
                } else {
                    try { Uri.parse(soundUriString) } catch(e: Exception) {
                        RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    }
                }
            }
        }
    }

    /**
     * Belirli bir vakit için ses ayarını (key) getirir
     */
    private fun getSoundKeyForPrayer(
        prayerName: String,
        settings: com.furkan.prayerapp.data.Settings
    ): String {
        return when(prayerName.lowercase()) {
            "fajr", "sabah", "imsak" -> settings.adhanSoundFajr
            "dhuhr", "ogle", "öğle" -> settings.adhanSoundDhuhr
            "asr", "ikindi" -> settings.adhanSoundAsr
            "maghrib", "aksam", "akşam" -> settings.adhanSoundMaghrib
            "isha", "yatsi", "yatsı" -> settings.adhanSoundIsha
            else -> settings.adhanSoundDhuhr
        }
    }

    fun showPrayerNotification(
        context: Context,
        prayerName: String, // Fajr, Dhuhr, etc.
        title: String,
        text: String,
        vibrationEnabled: Boolean,
        settings: com.furkan.prayerapp.data.Settings
    ) {
        if (!canPostNotifications(context)) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Vakit ismine göre temel key
        val prayerKey = when(prayerName.lowercase()) {
            "fajr", "sabah", "imsak" -> "fajr"
            "dhuhr", "ogle", "öğle" -> "dhuhr"
            "asr", "ikindi" -> "asr"
            "maghrib", "aksam", "akşam" -> "maghrib"
            "isha", "yatsi", "yatsı" -> "isha"
            else -> "dhuhr" // Fallback
        }

        // Ses key'ini al
        val soundKey = getSoundKeyForPrayer(prayerName, settings)
        
        // Kanal ID'si artık sese bağlı: prayer_channel_v3_asr_12345678
        val channelId = "${CHANNEL_ID_PREFIX}${prayerKey}_${soundKey.hashCode()}"

        // Kanalın var olduğundan emin ol (Proaktif oluşturma olsa da garanti olsun)
        // Not: createChannel private olduğu için burada tekrar çağırmak yerine
        // recreateAllChannels mantığını kullanabiliriz veya direkt oluşturabiliriz.
        // Basitlik için burada manuel oluşturma/kontrol yapmıyoruz, MainActivity'de yapıldı varsayıyoruz.
        // AMA: Eğer kullanıcı sesi değiştirdiyse ve recreateAllChannels çalışmadıysa (örn. arka planda),
        // burada kanal yoksa bildirim sessiz gider veya default kanala düşer.
        // Güvenlik için kanalı burada da oluşturmak en iyisi.
        
        // Kanal ismini bulmak için basit map
        val channelName = when(prayerKey) {
            "fajr" -> context.getString(R.string.fajr)
            "dhuhr" -> context.getString(R.string.dhuhr)
            "asr" -> context.getString(R.string.asr)
            "maghrib" -> context.getString(R.string.maghrib)
            "isha" -> context.getString(R.string.isha)
            else -> context.getString(R.string.prayer_times)
        }
        
        // Kanalı oluştur (varsa işlem yapmaz, yoksa oluşturur)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
             val audioAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
             val soundUri = resolveSoundUri(context, soundKey)
             
             if (nm.getNotificationChannel(channelId) == null) {
                 val channel = NotificationChannel(channelId, channelName, NotificationManager.IMPORTANCE_HIGH).apply {
                     description = "Prayer time notification for $channelName"
                     enableVibration(vibrationEnabled)
                     vibrationPattern = if (vibrationEnabled) longArrayOf(0, 500, 200, 500) else null
                     setSound(soundUri, audioAttrs)
                 }
                 nm.createNotificationChannel(channel)
             }
        }

        val soundUri = resolveSoundUri(context, soundKey)

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_launcher_foreground)
            .setContentTitle(title)
            .setContentText(text)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setSound(soundUri)
            .setAutoCancel(true)
            .build()

        try {
            nm.notify(title.hashCode(), notification)
        } catch (_: SecurityException) { }
    }
}
