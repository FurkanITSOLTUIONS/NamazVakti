package com.furkan.prayerapp.ui.screens

import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.location.Geocoder
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringArrayResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.viewmodel.compose.viewModel
import com.furkan.prayerapp.R
import com.furkan.prayerapp.data.DailyPrayerTimes
import com.furkan.prayerapp.data.LocationPrefs
import com.furkan.prayerapp.data.PrayerData
import com.furkan.prayerapp.data.SettingsPrefs
import com.furkan.prayerapp.notifications.PrayerAlarmScheduler
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PrayerTimesScreen(vm: PrayerTimesViewModel = viewModel()) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    // ViewModel state
    val times by vm.prayerTimes.collectAsState()
    val monthly by vm.monthly.collectAsState()
    val isLoading by vm.loading.collectAsState()
    val error by vm.error.collectAsState()
    val nextPrayer by vm.nextPrayer.collectAsState()
    val countdown by vm.countdown.collectAsState()

    // UI state
    var showMonthlyView by remember { mutableStateOf(false) }
    var showIslamicCalendar by remember { mutableStateOf(false) }
    var showLocationDialog by remember { mutableStateOf(false) }
    var useGps by remember { mutableStateOf<Boolean?>(null) }
    var city by remember { mutableStateOf("") }
    var country by remember { mutableStateOf("TR") }
    var locationId by remember { mutableStateOf<String?>(null) }
    var locationTitle by remember { mutableStateOf("") }

    var displayYear by remember { mutableIntStateOf(Calendar.getInstance().get(Calendar.YEAR)) }
    var displayMonth by remember { mutableIntStateOf(Calendar.getInstance().get(Calendar.MONTH) + 1) } // 1..12

    var currentTime by remember { mutableStateOf("") }
    var currentDate by remember { mutableStateOf("") }
    var islamicDate by remember { mutableStateOf("") }

    // Duplicated fetchleri önlemek için request key ve son kaynak
    var lastRequestKey by remember { mutableStateOf<String?>(null) }
    var lastCity by remember { mutableStateOf<String?>(null) }
    var lastCountry by remember { mutableStateOf<String?>(null) }
    var lastLat by remember { mutableStateOf<Double?>(null) }
    var lastLon by remember { mutableStateOf<Double?>(null) }

    // Saat ve tarihler (islami tarih dahil)
    LaunchedEffect(Unit) {
        while (true) {
            currentTime = SimpleDateFormat("HH:mm:ss", Locale.getDefault()).format(Date())
            currentDate = SimpleDateFormat("dd MMMM yyyy, EEEE", Locale.getDefault()).format(Date())
            islamicDate = getIslamicDate()
            delay(1000)
        }
    }

    // Kayıtlı konum modu
    LaunchedEffect(Unit) {
        val lp = LocationPrefs.read(context)
        useGps = lp.useGps
        city = lp.city ?: ""
        country = lp.country ?: "TR"
        locationId = lp.locationId
    }

    // Konum izin launcher
    val locationPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { grantedMap ->
        val granted = grantedMap.values.all { it }
        scope.launch {
            if (granted) {
                fetchByGpsPreferCity(
                    context = context,
                    displayYear = displayYear,
                    displayMonth = displayMonth,
                    vm = vm,
                    setLocationTitle = { locationTitle = it },
                    setLastCityCountry = { c, co -> lastCity = c; lastCountry = co },
                    setLastLatLon = { la, lo -> lastLat = la; lastLon = lo },
                    setLastRequestKey = { lastRequestKey = it }
                )
            } else {
                // İzin yoksa şehir moduna düş
                val c = city.ifBlank { "Istanbul" }
                val co = country.ifBlank { "Turkey" }
                val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
                if (lastRequestKey != key) {
                    vm.fetchPrayerTimesSmart(c, co, locationId)
                    vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
                    locationTitle = "$c, ${co.uppercase()}"
                    lastCity = c
                    lastCountry = co
                    lastLat = null
                    lastLon = null
                    lastRequestKey = key
                }
            }
        }
    }

    // İlk veri yükleme ve mod değişimi
    LaunchedEffect(useGps, city, country) {
        if (useGps == null) return@LaunchedEffect
        if (useGps == true) {
            val fine = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION)
            val coarse = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION)
            if (fine == PackageManager.PERMISSION_GRANTED && coarse == PackageManager.PERMISSION_GRANTED) {
                fetchByGpsPreferCity(
                    context = context,
                    displayYear = displayYear,
                    displayMonth = displayMonth,
                    vm = vm,
                    setLocationTitle = { locationTitle = it },
                    setLastCityCountry = { c, co -> lastCity = c; lastCountry = co },
                    setLastLatLon = { la, lo -> lastLat = la; lastLon = lo },
                    setLastRequestKey = { lastRequestKey = it }
                )
            } else {
                locationPermissionLauncher.launch(
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    )
                )
            }
        } else {
            val c = city.ifBlank { "Istanbul" }
            val co = country.ifBlank { "Turkey" }
            val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
            if (lastRequestKey != key) {
                vm.fetchPrayerTimesSmart(c, co, locationId)
                vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
                locationTitle = "$c, ${co.uppercase()}"
                lastCity = c
                lastCountry = co
                lastLat = null
                lastLon = null
                lastRequestKey = key
            }
        }
    }

    // Ay değişince aylık veriyi tazele (aynı kaynaktan)
    LaunchedEffect(displayYear, displayMonth) {
        val c = lastCity
        val co = lastCountry
        val la = lastLat
        val lo = lastLon
        if (c != null && co != null) {
            val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
            if (lastRequestKey != key) {
                vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
                lastRequestKey = key
            }
        } else if (la != null && lo != null) {
            val key = "gps:$la,$lo:ym:${displayYear}-${displayMonth}"
            if (lastRequestKey != key) {
                vm.fetchMonthlyByCoords(displayYear, displayMonth, la, lo)
                lastRequestKey = key
            }
        } else {
            if (useGps == true) {
                val fine = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION)
                val coarse = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION)
                if (fine == PackageManager.PERMISSION_GRANTED && coarse == PackageManager.PERMISSION_GRANTED) {
                    fetchByGpsPreferCity(
                        context = context,
                        displayYear = displayYear,
                        displayMonth = displayMonth,
                        vm = vm,
                        setLocationTitle = { locationTitle = it },
                        setLastCityCountry = { c2, co2 -> lastCity = c2; lastCountry = co2 },
                        setLastLatLon = { la2, lo2 -> lastLat = la2; lastLon = lo2 },
                        setLastRequestKey = { lastRequestKey = it }
                    )
                }
            } else {
                val cc = city.ifBlank { "Istanbul" }
                val co2 = country.ifBlank { "Turkey" }
                val key = "city:$cc,$co2:ym:${displayYear}-${displayMonth}"
                if (lastRequestKey != key) {
                    vm.fetchMonthlyByCity(displayYear, displayMonth, cc, co2)
                    locationTitle = "$cc, ${co2.uppercase()}"
                    lastCity = cc
                    lastCountry = co2
                    lastLat = null
                    lastLon = null
                    lastRequestKey = key
                }
            }
        }
    }

    // Alarmlar (sadece 5 vakit) ve Location ID Cache
    LaunchedEffect(times) {
        // Cache Location ID if new
        if (times?.locationId != null && times?.locationId != locationId) {
             locationId = times!!.locationId
             LocationPrefs.saveModeAndCity(context, useGps ?: true, city, country, locationId)
        }

        val s = SettingsPrefs.observe(context).first()
        if (s.notificationsEnabled && times != null) {
            PrayerAlarmScheduler.scheduleAll(context, times!!.timings)
        }
    }

    // UI
    if (showIslamicCalendar) {
        IslamicCalendarScreen(
            currentHijriDate = times?.date?.hijri,
            onBackClick = { showIslamicCalendar = false }
        )
        return
    }

    Scaffold(
        topBar = {
            CenterAlignedTopAppBar(
                scrollBehavior = TopAppBarDefaults.pinnedScrollBehavior(rememberTopAppBarState()),
                navigationIcon = {
                    Icon(
                        imageVector = Icons.Default.AccessTime,
                        contentDescription = "Time",
                        tint = Color(0xFF4CAF50)
                    )
                },
                title = {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            text = stringResource(R.string.prayer_times),
                            color = Color.White,
                            fontSize = 20.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                        if (locationTitle.isNotBlank()) {
                            Text(
                                text = locationTitle,
                                color = Color.White.copy(alpha = 0.85f),
                                fontSize = 12.sp
                            )
                        }
                    }
                },
                actions = {
                    IconButton(onClick = { showMonthlyView = !showMonthlyView }) {
                        Icon(
                            imageVector = if (showMonthlyView) Icons.Default.CalendarViewDay else Icons.Default.CalendarMonth,
                            contentDescription = "Monthly",
                            tint = Color.White
                        )
                    }
                    IconButton(onClick = { showLocationDialog = true }) {
                        Icon(
                            imageVector = Icons.Default.LocationOn,
                            contentDescription = "Location",
                            tint = Color.White
                        )
                    }
                },
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = Color.Transparent,
                    titleContentColor = Color.White,
                    navigationIconContentColor = Color.White,
                    actionIconContentColor = Color.White
                )
            )
        },
        containerColor = Color.Transparent
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        listOf(
                            Color(0xFF009688), // Turquoise Primary
                            Color(0xFF004D40)  // Deep Teal
                        )
                    )
                )
        ) {
            // Geometric Pattern Overlay
            Canvas(modifier = Modifier.fillMaxSize().alpha(0.05f)) {
                val patternSize = 60.dp.toPx()
                val cols = (size.width / patternSize).toInt() + 1
                val rows = (size.height / patternSize).toInt() + 1

                for (i in 0..cols) {
                    for (j in 0..rows) {
                        val x = i * patternSize
                        val y = j * patternSize
                        
                        // Draw simple Islamic star/geometric shape
                        val path = Path().apply {
                            moveTo(x + patternSize/2, y)
                            lineTo(x + patternSize, y + patternSize/2)
                            lineTo(x + patternSize/2, y + patternSize)
                            lineTo(x, y + patternSize/2)
                            close()
                        }
                        drawPath(path, Color.White, style = Stroke(width = 1.dp.toPx()))
                        
                        drawCircle(
                            color = Color.White,
                            radius = 2.dp.toPx(),
                            center = Offset(x + patternSize/2, y + patternSize/2)
                        )
                    }
                }
            }

            Box(modifier = Modifier.padding(innerPadding)) {
                Crossfade(targetState = showMonthlyView, label = "view_transition") { isMonthly ->
                    if (!isMonthly) {
                        DailyContent(
                            currentTime = currentTime,
                            currentDate = currentDate,
                            islamicDate = islamicDate,
                            isLoading = isLoading,
                            error = error,
                            times = times,
                            nextPrayer = nextPrayer,
                            countdown = countdown,
                            onIslamicDateClick = { showIslamicCalendar = true }
                        )
                    } else {
                        MonthlyContent(
                            days = monthly,
                            displayYear = displayYear,
                            displayMonth = displayMonth
                        )
                    }
                }
            }
        }
    }

    if (showLocationDialog) {
        LocationDialog(
            initialUseGps = useGps ?: true,
            initialCity = city,
            initialCountry = country,
            onDismiss = { showLocationDialog = false },
            onSave = { newUseGps, newCity, newCountry ->
                useGps = newUseGps
                city = newCity
                country = newCountry
                locationId = null // Reset ID on manual change
                scope.launch {
                    LocationPrefs.saveModeAndCity(context, newUseGps, newCity, newCountry, null)
                }
                showLocationDialog = false
            },
            requestLocationPermission = {
                locationPermissionLauncher.launch(
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    )
                )
            }
        )
    }
}

