package com.furkan.prayerapp.data

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")

data class Settings(
    val notificationsEnabled: Boolean = true,
    val vibrationEnabled: Boolean = true,
    val calculationMethod: Int = 13,   // Aladhan yöntem ID (13: Diyanet/Türkiye)
    val language: String = "tr",       // Varsayılan Türkçe
    val adhanSoundFajr: String = "default",
    val adhanSoundDhuhr: String = "default",
    val adhanSoundAsr: String = "default",
    val adhanSoundMaghrib: String = "default",
    val adhanSoundIsha: String = "default",
    val darkMode: Boolean = false,
    val apiSource: String = "diyanet",
    val uiScale: Float = 1.0f
)

object SettingsPrefs {
    private val NOTIFICATIONS_KEY = booleanPreferencesKey("notifications_enabled")
    private val VIBRATION_KEY = booleanPreferencesKey("vibration_enabled")
    private val CALCULATION_METHOD_KEY = intPreferencesKey("calculation_method")
    private val LANGUAGE_KEY = stringPreferencesKey("language")
    
    // Eski tekli ayar yerine yenileri
    private val ADHAN_SOUND_FAJR_KEY = stringPreferencesKey("adhan_sound_fajr")
    private val ADHAN_SOUND_DHUHR_KEY = stringPreferencesKey("adhan_sound_dhuhr")
    private val ADHAN_SOUND_ASR_KEY = stringPreferencesKey("adhan_sound_asr")
    private val ADHAN_SOUND_MAGHRIB_KEY = stringPreferencesKey("adhan_sound_maghrib")
    private val ADHAN_SOUND_ISHA_KEY = stringPreferencesKey("adhan_sound_isha")
    
    private val DARK_MODE_KEY = booleanPreferencesKey("dark_mode")
    private val API_SOURCE_KEY = stringPreferencesKey("api_source")
    private val UI_SCALE_KEY = androidx.datastore.preferences.core.floatPreferencesKey("ui_scale")

    fun observe(context: Context): Flow<Settings> {
        return context.dataStore.data.map { prefs ->
            Settings(
                notificationsEnabled = prefs[NOTIFICATIONS_KEY] ?: true,
                vibrationEnabled = prefs[VIBRATION_KEY] ?: true,
                calculationMethod = prefs[CALCULATION_METHOD_KEY] ?: 13,
                language = prefs[LANGUAGE_KEY] ?: "tr",
                adhanSoundFajr = prefs[ADHAN_SOUND_FAJR_KEY] ?: "default",
                adhanSoundDhuhr = prefs[ADHAN_SOUND_DHUHR_KEY] ?: "default",
                adhanSoundAsr = prefs[ADHAN_SOUND_ASR_KEY] ?: "default",
                adhanSoundMaghrib = prefs[ADHAN_SOUND_MAGHRIB_KEY] ?: "default",
                adhanSoundIsha = prefs[ADHAN_SOUND_ISHA_KEY] ?: "default",
                darkMode = prefs[DARK_MODE_KEY] ?: false,
                apiSource = prefs[API_SOURCE_KEY] ?: "diyanet",
                uiScale = prefs[UI_SCALE_KEY] ?: 1.0f
            )
        }
    }

    suspend fun update(context: Context, transform: (Settings) -> Settings) {
        context.dataStore.edit { prefs ->
            val current = Settings(
                notificationsEnabled = prefs[NOTIFICATIONS_KEY] ?: true,
                vibrationEnabled = prefs[VIBRATION_KEY] ?: true,
                calculationMethod = prefs[CALCULATION_METHOD_KEY] ?: 13,
                language = prefs[LANGUAGE_KEY] ?: "tr",
                adhanSoundFajr = prefs[ADHAN_SOUND_FAJR_KEY] ?: "default",
                adhanSoundDhuhr = prefs[ADHAN_SOUND_DHUHR_KEY] ?: "default",
                adhanSoundAsr = prefs[ADHAN_SOUND_ASR_KEY] ?: "default",
                adhanSoundMaghrib = prefs[ADHAN_SOUND_MAGHRIB_KEY] ?: "default",
                adhanSoundIsha = prefs[ADHAN_SOUND_ISHA_KEY] ?: "default",
                darkMode = prefs[DARK_MODE_KEY] ?: false,
                apiSource = prefs[API_SOURCE_KEY] ?: "diyanet",
                uiScale = prefs[UI_SCALE_KEY] ?: 1.0f
            )
            val updated = transform(current)

            prefs[NOTIFICATIONS_KEY] = updated.notificationsEnabled
            prefs[VIBRATION_KEY] = updated.vibrationEnabled
            prefs[CALCULATION_METHOD_KEY] = updated.calculationMethod
            prefs[LANGUAGE_KEY] = updated.language
            
            prefs[ADHAN_SOUND_FAJR_KEY] = updated.adhanSoundFajr
            prefs[ADHAN_SOUND_DHUHR_KEY] = updated.adhanSoundDhuhr
            prefs[ADHAN_SOUND_ASR_KEY] = updated.adhanSoundAsr
            prefs[ADHAN_SOUND_MAGHRIB_KEY] = updated.adhanSoundMaghrib
            prefs[ADHAN_SOUND_ISHA_KEY] = updated.adhanSoundIsha
            prefs[DARK_MODE_KEY] = updated.darkMode
            prefs[API_SOURCE_KEY] = updated.apiSource
            prefs[UI_SCALE_KEY] = updated.uiScale
        }
    }
}
