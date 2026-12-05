package com.furkan.prayerapp.data

import android.content.Context
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

private val Context.locationDataStore by preferencesDataStore(name = "location_prefs")

object LocationPrefs {
    private val KEY_USE_GPS = booleanPreferencesKey("use_gps")
    private val KEY_CITY = stringPreferencesKey("city")
    private val KEY_COUNTRY = stringPreferencesKey("country")
    private val KEY_LATITUDE = doublePreferencesKey("latitude")
    private val KEY_LONGITUDE = doublePreferencesKey("longitude")
    private val KEY_LOCATION_ID = stringPreferencesKey("location_id")

    data class LocationSetting(
        val useGps: Boolean = true,
        val city: String? = null,
        val country: String? = null,
        val latitude: Double? = null,
        val longitude: Double? = null,
        val locationId: String? = null
    )

    fun flow(context: Context): Flow<LocationSetting> {
        return context.locationDataStore.data.map { prefs: Preferences ->
            LocationSetting(
                useGps = prefs[KEY_USE_GPS] ?: true,
                city = prefs[KEY_CITY],
                country = prefs[KEY_COUNTRY],
                latitude = prefs[KEY_LATITUDE],
                longitude = prefs[KEY_LONGITUDE],
                locationId = prefs[KEY_LOCATION_ID]
            )
        }
    }

    suspend fun read(context: Context): LocationSetting = flow(context).first()

    suspend fun save(context: Context, setting: LocationSetting) {
        context.locationDataStore.edit { prefs ->
            prefs[KEY_USE_GPS] = setting.useGps

            if (setting.city.isNullOrBlank()) prefs.remove(KEY_CITY) else prefs[KEY_CITY] = setting.city
            if (setting.country.isNullOrBlank()) prefs.remove(KEY_COUNTRY) else prefs[KEY_COUNTRY] = setting.country
            if (setting.latitude == null) prefs.remove(KEY_LATITUDE) else prefs[KEY_LATITUDE] = setting.latitude
            if (setting.longitude == null) prefs.remove(KEY_LONGITUDE) else prefs[KEY_LONGITUDE] = setting.longitude
            if (setting.locationId.isNullOrBlank()) prefs.remove(KEY_LOCATION_ID) else prefs[KEY_LOCATION_ID] = setting.locationId
        }
    }

    suspend fun saveModeAndCity(
        context: Context,
        useGps: Boolean,
        city: String?,
        country: String?,
        locationId: String? = null
    ) {
        val current = read(context)
        save(context, current.copy(useGps = useGps, city = city, country = country, locationId = locationId))
    }

    @Suppress("unused")
    suspend fun saveCoordinates(context: Context, latitude: Double?, longitude: Double?) {
        val current = read(context)
        save(context, current.copy(latitude = latitude, longitude = longitude))
    }
}