/* ---------------------------
   Günlük içerik
   --------------------------- */
@Composable
private fun DailyContent(
    currentTime: String,
    currentDate: String,
    islamicDate: String,
    isLoading: Boolean,
    error: String?,
    times: PrayerData?,
    nextPrayer: Pair<String, String>?,
    countdown: String,
    onIslamicDateClick: () -> Unit
) {
    val scroll = rememberScrollState()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp)
            .padding(top = 8.dp)
            .verticalScroll(scroll),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // Ramadan Banner
        if (times?.date?.hijri?.month?.number == 9) {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 12.dp),
                colors = CardDefaults.cardColors(containerColor = Color(0xFF009688).copy(alpha = 0.9f)),
                shape = RoundedCornerShape(12.dp)
            ) {
                Row(
                    modifier = Modifier
                        .padding(12.dp)
                        .fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.Default.Star, contentDescription = null, tint = Color(0xFFFFD700))
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = stringResource(R.string.ramadan_kareem),
                        color = Color.White,
                        fontWeight = FontWeight.Bold,
                        fontSize = 18.sp
                    )
                    Spacer(Modifier.width(8.dp))
                    Icon(Icons.Default.Star, contentDescription = null, tint = Color(0xFFFFD700))
                }
            }
        }

        // Saat & tarihler
        SoftCard {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = currentTime,
                    fontSize = 40.sp,
                    fontWeight = FontWeight.Bold,
                    color = Color.White,
                    letterSpacing = 1.5.sp,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    text = currentDate,
                    fontSize = 14.sp,
                    color = Color.White.copy(alpha = 0.85f),
                    textAlign = TextAlign.Center
                )
                if (islamicDate.isNotBlank()) {
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = islamicDate,
                        fontSize = 13.sp,
                        color = Color(0xFFFFD700).copy(alpha = 0.9f), // Gold
                        textAlign = TextAlign.Center,
                        fontWeight = FontWeight.Medium,
                        modifier = Modifier.clickable { onIslamicDateClick() }
                    )
                }
            }
        }

        Spacer(Modifier.height(14.dp))

        // Günün sözü
        SoftCard {
            val poems = stringArrayResource(id = R.array.poems_daily)
            val day = Calendar.getInstance().get(Calendar.DAY_OF_MONTH)
            val index = (day - 1).coerceIn(0, poems.size - 1)
            val verse = poems[index]

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(Icons.Default.Book, contentDescription = null, tint = Color(0xFFFFD700)) // Gold
                Spacer(Modifier.width(10.dp))
                Text(
                    text = verse,
                    fontSize = 14.sp,
                    color = Color.White.copy(alpha = 0.95f),
                    textAlign = TextAlign.Start
                )
            }
        }

        Spacer(Modifier.height(14.dp))

        when {
            isLoading -> {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(180.dp),
                    contentAlignment = Alignment.Center
                ) { CircularProgressIndicator(color = Color.White) }
            }

            error != null -> ErrorCard(message = error)

            times != null -> {
                // Sıradaki namaz kartı
                nextPrayer?.let { (name, time) ->
                    NextPrayerCard(
                        prayerName = localizePrayerName(name),
                        prayerTime = time,
                        countdown = countdown,
                        progress = computeNextPrayerProgressNoTZ(times.timings, name)
                    )
                    Spacer(Modifier.height(12.dp))
                }

                // 5 vakit + Güneş (bilgi) - Staggered Animation
                val prayers = listOfNotNull(
                    Triple(Icons.Default.WbTwilight, Color(0xFF80CBC4), stringResource(R.string.fajr) to times.timings.Fajr), // Soft Teal
                    times.timings.Sunrise?.let { if (it.isNotBlank()) Triple(Icons.Default.WbSunny, Color(0xFFFFE082), stringResource(R.string.sunrise) to it) else null }, // Soft Gold
                    Triple(Icons.Default.Brightness5, Color(0xFFFFF176), stringResource(R.string.dhuhr) to times.timings.Dhuhr), // Yellow
                    Triple(Icons.Default.Brightness6, Color(0xFFFFD54F), stringResource(R.string.asr) to times.timings.Asr), // Amber
                    Triple(Icons.Default.Brightness7, Color(0xFFFFB74D), stringResource(R.string.maghrib) to times.timings.Maghrib), // Orange
                    Triple(Icons.Default.NightsStay, Color(0xFF9FA8DA), stringResource(R.string.isha) to times.timings.Isha) // Indigo
                )

                prayers.forEachIndexed { index, item ->
                    AnimatedPrayerRow(
                        index = index,
                        icon = item.first,
                        iconColor = item.second,
                        name = item.third.first,
                        time = item.third.second,
                        isInfo = item.first == Icons.Default.WbSunny
                    )
                }
            }

            else -> {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(160.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = stringResource(R.string.loading),
                        color = Color.White,
                        fontSize = 16.sp,
                        textAlign = TextAlign.Center
                    )
                }
            }
        }

        Spacer(Modifier.height(28.dp))
    }
}

