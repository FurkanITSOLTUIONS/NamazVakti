package com.furkan.prayerapp.data

import com.google.gson.annotations.SerializedName
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import retrofit2.http.GET
import retrofit2.http.Path
import java.text.SimpleDateFormat
import java.util.*
import okhttp3.OkHttpClient
import java.util.concurrent.TimeUnit

/* ============================================
   EZAN VAKTI API (YENİ)
   Base URL: https://ezanvakti.emushaf.net/
   ============================================ */

interface EzanVaktiApi {
    @GET("ulkeler")
    suspend fun getCountries(): List<EzanVaktiCountry>

    @GET("sehirler/{ulkeId}")
    suspend fun getCities(@Path("ulkeId") ulkeId: String): List<EzanVaktiCity>

    @GET("ilceler/{sehirId}")
    suspend fun getDistricts(@Path("sehirId") sehirId: String): List<EzanVaktiDistrict>

    @GET("vakitler/{id}")
    suspend fun getTimes(@Path("id") id: String): List<EzanVaktiTime>

    companion object {
        private const val BASE_URL = "https://ezanvakti.emushaf.net/"
        val instance: EzanVaktiApi by lazy {
            val client = OkHttpClient.Builder()
                .connectTimeout(60, TimeUnit.SECONDS)
                .readTimeout(60, TimeUnit.SECONDS)
                .writeTimeout(60, TimeUnit.SECONDS)
                .addInterceptor { chain ->
                    val request = chain.request().newBuilder()
                        .addHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                        .build()
                    chain.proceed(request)
                }
                .build()

            Retrofit.Builder()
                .baseUrl(BASE_URL)
                .client(client)
                .addConverterFactory(GsonConverterFactory.create())
                .build()
                .create(EzanVaktiApi::class.java)
        }
    }
}

/* ============================================
   API MODELS
   ============================================ */

data class EzanVaktiCountry(
    @SerializedName("UlkeID") val ulkeId: String,
    @SerializedName("UlkeAdi") val ulkeAdi: String,
    @SerializedName("UlkeAdiEn") val ulkeAdiEn: String
)

data class EzanVaktiCity(
    @SerializedName("SehirID") val sehirId: String,
    @SerializedName("SehirAdi") val sehirAdi: String,
    @SerializedName("SehirAdiEn") val sehirAdiEn: String
)

data class EzanVaktiDistrict(
    @SerializedName("IlceID") val ilceId: String,
    @SerializedName("IlceAdi") val ilceAdi: String,
    @SerializedName("IlceAdiEn") val ilceAdiEn: String
)

data class EzanVaktiTime(
    @SerializedName("Imsak") val imsak: String,
    @SerializedName("Gunes") val gunes: String,
    @SerializedName("Ogle") val ogle: String,
    @SerializedName("Ikindi") val ikindi: String,
    @SerializedName("Aksam") val aksam: String,
    @SerializedName("Yatsi") val yatsi: String,
    @SerializedName("MiladiTarihKisa") val miladiTarihKisa: String,
    @SerializedName("MiladiTarihUzunIso8601") val miladiTarihUzunIso8601: String,
    @SerializedName("HicriTarihKisa") val hicriTarihKisa: String?,
    @SerializedName("HicriTarihUzun") val hicriTarihUzun: String?
)



/* ============================================
   REPOSITORY
   ============================================ */

object PrayerApi {

    // ============================================================
    // GÜNLÜK: KOORDİNAT (Şehir ismine çevirip çeker)
    // ============================================================
    suspend fun getPrayerTimesByCoords(
        latitude: Double,
        longitude: Double
    ): PrayerResponse {
        // Koordinattan şehir bulmaya çalış (sabit liste veya logic)
        val (cCity, cCountry) = detectCityAndCountryFromCoords(latitude, longitude)
        return getPrayerTimesByCity(cCity, cCountry)
    }

