package com.furkan.prayerapp.ui.screens

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.GpsFixed
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.LocationDisabled
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.furkan.prayerapp.R
import com.furkan.prayerapp.data.LocationPrefs
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import java.util.Locale
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

@Composable
fun QiblaScreen() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var userLat by remember { mutableStateOf<Double?>(null) }
    var userLon by remember { mutableStateOf<Double?>(null) }

    var permissionDenied by remember { mutableStateOf(false) }
    var gettingLocation by remember { mutableStateOf(false) }
    var hasMagnetometer by remember { mutableStateOf(true) }

    var azimuthRaw by remember { mutableFloatStateOf(0f) }
    var isCalibrated by remember { mutableStateOf(false) }

    // Kıble yönü hesapla
    val qiblaDirection by remember(userLat, userLon) {
        derivedStateOf {
            calculateQiblaDirection(userLat, userLon)
        }
    }

    // Smooth animasyon
    val animatedAzimuth by animateFloatAsState(
        targetValue = azimuthRaw,
        animationSpec = tween(durationMillis = 200),
        label = "azimuthAnim"
    )

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { result ->
        val granted = result.values.all { it }
        permissionDenied = !granted
        if (granted) {
            scope.launch {
                fetchAndSaveCoordinates(context, { gettingLocation = it }) { lat, lon ->
                    userLat = lat
                    userLon = lon
                }
            }
        }
    }

    // İlk açılışta konum yükle
    LaunchedEffect(Unit) {
        val saved = LocationPrefs.read(context)
        if (saved.latitude != null && saved.longitude != null) {
            userLat = saved.latitude
            userLon = saved.longitude
        } else {
            // GPS izni varsa dene
            val fine = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION)
            val coarse = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION)
            
            if (fine == PackageManager.PERMISSION_GRANTED || coarse == PackageManager.PERMISSION_GRANTED) {
                fetchAndSaveCoordinates(context, { gettingLocation = it }) { lat, lon ->
                    userLat = lat
                    userLon = lon
                }
            } else if (!saved.city.isNullOrBlank()) {
                // İzin yok ama şehir seçili -> Geocoder ile koordinat bul
                gettingLocation = true
                try {
                    val geocoder = android.location.Geocoder(context, Locale.getDefault())
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                        geocoder.getFromLocationName(saved.city + " " + (saved.country ?: ""), 1) { addresses ->
                            val addr = addresses.firstOrNull()
                            if (addr != null) {
                                userLat = addr.latitude
                                userLon = addr.longitude
                                // Koordinatları kaydet ki bir dahakine hızlı olsun
                                scope.launch {
                                    LocationPrefs.saveCoordinates(context, addr.latitude, addr.longitude)
                                }
                            }
                            gettingLocation = false
                        }
                    } else {
                        @Suppress("DEPRECATION")
                        val addresses = geocoder.getFromLocationName(saved.city + " " + (saved.country ?: ""), 1)
                        val addr = addresses?.firstOrNull()
                        if (addr != null) {
                            userLat = addr.latitude
                            userLon = addr.longitude
                            LocationPrefs.saveCoordinates(context, addr.latitude, addr.longitude)
                        }
                        gettingLocation = false
                    }
                } catch (e: Exception) {
                    gettingLocation = false
                }
            }
        }
    }

    // Sensör listener
    DisposableEffect(userLat, userLon) {
        val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager

        val rotationVector = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magnetometer = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        val useRotationVector = rotationVector != null
        hasMagnetometer = magnetometer != null || rotationVector != null

        val rotationMatrix = FloatArray(9)
        val orientation = FloatArray(3)
        val accelerometerValues = FloatArray(3)
        val magnetometerValues = FloatArray(3)

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                try {
                    if (useRotationVector && event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
                        SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                        SensorManager.getOrientation(rotationMatrix, orientation)

                        var azimuth = Math.toDegrees(orientation[0].toDouble()).toFloat()
                        if (azimuth < 0) azimuth += 360f

                        val corrected = applyDeclinationIfAvailable(azimuth, userLat, userLon)
                        azimuthRaw = normalizeAngle(corrected)
                        isCalibrated = true
                        return
                    }

                    when (event.sensor.type) {
                        Sensor.TYPE_ACCELEROMETER -> {
                            System.arraycopy(event.values, 0, accelerometerValues, 0, 3)
                        }
                        Sensor.TYPE_MAGNETIC_FIELD -> {
                            System.arraycopy(event.values, 0, magnetometerValues, 0, 3)
                        }
                    }

                    if (SensorManager.getRotationMatrix(
                            rotationMatrix,
                            null,
                            accelerometerValues,
                            magnetometerValues
                        )
                    ) {
                        SensorManager.getOrientation(rotationMatrix, orientation)

                        var azimuth = Math.toDegrees(orientation[0].toDouble()).toFloat()
                        if (azimuth < 0) azimuth += 360f

                        val corrected = applyDeclinationIfAvailable(azimuth, userLat, userLon)
                        azimuthRaw = normalizeAngle(corrected)
                        isCalibrated = true
                    }
                } catch (_: Exception) {
                    // Sensör hatası
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        try {
            if (useRotationVector) {
                sensorManager.registerListener(
                    listener,
                    rotationVector,
                    SensorManager.SENSOR_DELAY_UI
                )
            } else {
                accelerometer?.let {
                    sensorManager.registerListener(listener, it, SensorManager.SENSOR_DELAY_UI)
                }
                magnetometer?.let {
                    sensorManager.registerListener(listener, it, SensorManager.SENSOR_DELAY_UI)
                }
            }
        } catch (_: SecurityException) {}

        onDispose { sensorManager.unregisterListener(listener) }
    }

    // UI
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
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            // Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.Center
            ) {
                Icon(
                    Icons.Default.Explore,
                    contentDescription = null,
                    tint = Color(0xFFFFD700), // Gold
                    modifier = Modifier.size(28.dp)
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.qibla_direction),
                    fontSize = 24.sp,
                    fontWeight = FontWeight.Bold,
                    color = Color.White
                )
            }
            Spacer(Modifier.height(6.dp))
            HorizontalDivider(color = Color.White.copy(alpha = 0.2f))
            Spacer(Modifier.height(32.dp))

            if (!hasMagnetometer) {
                Card(
                    colors = CardDefaults.cardColors(containerColor = Color(0xFFFF5252).copy(alpha = 0.9f)),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        modifier = Modifier.padding(16.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Default.LocationDisabled, null, tint = Color.White)
                        Spacer(Modifier.width(12.dp))
                        Text(stringResource(R.string.no_compass_sensor), color = Color.White)
                    }
                }
                Spacer(Modifier.height(16.dp))
            }

            if (gettingLocation) {
                CircularProgressIndicator(color = Color(0xFFFFD700))
                Spacer(Modifier.height(12.dp))
                Text(
                    text = stringResource(R.string.qibla_getting_location),
                    color = Color.White.copy(alpha = 0.8f),
                    fontSize = 14.sp
                )
                Spacer(Modifier.height(20.dp))
            }

            // Compass View
            Box(
                modifier = Modifier
                    .size(320.dp)
                    .padding(16.dp),
                contentAlignment = Alignment.Center
            ) {
                QiblaCompass(
                    azimuthDeg = animatedAzimuth,
                    qiblaDeg = qiblaDirection,
                    calibrated = isCalibrated
                )
            }

            Spacer(Modifier.height(32.dp))

            // Info Card
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.1f))
            ) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    QiblaInfo(
                        azimuth = animatedAzimuth,
                        qibla = qiblaDirection,
                        calibrated = isCalibrated,
                        hasCoordinates = userLat != null && userLon != null
                    )
                }
            }

            Spacer(Modifier.weight(1f))

            // Location Button
            if (userLat == null || userLon == null) {
                Button(
                    onClick = {
                        permissionDenied = false
                        permissionLauncher.launch(
                            arrayOf(
                                Manifest.permission.ACCESS_FINE_LOCATION,
                                Manifest.permission.ACCESS_COARSE_LOCATION
                            )
                        )
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFFFFD700), // Gold
                        contentColor = Color(0xFF004D40)
                    ),
                    modifier = Modifier.fillMaxWidth().height(50.dp)
                ) {
                    Icon(Icons.Default.GpsFixed, contentDescription = null)
                    Spacer(Modifier.width(8.dp))
                    Text(text = stringResource(R.string.enable_location), fontWeight = FontWeight.Bold)
                }
            } else {
                TextButton(
                    onClick = {
                        scope.launch {
                            fetchAndSaveCoordinates(context, { gettingLocation = it }) { lat, lon ->
                                userLat = lat
                                userLon = lon
                            }
                        }
                    },
                    colors = ButtonDefaults.textButtonColors(contentColor = Color.White.copy(alpha = 0.7f))
                ) {
                    Icon(Icons.Default.GpsFixed, contentDescription = null, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(8.dp))
                    Text(text = stringResource(R.string.refresh_location), fontSize = 12.sp)
                }
            }
        }
    }
}