@Composable
private fun NextPrayerCard(
    prayerName: String,
    prayerTime: String,
    countdown: String,
    progress: Float
) {
    val infiniteTransition = rememberInfiniteTransition(label = "pulse")
    val alpha by infiniteTransition.animateFloat(
        initialValue = 0.7f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(1000, easing = LinearEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "alpha"
    )

    val animatedProgress by animateFloatAsState(
        targetValue = progress.coerceIn(0f, 1f),
        animationSpec = tween(1000),
        label = "progress"
    )

    SoftCard {
        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
            Text(
                text = stringResource(R.string.next_prayer),
                fontSize = 13.sp,
                color = Color.White.copy(alpha = 0.8f)
            )
            Spacer(Modifier.height(6.dp))
            Text(prayerName, color = Color(0xFFFFD700), fontSize = 22.sp, fontWeight = FontWeight.Bold) // Gold
            Text(prayerTime, color = Color.White, fontSize = 16.sp)
            Spacer(Modifier.height(12.dp))
            LinearProgressIndicator(
                progress = { animatedProgress },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(8.dp)
                    .clip(RoundedCornerShape(4.dp)),
                color = Color(0xFFFFD700), // Gold
                trackColor = Color.White.copy(alpha = 0.15f),
            )
            Spacer(Modifier.height(10.dp))
            Text(
                text = countdown,
                color = Color.White.copy(alpha = alpha),
                fontSize = 24.sp,
                fontWeight = FontWeight.Bold
            )
        }
    }
}

