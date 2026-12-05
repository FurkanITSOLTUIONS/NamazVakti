package com.furkan.prayerapp

import android.app.Application
import androidx.appcompat.app.AppCompatDelegate
import androidx.core.os.LocaleListCompat
import com.furkan.prayerapp.data.SettingsPrefs
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking

class PrayerApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Uygulama açılışında kaydedilmiş dili uygula (soğuk başlatma)
        runBlocking {
            val s = SettingsPrefs.observe(this@PrayerApplication).first()
            val locales = if (s.language.isBlank() || s.language == "system") {
                LocaleListCompat.getEmptyLocaleList()
            } else {
                LocaleListCompat.forLanguageTags(s.language)
            }
            AppCompatDelegate.setApplicationLocales(locales)
        }
    }
}