@Composable
private fun QiblaCompass(
    azimuthDeg: Float,
    qiblaDeg: Float,
    calibrated: Boolean
) {
    val compassSize = 280.dp
    
    Box(modifier = Modifier.size(compassSize)) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val center = Offset(size.width / 2, size.height / 2)
            val radius = size.minDimension / 2

            // 1. Outer Ring (Gold)
            drawCircle(
                color = Color(0xFFFFD700).copy(alpha = 0.3f),
                radius = radius,
                center = center,
                style = Stroke(width = 4.dp.toPx())
            )

            // 2. Inner Background
            drawCircle(
                color = Color(0xFF004D40).copy(alpha = 0.6f),
                radius = radius - 8.dp.toPx(),
                center = center
            )

            // 3. Ticks and Cardinals
            rotate(-azimuthDeg, center) {
                // Ticks
                for (i in 0 until 360 step 5) {
                    val isMajor = i % 90 == 0
                    val isMinor = i % 30 == 0
                    
                    val startRadius = if (isMajor) radius - 25.dp.toPx() else if (isMinor) radius - 15.dp.toPx() else radius - 10.dp.toPx()
                    val endRadius = radius - 8.dp.toPx()
                    
                    val angleRad = Math.toRadians(i.toDouble() - 90)
                    val start = Offset(
                        (center.x + startRadius * cos(angleRad)).toFloat(),
                        (center.y + startRadius * sin(angleRad)).toFloat()
                    )
                    val end = Offset(
                        (center.x + endRadius * cos(angleRad)).toFloat(),
                        (center.y + endRadius * sin(angleRad)).toFloat()
                    )

                    drawLine(
                        color = if (isMajor) Color(0xFFFFD700) else Color.White.copy(alpha = 0.5f),
                        start = start,
                        end = end,
                        strokeWidth = if (isMajor) 3.dp.toPx() else 1.dp.toPx(),
                        cap = StrokeCap.Round
                    )
                }
                
                // Cardinals (N, E, S, W)
                // North (Red Triangle)
                val northPath = Path().apply {
                    moveTo(center.x, center.y - radius + 30.dp.toPx())
                    lineTo(center.x - 10.dp.toPx(), center.y - radius + 50.dp.toPx())
                    lineTo(center.x + 10.dp.toPx(), center.y - radius + 50.dp.toPx())
                    close()
                }
                drawPath(northPath, Color(0xFFFF5252))
            }
            
            // 4. Qibla Indicator (Simple Arrow)
            val qiblaAngle = qiblaDeg - azimuthDeg
            rotate(qiblaAngle, center) {
                // Arrow Shaft
                drawLine(
                    color = Color(0xFFFFD700), // Gold
                    start = center,
                    end = Offset(center.x, center.y - radius + 20.dp.toPx()),
                    strokeWidth = 4.dp.toPx(),
                    cap = StrokeCap.Round
                )
                
                // Arrow Head
                val arrowPath = Path().apply {
                    moveTo(center.x, center.y - radius + 10.dp.toPx())
                    lineTo(center.x - 15.dp.toPx(), center.y - radius + 40.dp.toPx())
                    lineTo(center.x + 15.dp.toPx(), center.y - radius + 40.dp.toPx())
                    close()
                }
                drawPath(arrowPath, Color(0xFFFFD700))

                // Kaaba Icon (Restored)
                val iconCenterY = center.y - radius + 55.dp.toPx()
                val iconSize = 24.dp.toPx()
                val halfSize = iconSize / 2
                
                // Cube Body (Black)
                drawRect(
                    color = Color.Black,
                    topLeft = Offset(center.x - halfSize, iconCenterY - halfSize),
                    size = androidx.compose.ui.geometry.Size(iconSize, iconSize)
                )
                
                // Gold Band (Top 1/3)
                drawRect(
                    color = Color(0xFFFFD700),
                    topLeft = Offset(center.x - halfSize, iconCenterY - halfSize + (iconSize * 0.2f)),
                    size = androidx.compose.ui.geometry.Size(iconSize, iconSize * 0.15f)
                )
            }

            // 5. Center Pivot
            drawCircle(
                color = Color(0xFFFFD700),
                radius = 8.dp.toPx(),
                center = center
            )
            drawCircle(
                color = Color(0xFF004D40),
                radius = 4.dp.toPx(),
                center = center
            )
        }
    }
}