    // ============================================================
    // GÜNLÜK: ID (Hızlı)
    // ============================================================
    suspend fun getPrayerTimesById(locationId: String): PrayerResponse {
        val api = EzanVaktiApi.instance
        val times = api.getTimes(locationId)
        
        val today = SimpleDateFormat("dd.MM.yyyy", Locale.getDefault()).format(Date())
        val todayTime = times.find { it.miladiTarihKisa == today } ?: times.first()

        return PrayerResponse(
            code = 200,
            status = "OK",
            data = mapToPrayerData(todayTime, locationId)
        )
    }

    // ============================================================
    // GÜNLÜK: ŞEHİR
    // ============================================================
    suspend fun getPrayerTimesByCity(
        city: String,
        country: String
    ): PrayerResponse {
        // 1. ID'yi bul
        val locationId = findLocationId(city, country)
        
        // 2. Vakitleri çek
        val api = EzanVaktiApi.instance
        val times = api.getTimes(locationId)
        
        // Bugünün tarihini bul
        val today = SimpleDateFormat("dd.MM.yyyy", Locale.getDefault()).format(Date())
        val todayTime = times.find { it.miladiTarihKisa == today } ?: times.first()

        return PrayerResponse(
            code = 200,
            status = "OK",
            data = mapToPrayerData(todayTime, locationId)
        )
    }

    // ============================================================
    // AYLIK: KOORDİNAT
    // ============================================================
    suspend fun getMonthlyByCoords(
        year: Int,
        month: Int,
        latitude: Double,
        longitude: Double
    ): MonthlyResponse {
        val (cCity, cCountry) = detectCityAndCountryFromCoords(latitude, longitude)
        return getMonthlyByCity(year, month, cCity, cCountry)
    }

    // ============================================================
    // AYLIK: ŞEHİR
    // ============================================================
    suspend fun getMonthlyByCity(
        year: Int,
        month: Int,
        city: String,
        country: String
    ): MonthlyResponse {
        val locationId = findLocationId(city, country)
        val api = EzanVaktiApi.instance
        val times = api.getTimes(locationId)

        // Filtreleme YAPMIYORUZ. API zaten 30 günlük veri dönüyor.
        // Kullanıcı "1 aylık" veri görmek istiyor, ay ayrımı olmadan hepsini gösterelim.
        val dataList = times.map { t ->
            DailyPrayerTimes(
                timings = mapToPrayerTimes(t),
                date = createDateInfo(t)
            )
        }

        return MonthlyResponse(
            code = 200,
            status = "OK",
            data = dataList
        )
    }

    /* ============================================
       CORE LOGIC: Country -> City -> District
       ============================================ */

    private val COUNTRY_MAPPINGS = mapOf(
        "BE" to "BELCIKA",
        "BELGIUM" to "BELCIKA",
        "DE" to "ALMANYA",
        "GERMANY" to "ALMANYA",
        "DEUTSCHLAND" to "ALMANYA",
        "NL" to "HOLLANDA",
        "NETHERLANDS" to "HOLLANDA",
        "FR" to "FRANSA",
        "FRANCE" to "FRANSA",
        "UK" to "INGILTERE",
        "UNITED KINGDOM" to "INGILTERE",
        "ENGLAND" to "INGILTERE",
        "US" to "ABD",
        "USA" to "ABD",
        "UNITED STATES" to "ABD",
        "TR" to "TURKIYE",
        "TURKEY" to "TURKIYE",
        "AT" to "AVUSTURYA",
        "AUSTRIA" to "AVUSTURYA"
    )