@Composable
private fun AnimatedPrayerRow(
    index: Int,
    icon: ImageVector,
    iconColor: Color,
    name: String,
    time: String,
    isInfo: Boolean
) {
    var visible by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        delay(index * 50L)
        visible = true
    }

    AnimatedVisibility(
        visible = visible,
        enter = slideInVertically(
            initialOffsetY = { 50 },
            animationSpec = tween(300, easing = FastOutSlowInEasing)
        ) + fadeIn(animationSpec = tween(300))
    ) {
        PrayerRowWithIcon(icon, iconColor, name, time, isInfo)
    }
}
@Composable
private fun PrayerRowWithIcon(
    icon: ImageVector,
    iconColor: Color,
    name: String,
    time: String,
    isInfo: Boolean = false
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 5.dp),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(
            containerColor = if (isInfo) Color.White.copy(alpha = 0.05f) else Color.White.copy(alpha = 0.10f)
        ),
        elevation = CardDefaults.cardElevation(0.dp),
        border = BorderStroke(1.dp, Color.White.copy(alpha = if (isInfo) 0.08f else 0.12f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .background(iconColor.copy(alpha = 0.2f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = iconColor,
                    modifier = Modifier.size(24.dp)
                )
            }
            Spacer(Modifier.width(12.dp))
            Text(
                text = name,
                fontSize = 16.sp,
                fontWeight = FontWeight.Medium,
                color = Color.White.copy(alpha = if (isInfo) 0.7f else 1f),
                modifier = Modifier.weight(1f)
            )
            Text(
                text = time,
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                color = Color.White.copy(alpha = if (isInfo) 0.7f else 1f)
            )
        }
    }
}