@Composable
private fun QiblaInfo(
    azimuth: Float,
    qibla: Float,
    calibrated: Boolean,
    hasCoordinates: Boolean
) {
    var angleDiff = qibla - azimuth
    while (angleDiff < 0) angleDiff += 360f
    while (angleDiff > 360f) angleDiff -= 360f

    val isAligned = angleDiff in 355f..360f || angleDiff in 0f..5f

    if (!hasCoordinates) {
        Text(
            text = stringResource(R.string.enable_gps),
            fontSize = 16.sp,
            color = Color.White.copy(alpha = 0.8f),
            textAlign = TextAlign.Center
        )
    } else {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            if (isAligned && calibrated) {
                Text(
                    text = stringResource(R.string.aligned_with_qibla),
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold,
                    color = Color(0xFFFFD700), // Gold
                    textAlign = TextAlign.Center
                )
                Text(
                    text = stringResource(R.string.perfect_alignment),
                    fontSize = 14.sp,
                    color = Color.White.copy(alpha = 0.8f),
                    textAlign = TextAlign.Center
                )
            } else {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            text = stringResource(R.string.current_direction),
                            fontSize = 12.sp,
                            color = Color.White.copy(alpha = 0.6f)
                        )
                        Text(
                            text = "${azimuth.toInt()}°",
                            fontSize = 24.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color.White
                        )
                    }
                    
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            text = stringResource(R.string.qibla_direction),
                            fontSize = 12.sp,
                            color = Color.White.copy(alpha = 0.6f)
                        )
                        Text(
                            text = "${qibla.toInt()}°",
                            fontSize = 24.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color(0xFFFFD700)
                        )
                    }
                }
                
                if (calibrated) {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = stringResource(R.string.rotate_until_aligned),
                        fontSize = 14.sp,
                        color = Color.White.copy(alpha = 0.7f),
                        textAlign = TextAlign.Center
                    )
                }
            }
            
            // Debug/Info Section
            Spacer(Modifier.height(24.dp))
            Card(
                colors = CardDefaults.cardColors(containerColor = Color.Black.copy(alpha = 0.3f)),
                shape = RoundedCornerShape(8.dp)
            ) {
                Column(
                    modifier = Modifier.padding(8.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    val context = LocalContext.current
                    val saved by produceState(initialValue = LocationPrefs.LocationSetting()) {
                        value = LocationPrefs.read(context)
                    }
                    
                    // If city is missing (GPS mode), try to find it from coordinates for display
                    var displayCity by remember { mutableStateOf(saved.city) }
                    var displayCountry by remember { mutableStateOf(saved.country) }

                    LaunchedEffect(saved) {
                        val lat = saved.latitude
                        val lon = saved.longitude
                        if (saved.city == null && lat != null && lon != null) {
                            try {
                                val geocoder = android.location.Geocoder(context, Locale.getDefault())
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                                    geocoder.getFromLocation(lat, lon, 1) { addresses ->
                                        val addr = addresses.firstOrNull()
                                        if (addr != null) {
                                            displayCity = addr.locality ?: addr.subAdminArea ?: "GPS"
                                            displayCountry = addr.countryName ?: saved.country ?: ""
                                        }
                                    }
                                } else {
                                    @Suppress("DEPRECATION")
                                    val addresses = geocoder.getFromLocation(lat, lon, 1)
                                    val addr = addresses?.firstOrNull()
                                    if (addr != null) {
                                        displayCity = addr.locality ?: addr.subAdminArea ?: "GPS"
                                        displayCountry = addr.countryName ?: saved.country ?: ""
                                    }
                                }
                            } catch (e: Exception) {
                                // Ignore geocoder errors
                            }
                        } else {
                            displayCity = saved.city
                            displayCountry = saved.country
                        }
                    }

                    val finalCity = displayCity ?: "GPS"
                    val finalCountry = displayCountry ?: ""
                    
                    Text(
                        text = String.format(context.getString(R.string.location_fmt), finalCity, finalCountry),
                        fontSize = 12.sp,
                        color = Color.White.copy(alpha = 0.7f)
                    )
                    
                    if (saved.latitude != null && saved.longitude != null) {
                         Text(
                            text = String.format(context.getString(R.string.coords_label_fmt), saved.latitude, saved.longitude),
                            fontSize = 11.sp,
                            color = Color.White.copy(alpha = 0.5f)
                        )
                    }
                }
            }
        }
    }
}