    private suspend fun findLocationId(city: String, country: String): String {
        val api = EzanVaktiApi.instance

        // 1. Ülke ismini normalize et ve map'ten kontrol et
        var normalizedCountry = normalizeName(country)
        // Eğer mapping'de varsa onu kullan (örn "BE" -> "BELCIKA")
        COUNTRY_MAPPINGS[normalizedCountry]?.let { normalizedCountry = it }

        // Eğer şehir isminde ülke kodu varsa (örn "ZELE BE"), ayıkla
        var searchCity = city
        // Virgül veya boşluk ile ayrılmış olabilir
        val parts = city.split(Regex("[,\\s]+"))
        if (parts.size > 1) {
            val potentialCode = normalizeName(parts.last())
            if (COUNTRY_MAPPINGS.containsKey(potentialCode)) {
                normalizedCountry = COUNTRY_MAPPINGS[potentialCode]!!
                searchCity = parts.dropLast(1).joinToString(" ")
            }
        }
        
        val normalizedCity = normalizeName(searchCity)

        // 2. Ülke ID bul
        val countries = api.getCountries()
        val countryObj = countries.find { 
            normalizeName(it.ulkeAdi) == normalizedCountry || 
            normalizeName(it.ulkeAdiEn) == normalizedCountry 
        } ?: countries.find { it.ulkeAdi == "TURKIYE" }!! 

        // 3. Şehirleri çek
        val cities = api.getCities(countryObj.ulkeId)

        // 4. Şehir eşleşmesi ara
        var selectedId = ""
        
        // Önce doğrudan şehir listesinde ara
        val cityObj = cities.find { 
            normalizeName(it.sehirAdi) == normalizedCity || 
            normalizeName(it.sehirAdiEn) == normalizedCity 
        }

        if (cityObj != null) {
            val districts = try { api.getDistricts(cityObj.sehirId) } catch (e: Exception) { emptyList() }
            if (districts.isNotEmpty()) {
                val distObj = districts.find { 
                    normalizeName(it.ilceAdi) == normalizedCity || 
                    normalizeName(it.ilceAdiEn) == normalizedCity 
                }
                
                if (distObj != null) {
                    selectedId = distObj.ilceId
                } else {
                    val merkez = districts.find { normalizeName(it.ilceAdi) == "MERKEZ" }
                    if (merkez != null) {
                        selectedId = merkez.ilceId
                    } else {
                        if (normalizeName(cityObj.sehirAdi) == normalizeName(countryObj.ulkeAdi)) {
                            selectedId = districts.first().ilceId
                        } else {
                            selectedId = cityObj.sehirId
                        }
                    }
                }
            } else {
                selectedId = cityObj.sehirId
            }
        } else {
            // Şehir listesinde bulamadık. Belki bir ilçedir?
            // Strateji: Eğer ülke Türkiye değilse veya şehir sayısı azsa (<30), hepsini tara.
            if (cities.size < 30) {
                for (c in cities) {
                    val districts = try { api.getDistricts(c.sehirId) } catch (e: Exception) { emptyList() }
                    val distObj = districts.find { 
                        normalizeName(it.ilceAdi) == normalizedCity || 
                        normalizeName(it.ilceAdiEn) == normalizedCity 
                    }
                    if (distObj != null) {
                        selectedId = distObj.ilceId
                        break
                    }
                }
            }
        }

        if (selectedId.isEmpty()) {
            throw Exception("Lokasyon bulunamadı: $searchCity, $normalizedCountry")
        }

        return selectedId
    }

    /* ============================================
       MAPPERS & HELPERS
       ============================================ */

    private fun mapToPrayerData(t: EzanVaktiTime, locationId: String? = null): PrayerData {
        return PrayerData(
            timings = mapToPrayerTimes(t),
            date = createDateInfo(t),
            locationId = locationId
        )
    }

    private fun mapToPrayerTimes(t: EzanVaktiTime): PrayerTimes {
        return PrayerTimes(
            Fajr = t.imsak,
            Sunrise = t.gunes,
            Dhuhr = t.ogle,
            Asr = t.ikindi,
            Maghrib = t.aksam,
            Isha = t.yatsi
        )
    }