@Composable
private fun ErrorCard(message: String) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xFFEF5350).copy(alpha = 0.20f))
    ) {
        Row(modifier = Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Default.ErrorOutline, contentDescription = null, tint = Color(0xFFEF9A9A))
            Spacer(Modifier.width(12.dp))
            Text(message, color = Color.White, fontSize = 14.sp)
        }
    }
}

/* ---------------------------
   Aylık içerik
   --------------------------- */
@Composable
private fun MonthlyContent(
    days: List<DailyPrayerTimes>,
    displayYear: Int,
    displayMonth: Int
) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 80.dp)
    ) {
        // Group by Month/Year to show headers if data spans multiple months
        val grouped = days.groupBy { 
            val m = runCatching { it.date.gregorian.month.number }.getOrNull() ?: displayMonth
            val y = runCatching { it.date.gregorian.year.toInt() }.getOrNull() ?: displayYear
            y to m
        }

        grouped.forEach { (key, monthDays) ->
            val (year, month) = key
            
            item {
                Text(
                    text = "${monthNameRes(month)} $year",
                    color = Color(0xFFFFD700),
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 12.dp, horizontal = 4.dp),
                    textAlign = TextAlign.Center
                )
            }

            // Header Row
            item {
                SoftCard {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        TableCell(stringResource(R.string.date))
                        TableCell(stringResource(R.string.fajr))
                        TableCell(stringResource(R.string.sunrise))
                        TableCell(stringResource(R.string.dhuhr))
                        TableCell(stringResource(R.string.asr))
                        TableCell(stringResource(R.string.maghrib))
                        TableCell(stringResource(R.string.isha))
                    }
                }
                Spacer(Modifier.height(8.dp))
            }

            itemsIndexed(monthDays) { _, item ->
                val dayNum = runCatching { item.date.gregorian.day.toInt() }.getOrNull() ?: 0
                val monthNum = runCatching { item.date.gregorian.month.number }.getOrNull() ?: month
                
                val dispDate = "$dayNum ${monthNameRes(monthNum, short = true)}"
                
                // Highlight today
                val today = Calendar.getInstance()
                val isToday = dayNum == today.get(Calendar.DAY_OF_MONTH) && 
                              monthNum == (today.get(Calendar.MONTH) + 1) && 
                              year == today.get(Calendar.YEAR)
                              
                val bg = if (isToday) Color(0xFFFFD54F).copy(alpha = 0.18f) else Color.White.copy(alpha = 0.06f)

                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 4.dp),
                    shape = RoundedCornerShape(12.dp),
                    colors = CardDefaults.cardColors(containerColor = bg),
                    border = if (isToday) BorderStroke(1.dp, Color(0xFFFFD54F).copy(alpha = 0.45f)) else null
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 8.dp, horizontal = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        TableCell(dispDate)
                        TableCell(item.timings.Fajr)
                        TableCell(item.timings.Sunrise ?: "--:--")
                        TableCell(item.timings.Dhuhr)
                        TableCell(item.timings.Asr)
                        TableCell(item.timings.Maghrib)
                        TableCell(item.timings.Isha)
                    }
                }
            }
            
            item { Spacer(Modifier.height(24.dp)) }
        }
        
        if (days.isEmpty()) {
             item {
                Text(
                    text = stringResource(R.string.loading),
                    color = Color.White,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp),
                    textAlign = TextAlign.Center
                )
            }
        }
    }
}

