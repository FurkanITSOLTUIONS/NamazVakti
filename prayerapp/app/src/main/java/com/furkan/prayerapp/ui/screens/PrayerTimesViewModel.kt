package com.furkan.prayerapp.ui.screens

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.furkan.prayerapp.data.DailyPrayerTimes
import com.furkan.prayerapp.data.PrayerApi
import com.furkan.prayerapp.data.PrayerData
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import java.util.Calendar
import java.util.Locale

class PrayerTimesViewModel(application: Application) : AndroidViewModel(application) {

    private val _prayerTimes = MutableStateFlow<PrayerData?>(null)
    val prayerTimes: StateFlow<PrayerData?> = _prayerTimes

    private val _monthly = MutableStateFlow<List<DailyPrayerTimes>>(emptyList())
    val monthly: StateFlow<List<DailyPrayerTimes>> = _monthly

    private val _loading = MutableStateFlow(false)
    val loading: StateFlow<Boolean> = _loading

    private val _error = MutableStateFlow<String?>(null)
    val error: StateFlow<String?> = _error

    private val _nextPrayer = MutableStateFlow<Pair<String, String>?>(null)
    val nextPrayer: StateFlow<Pair<String, String>?> = _nextPrayer

    private val _countdown = MutableStateFlow("")
    val countdown: StateFlow<String> = _countdown

    init {
        startCountdownUpdater()
    }

    fun fetchPrayerTimes(latitude: Double, longitude: Double) {
        viewModelScope.launch {
            _loading.value = true
            _error.value = null
            try {
                val response = PrayerApi.getPrayerTimesByCoords(latitude, longitude)
                _prayerTimes.value = response.data
                updateNextPrayer()
            } catch (e: Exception) {
                _error.value = e.localizedMessage ?: "Bilinmeyen hata"
            } finally {
                _loading.value = false
            }
        }
    }

    fun fetchPrayerTimesSmart(city: String, country: String, locationId: String?) {
        viewModelScope.launch {
            _loading.value = true
            _error.value = null
            try {
                val response = if (!locationId.isNullOrBlank()) {
                    PrayerApi.getPrayerTimesById(locationId)
                } else {
                    PrayerApi.getPrayerTimesByCity(city, country)
                }
                _prayerTimes.value = response.data
                updateNextPrayer()
            } catch (e: Exception) {
                // If ID fetch fails (maybe ID changed?), fallback to city
                if (!locationId.isNullOrBlank()) {
                    try {
                        val response = PrayerApi.getPrayerTimesByCity(city, country)
                        _prayerTimes.value = response.data
                        updateNextPrayer()
                    } catch (e2: Exception) {
                        _error.value = e2.localizedMessage ?: "Bilinmeyen hata"
                    }
                } else {
                    _error.value = e.localizedMessage ?: "Bilinmeyen hata"
                }
            } finally {
                _loading.value = false
            }
        }
    }

    fun fetchPrayerTimesByCity(city: String, country: String) {
        fetchPrayerTimesSmart(city, country, null)
    }

    fun fetchMonthlyByCoords(year: Int, month: Int, latitude: Double, longitude: Double) {
        viewModelScope.launch {
            try {
                val response = PrayerApi.getMonthlyByCoords(year, month, latitude, longitude)
                _monthly.value = response.data
            } catch (e: Exception) {
                _error.value = e.localizedMessage
            }
        }
    }

    fun fetchMonthlyByCity(year: Int, month: Int, city: String, country: String) {
        viewModelScope.launch {
            try {
                val response = PrayerApi.getMonthlyByCity(year, month, city, country)
                _monthly.value = response.data
            } catch (e: Exception) {
                _error.value = e.localizedMessage
            }
        }
    }

    private fun parseToToday(time: String): Calendar {
        val parts = time.split(":")
        val h = parts.getOrNull(0)?.toIntOrNull() ?: 0
        val m = parts.getOrNull(1)?.toIntOrNull() ?: 0
        return Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, h)
            set(Calendar.MINUTE, m)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
    }

    private fun updateNextPrayer() {
        val times = _prayerTimes.value?.timings ?: return
        val now = Calendar.getInstance()
        val candidateList = listOf(
            "Fajr" to times.Fajr,
            "Dhuhr" to times.Dhuhr,
            "Asr" to times.Asr,
            "Maghrib" to times.Maghrib,
            "Isha" to times.Isha
        )

        var bestName: String? = null
        var bestTime: String? = null
        var bestCal: Calendar? = null

        for ((name, time) in candidateList) {
            val cal = parseToToday(time)
            if (cal.timeInMillis <= now.timeInMillis) {
                cal.add(Calendar.DAY_OF_YEAR, 1)
            }
            if (bestCal == null || cal.before(bestCal)) {
                bestCal = cal
                bestName = name
                bestTime = time
            }
        }

        if (bestName != null && bestTime != null) {
            _nextPrayer.value = bestName to bestTime
        } else {
            _nextPrayer.value = "Fajr" to times.Fajr
        }
    }

    private fun remainingMillis(targetTime: String): Long {
        val now = System.currentTimeMillis()
        val target = parseToToday(targetTime)
        if (target.timeInMillis <= now) target.add(Calendar.DAY_OF_YEAR, 1)
        return (target.timeInMillis - now).coerceAtLeast(0L)
    }

    private fun startCountdownUpdater() {
        viewModelScope.launch {
            while (true) {
                val next = _nextPrayer.value
                if (next != null) {
                    val remain = remainingMillis(next.second)
                    _countdown.value = formatDuration(remain)
                    if (remain <= 0L) {
                        updateNextPrayer()
                    }
                }
                delay(1000)
            }
        }
    }

    private fun formatDuration(ms: Long): String {
        val h = ms / 3_600_000
        val m = (ms % 3_600_000) / 60_000
        val s = (ms % 60_000) / 1_000
        return String.format(Locale.getDefault(), "%02d:%02d:%02d", h, m, s)
    }
}