    private fun createDateInfo(t: EzanVaktiTime): DateInfo {
        // MiladiTarihKisa: "18.11.2025"
        val parts = t.miladiTarihKisa.split(".")
        val day = parts.getOrNull(0) ?: "01"
        val month = parts.getOrNull(1)?.toIntOrNull() ?: 1
        val year = parts.getOrNull(2) ?: "2025"

        // HicriTarihKisa: "27.5.1447" (Example)
        val hParts = t.hicriTarihKisa?.split(".")
        val hDay = hParts?.getOrNull(0) ?: ""
        val hMonth = hParts?.getOrNull(1)?.toIntOrNull() ?: 0
        val hYear = hParts?.getOrNull(2) ?: ""

        return DateInfo(
            readable = "$day ${getMonthName(month)} $year",
            gregorian = GregorianDate(
                date = "$year-$month-$day",
                day = day,
                month = MonthInfo(month, getMonthName(month)),
                year = year
            ),
            hijri = HijriDate(
                date = t.hicriTarihKisa ?: "",
                day = hDay,
                month = MonthInfo(hMonth, getHijriMonthName(hMonth)),
                year = hYear
            )
        )
    }

    private fun getHijriMonthName(month: Int): String {
        return when (month) {
            1 -> "Muharram"; 2 -> "Safar"; 3 -> "Rabi' al-awwal"; 4 -> "Rabi' al-thani"
            5 -> "Jumada al-awwal"; 6 -> "Jumada al-thani"; 7 -> "Rajab"; 8 -> "Sha'ban"
            9 -> "Ramadan"; 10 -> "Shawwal"; 11 -> "Dhu al-Qi'dah"; 12 -> "Dhu al-Hijjah"
            else -> ""
        }
    }

    private fun normalizeName(name: String): String {
        val normalized = name.trim().uppercase(Locale.US)
            .replace("İ", "I")
            .replace("Ğ", "G")
            .replace("Ü", "U")
            .replace("Ş", "S")
            .replace("Ö", "O")
            .replace("Ç", "C")
        
        return when (normalized) {
            "BRUSSELS" -> "BRUXELLES"
            "ANTWERP" -> "ANTWERPEN"
            "GHENT" -> "GENT"
            "COLOGNE" -> "KOLN"
            "MUNICH" -> "MUNIH"
            "VIENNA" -> "VIYANA"
            "ATHENS" -> "ATINA"
            "MECCA" -> "MEKKE"
            "MEDINA" -> "MEDINE"
            else -> normalized
        }
    }

    private fun getMonthName(month: Int): String {
        return when (month) {
            1 -> "January"; 2 -> "February"; 3 -> "March"; 4 -> "April"
            5 -> "May"; 6 -> "June"; 7 -> "July"; 8 -> "August"
            9 -> "September"; 10 -> "October"; 11 -> "November"; 12 -> "December"
            else -> "Unknown"
        }
    }

    private fun detectCityAndCountryFromCoords(latitude: Double, longitude: Double): Pair<String, String> {
        // Basit bir mapping (Geliştirilebilir)
        return when {
            latitude in 49.0..52.0 && longitude in 2.0..7.0 -> "ZELE" to "BELCIKA"
            latitude in 35.0..43.0 && longitude in 25.0..46.0 -> "ISTANBUL" to "TURKIYE"
            else -> "ISTANBUL" to "TURKIYE"
        }
    }
}

/* ============================================
   APP DATA MODELS (UI Compatible)
   ============================================ */

data class PrayerResponse(
    val code: Int,
    val status: String,
    val data: PrayerData
)

data class PrayerData(
    val timings: PrayerTimes,
    val date: DateInfo,
    val locationId: String? = null
)

data class PrayerTimes(
    val Fajr: String,
    val Sunrise: String?,
    val Dhuhr: String,
    val Asr: String,
    val Maghrib: String,
    val Isha: String
)

data class DateInfo(
    val readable: String,
    val gregorian: GregorianDate,
    val hijri: HijriDate
)

data class GregorianDate(
    val date: String,
    val day: String,
    val month: MonthInfo,
    val year: String
)

data class HijriDate(
    val date: String,
    val day: String,
    val month: MonthInfo,
    val year: String
)

data class MonthInfo(
    val number: Int,
    val en: String
)

data class MonthlyResponse(
    val code: Int,
    val status: String,
    val data: List<DailyPrayerTimes>
)

data class DailyPrayerTimes(
    val timings: PrayerTimes,
    val date: DateInfo
)