@Composable
private fun RowScope.TableCell(text: String) {
    Text(
        text = text,
        color = Color.White,
        fontSize = 10.sp,
        modifier = Modifier.weight(1f),
        textAlign = TextAlign.Center
    )
}

/* ---------------------------
   Ortak UI helper
   --------------------------- */
@Composable
private fun SoftCard(content: @Composable () -> Unit) {
    Card(
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.15f)), // Lighter glass
        elevation = CardDefaults.cardElevation(0.dp),
        border = BorderStroke(1.dp, Color.White.copy(alpha = 0.2f))
    ) {
        Box(Modifier.padding(16.dp)) { content() }
    }
}

/* ---------------------------
   Konum Dialog
   --------------------------- */
@Composable
private fun LocationDialog(
    initialUseGps: Boolean,
    initialCity: String,
    initialCountry: String,
    onDismiss: () -> Unit,
    onSave: (Boolean, String, String) -> Unit,
    requestLocationPermission: () -> Unit
) {
    var useGps by remember { mutableStateOf(initialUseGps) }
    var city by remember { mutableStateOf(initialCity) }
    var country by remember { mutableStateOf(initialCountry.ifBlank { "TR" }) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.change_location_title)) },
        text = {
            Column {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Checkbox(checked = useGps, onCheckedChange = { useGps = it })
                    Spacer(Modifier.width(8.dp))
                    Text(stringResource(R.string.use_gps))
                    Spacer(Modifier.weight(1f))
                    if (useGps) {
                        TextButton(onClick = requestLocationPermission) {
                            Text(text = stringResource(R.string.ask_permission))
                        }
                    }
                }

                if (!useGps) {
                    OutlinedTextField(
                        value = city,
                        onValueChange = { city = it },
                        label = { Text(stringResource(R.string.city_name)) },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 8.dp)
                    )
                    OutlinedTextField(
                        value = country,
                        onValueChange = { country = it },
                        label = { Text(stringResource(R.string.country_name)) },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 8.dp)
                    )
                }
            }
        },
        confirmButton = {
            TextButton(onClick = {
                if (!useGps && city.isBlank()) return@TextButton
                onSave(useGps, city.trim(), country.trim())
            }) { Text(stringResource(R.string.save)) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(stringResource(R.string.cancel)) }
        }
    )
}

/* ---------------------------
   Yardımcılar
   --------------------------- */

// Ay adları — kaynaklardan (values/values-tr/values-nl) okunur
@Composable
private fun monthNameRes(month: Int, short: Boolean = false): String {
    val names = stringArrayResource(id = if (short) R.array.month_names_short else R.array.month_names)
    val idx = (month - 1).coerceIn(0, names.size - 1)
    return names[idx]
}