@SuppressLint("MissingPermission")
private suspend fun fetchAndSaveCoordinates(
    context: Context,
    onState: (Boolean) -> Unit,
    onResult: (Double?, Double?) -> Unit
) {
    try {
        onState(true)

        val fineGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        val coarseGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        if (!fineGranted && !coarseGranted) {
            onResult(null, null)
            return
        }

        val fused = LocationServices.getFusedLocationProviderClient(context)

        var location = try {
            fused.lastLocation.await()
        } catch (_: SecurityException) {
            null
        }

        if (location == null) {
            try {
                location = fused.getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, null).await()
            } catch (_: Exception) {}
        }

        if (location != null) {
            LocationPrefs.saveCoordinates(context, location.latitude, location.longitude)
            onResult(location.latitude, location.longitude)
        } else {
            onResult(null, null)
        }
    } catch (_: Exception) {
        onResult(null, null)
    } finally {
        delay(300)
        onState(false)
    }
}

private fun applyDeclinationIfAvailable(
    azimuthDeg: Float,
    userLat: Double?,
    userLon: Double?
): Float {
    if (userLat == null || userLon == null) return azimuthDeg
    return try {
        val field = GeomagneticField(
            userLat.toFloat(),
            userLon.toFloat(),
            0f,
            System.currentTimeMillis()
        )
        var corrected = azimuthDeg + field.declination
        corrected = normalizeAngle(corrected)
        corrected
    } catch (_: Exception) {
        azimuthDeg
    }
}

private fun calculateQiblaDirection(userLat: Double?, userLon: Double?): Float {
    val kaabaLat = 21.4225
    val kaabaLon = 39.8262
    if (userLat == null || userLon == null) return 0f

    val lat1 = Math.toRadians(userLat)
    val lon1 = Math.toRadians(userLon)
    val lat2 = Math.toRadians(kaabaLat)
    val lon2 = Math.toRadians(kaabaLon)

    val dLon = lon2 - lon1
    val y = sin(dLon) * cos(lat2)
    val x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)

    var bearing = Math.toDegrees(atan2(y, x)).toFloat()
    bearing = normalizeAngle(bearing)

    return bearing
}

private fun normalizeAngle(angle: Float): Float {
    var normalized = angle % 360f
    if (normalized < 0) normalized += 360f
    return normalized
}