// Hicrî tarih (Kuwaiti algoritması)
private fun getIslamicDate(): String {
    val cal = Calendar.getInstance()
    val Y = cal.get(Calendar.YEAR)
    val M = cal.get(Calendar.MONTH) + 1
    val D = cal.get(Calendar.DAY_OF_MONTH)

    val a = (14 - M) / 12
    val y = Y + 4800 - a
    val m = M + 12 * a - 3
    val jdn = D + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045

    val l = jdn - 1948440 + 10632
    val n = (l - 1) / 10631
    val l2 = l - 10631 * n + 354
    val j = ((10985 - l2) / 5316) * ((50 * l2) / 17719) + (l2 / 5670) * ((43 * l2) / 15238)
    val l3 = l2 - ((30 - j) / 15) * ((17719 * j) / 50) - (j / 16) * ((15238 * j) / 43) + 29
    val islamicMonth = (24 * l3) / 709
    val islamicDay = l3 - (709 * islamicMonth) / 24
    val islamicYear = 30 * n + j - 30

    val monthNames = arrayOf(
        "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani",
        "Jumada al-Awwal", "Jumada al-Thani", "Rajab", "Sha'ban",
        "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"
    )
    val monthName = monthNames.getOrNull(islamicMonth - 1) ?: "?"

    return "$islamicDay $monthName $islamicYear"
}

/* -------- Saatle oynamayan hesaplamalar (parse HH:mm, TZ yok) -------- */
private fun timeToCalendar(time: String): Calendar {
    val parts = time.split(":")
    val hour = parts.getOrNull(0)?.toIntOrNull() ?: 0
    val minute = parts.getOrNull(1)?.toIntOrNull() ?: 0
    return Calendar.getInstance().apply {
        set(Calendar.HOUR_OF_DAY, hour)
        set(Calendar.MINUTE, minute)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }
}

// Sıradaki namaza ilerleme (Sunrise hariç 5 vakit)
private fun computeNextPrayerProgressNoTZ(
    times: com.furkan.prayerapp.data.PrayerTimes,
    nextName: String
): Float {
    val order = listOf(
        "Fajr" to times.Fajr,
        "Dhuhr" to times.Dhuhr,
        "Asr" to times.Asr,
        "Maghrib" to times.Maghrib,
        "Isha" to times.Isha
    )
    val now = Calendar.getInstance()

    val idx = order.indexOfFirst { it.first == nextName }
    if (idx < 0) return 0f
    val prevIdx = if (idx == 0) order.lastIndex else idx - 1

    val nextCal = timeToCalendar(order[idx].second)
    val prevCal = timeToCalendar(order[prevIdx].second)

    if (nextCal.timeInMillis <= now.timeInMillis) nextCal.add(Calendar.DAY_OF_YEAR, 1)
    if (prevCal.after(nextCal)) prevCal.add(Calendar.DAY_OF_YEAR, -1)

    val total = (nextCal.timeInMillis - prevCal.timeInMillis).coerceAtLeast(1L)
    val passed = (now.timeInMillis - prevCal.timeInMillis).coerceIn(0L, total)
    return passed.toFloat() / total.toFloat()
}

@Composable
private fun localizePrayerName(rawName: String): String {
    return when (rawName.trim().lowercase()) {
        "fajr", "sabah" -> stringResource(R.string.fajr)
        "sunrise", "gunes", "şuruq", "shuruq", "shurooq" -> stringResource(R.string.sunrise)
        "dhuhr", "zuhr", "ogle", "öğle" -> stringResource(R.string.dhuhr)
        "asr", "ikindi" -> stringResource(R.string.asr)
        "maghrib", "aksam", "akşam" -> stringResource(R.string.maghrib)
        "isha", "yatsi", "yatsı" -> stringResource(R.string.isha)
        else -> rawName
    }
}

/* ---------------------------
   GPS modunda şehir tercih eden yükleyici
   --------------------------- */
@SuppressLint("MissingPermission")
private suspend fun fetchByGpsPreferCity(
    context: android.content.Context,
    displayYear: Int,
    displayMonth: Int,
    vm: PrayerTimesViewModel,
    setLocationTitle: (String) -> Unit,
    setLastCityCountry: (String?, String?) -> Unit,
    setLastLatLon: (Double?, Double?) -> Unit,
    setLastRequestKey: (String?) -> Unit
) {
    // İzin kontrolü
    val fine = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION)
    val coarse = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION)
    if (fine != PackageManager.PERMISSION_GRANTED || coarse != PackageManager.PERMISSION_GRANTED) {
        val c = "Istanbul"
        val co = "Turkey"
        val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
        vm.fetchPrayerTimesByCity(c, co)
        vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
        setLocationTitle("$c, ${co.uppercase()}")
        setLastCityCountry(c, co)
        setLastLatLon(null, null)
        setLastRequestKey(key)
        return
    }

    try {
        val fused = com.google.android.gms.location.LocationServices.getFusedLocationProviderClient(context)
        val loc = fused.lastLocation.await()
        if (loc != null) {
            val la = loc.latitude
            val lo = loc.longitude

            // Önce şehir/ülke çöz (IO thread)
            val cc = withContext(Dispatchers.IO) {
                try {
                    val gcd = Geocoder(context, Locale.getDefault())
                    if (Build.VERSION.SDK_INT >= 33) {
                        // API 33+ Listener-based approach
                        var result: Pair<String, String>? = null
                        val latch = java.util.concurrent.CountDownLatch(1)
                        gcd.getFromLocation(la, lo, 1) { list ->
                             if (!list.isNullOrEmpty()) {
                                val c = list[0].locality ?: list[0].subAdminArea ?: list[0].adminArea
                                val countryCode = list[0].countryCode ?: ""
                                if (!c.isNullOrBlank() && countryCode.isNotBlank()) {
                                    result = c to countryCode
                                }
                            }
                            latch.countDown()
                        }
                        latch.await(2, java.util.concurrent.TimeUnit.SECONDS)
                        result
                    } else {
                        // Legacy synchronous approach
                        @Suppress("DEPRECATION")
                        val list = gcd.getFromLocation(la, lo, 1)
                        if (!list.isNullOrEmpty()) {
                            val c = list[0].locality ?: list[0].subAdminArea ?: list[0].adminArea
                            val countryCode = list[0].countryCode ?: ""
                            if (!c.isNullOrBlank() && countryCode.isNotBlank()) c to countryCode else null
                        } else null
                    }
                } catch (_: Exception) {
                    null
                }
            }

            if (cc != null) {
                val (c, co) = cc
                val key = "city:${c},${co}:ym:${displayYear}-${displayMonth}"
                vm.fetchPrayerTimesByCity(c, co)
                vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
                setLocationTitle("$c, ${co.uppercase()}")
                setLastCityCountry(c, co)
                setLastLatLon(null, null)
                setLastRequestKey(key)
            } else {
                val key = "gps:$la,$lo:ym:${displayYear}-${displayMonth}"
                vm.fetchPrayerTimes(la, lo)
                vm.fetchMonthlyByCoords(displayYear, displayMonth, la, lo)
                // reverse string (koordinat formatı fallback)
                setLocationTitle(String.format(Locale.getDefault(), "%.2f, %.2f", la, lo))
                setLastCityCountry(null, null)
                setLastLatLon(la, lo)
                setLastRequestKey(key)
            }
        } else {
            val c = "Istanbul"
            val co = "Turkey"
            val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
            vm.fetchPrayerTimesByCity(c, co)
            vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
            setLocationTitle("$c, ${co.uppercase()}")
            setLastCityCountry(c, co)
            setLastLatLon(null, null)
            setLastRequestKey(key)
        }
    } catch (_: SecurityException) {
        val c = "Istanbul"
        val co = "Turkey"
        val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
        vm.fetchPrayerTimesByCity(c, co)
        vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
        setLocationTitle("$c, ${co.uppercase()}")
        setLastCityCountry(c, co)
        setLastLatLon(null, null)
        setLastRequestKey(key)
    } catch (_: Exception) {
        val c = "Istanbul"
        val co = "Turkey"
        val key = "city:$c,$co:ym:${displayYear}-${displayMonth}"
        vm.fetchPrayerTimesByCity(c, co)
        vm.fetchMonthlyByCity(displayYear, displayMonth, c, co)
        setLocationTitle("$c, ${co.uppercase()}")
        setLastCityCountry(c, co)
        setLastLatLon(null, null)
        setLastRequestKey(key)
    }
}
