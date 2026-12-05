package com.furkan.prayerapp.ui.screens

import android.app.Activity
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatDelegate
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.filled.FormatSize
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.unit.sp
import com.furkan.prayerapp.R
import com.furkan.prayerapp.data.SettingsPrefs
import com.furkan.prayerapp.notifications.NotificationHelper
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    val settings by SettingsPrefs.observe(context).collectAsState(initial = com.furkan.prayerapp.data.Settings())
    
    // Local UI state
    var showMethodDialog by remember { mutableStateOf(false) }
    var showLanguageDialog by remember { mutableStateOf(false) }
    var showApiDialog by remember { mutableStateOf(false) }
    var selectedPrayerForSound by remember { mutableStateOf("fajr") }
    var showAdhanDialog by remember { mutableStateOf(false) }
    var showTestDialog by remember { mutableStateOf(false) }

    // Permission launcher
    val requestPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { isGranted: Boolean ->
        // Permission granted logic if needed
    }

    LaunchedEffect(Unit) {
        if (Build.VERSION.SDK_INT >= 33) {
            requestPermissionLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)
        }
    }

    // Permission launcher for audio access
    val audioPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { isGranted ->
        if (isGranted) {
            val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Cihazdan Seç")
            }
            // We need to launch the ringtone picker here, but we can't easily pass it to the other launcher.
            // So we'll just show a toast or let the user click again.
            // Better: Launch the picker directly from here if we could, but we need the result launcher.
            // Simplified: Just let the user know or rely on the button click logic to check permission first.
        }
    }

    val ringtonePickerLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        val data = result.data
        val picked: Uri? = if (Build.VERSION.SDK_INT >= 33) {
            data?.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            data?.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        }
        picked?.let { uri ->
            // Persist permission
            try {
                val takeFlags: Int = Intent.FLAG_GRANT_READ_URI_PERMISSION
                context.contentResolver.takePersistableUriPermission(uri, takeFlags)
            } catch (e: Exception) {
                // Ignore if not persistable (e.g. system sound)
            }

            scope.launch {
                updateSoundForPrayer(context, selectedPrayerForSound, uri.toString())
                // Recreate channels
                val s = SettingsPrefs.observe(context).first()
                NotificationHelper.recreateAllChannels(context, s)
            }
        }
    }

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
                .padding(16.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.Center
            ) {
                Icon(
                    Icons.Default.Settings,
                    contentDescription = null,
                    tint = Color(0xFFFFD700), // Gold
                    modifier = Modifier.size(28.dp)
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.settings),
                    fontSize = 24.sp,
                    fontWeight = FontWeight.Bold,
                    color = Color.White
                )
            }

            Spacer(Modifier.height(24.dp))

            SectionHeader(stringResource(R.string.notifications))

            SettingsSwitchItem(
                icon = Icons.Default.Notifications,
                title = stringResource(R.string.prayer_notifications),
                description = stringResource(R.string.prayer_notifications_desc),
                checked = settings.notificationsEnabled,
                onCheckedChange = { enabled ->
                    scope.launch {
                        SettingsPrefs.update(context) { it.copy(notificationsEnabled = enabled) }
                    }
                }
            )

            SettingsSwitchItem(
                icon = Icons.Default.Vibration,
                title = stringResource(R.string.vibration),
                description = stringResource(R.string.vibration_desc),
                checked = settings.vibrationEnabled,
                onCheckedChange = { enabled ->
                    scope.launch {
                        SettingsPrefs.update(context) { it.copy(vibrationEnabled = enabled) }
                    }
                }
            )

            SectionHeader(stringResource(R.string.adhan_sound))

            // Sabah
            SettingsClickableItem(
                icon = Icons.Default.MusicNote,
                title = stringResource(R.string.sound_selection_fajr),
                description = getSoundName(context, settings.adhanSoundFajr),
                onClick = { 
                    selectedPrayerForSound = "fajr"
                    showAdhanDialog = true 
                }
            )
            
            // Öğle
            SettingsClickableItem(
                icon = Icons.Default.MusicNote,
                title = stringResource(R.string.sound_selection_dhuhr),
                description = getSoundName(context, settings.adhanSoundDhuhr),
                onClick = { 
                    selectedPrayerForSound = "dhuhr"
                    showAdhanDialog = true 
                }
            )

            // İkindi
            SettingsClickableItem(
                icon = Icons.Default.MusicNote,
                title = stringResource(R.string.sound_selection_asr),
                description = getSoundName(context, settings.adhanSoundAsr),
                onClick = { 
                    selectedPrayerForSound = "asr"
                    showAdhanDialog = true 
                }
            )

            // Akşam
            SettingsClickableItem(
                icon = Icons.Default.MusicNote,
                title = stringResource(R.string.sound_selection_maghrib),
                description = getSoundName(context, settings.adhanSoundMaghrib),
                onClick = { 
                    selectedPrayerForSound = "maghrib"
                    showAdhanDialog = true 
                }
            )

            // Yatsı
            SettingsClickableItem(
                icon = Icons.Default.MusicNote,
                title = stringResource(R.string.sound_selection_isha),
                description = getSoundName(context, settings.adhanSoundIsha),
                onClick = { 
                    selectedPrayerForSound = "isha"
                    showAdhanDialog = true 
                }
            )

            SettingsClickableItem(
                icon = Icons.Default.PlayArrow,
                title = stringResource(R.string.test_notification),
                description = stringResource(R.string.test_notification_desc),
                onClick = { showTestDialog = true }
            )

            Spacer(Modifier.height(16.dp))

            SectionHeader(stringResource(R.string.prayer_settings))

            SettingsClickableItem(
                icon = Icons.Default.CloudQueue,
                title = stringResource(R.string.api_source),
                description = when (settings.apiSource) {
                    "diyanet" -> stringResource(R.string.source_diyanet)
                    else -> stringResource(R.string.source_aladhan)
                },
                onClick = { showApiDialog = true }
            )

            if (settings.apiSource == "aladhan") {
                SettingsClickableItem(
                    icon = Icons.Default.Calculate,
                    title = stringResource(R.string.calculation_method),
                    description = getMethodName(context, settings.calculationMethod),
                    onClick = { showMethodDialog = true }
                )
            }

            Spacer(Modifier.height(16.dp))

            SectionHeader(stringResource(R.string.appearance))

            SettingsSwitchItem(
                icon = Icons.Default.DarkMode,
                title = stringResource(R.string.dark_mode),
                description = stringResource(R.string.dark_mode_desc),
                checked = settings.darkMode,
                onCheckedChange = { enabled ->
                    scope.launch {
                        SettingsPrefs.update(context) { it.copy(darkMode = enabled) }
                    }
                }
            )

            SettingsClickableItem(
                icon = Icons.Default.Language,
                title = stringResource(R.string.language),
                description = stringResource(R.string.language_desc),
                onClick = { showLanguageDialog = true }
            )

            Spacer(Modifier.height(16.dp))

            SectionHeader(stringResource(R.string.ui_scale))

            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 6.dp),
                shape = RoundedCornerShape(12.dp),
                colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.12f))
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(
                            Icons.Default.FormatSize,
                            contentDescription = null,
                            tint = Color(0xFFFFD700),
                            modifier = Modifier.size(28.dp)
                        )
                        Spacer(Modifier.width(16.dp))
                        Text(
                            text = "${stringResource(R.string.ui_scale)}: ${(settings.uiScale * 100).toInt()}%",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Medium,
                            color = Color.White
                        )
                    }
                    
                    Slider(
                        value = settings.uiScale,
                        onValueChange = { newScale ->
                            scope.launch {
                                SettingsPrefs.update(context) { it.copy(uiScale = newScale) }
                            }
                        },
                        valueRange = 0.8f..1.3f,
                        steps = 4, // 0.8, 0.9, 1.0, 1.1, 1.2, 1.3
                        colors = SliderDefaults.colors(
                            thumbColor = Color(0xFFFFD700),
                            activeTrackColor = Color(0xFFFFD700),
                            inactiveTrackColor = Color.White.copy(alpha = 0.3f)
                        )
                    )
                    
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text("A", fontSize = 12.sp, color = Color.White)
                        Text("A", fontSize = 20.sp, color = Color.White)
                    }
                }
            }

            Spacer(Modifier.height(16.dp))

            SectionHeader(stringResource(R.string.about))

            SettingsClickableItem(
                icon = Icons.Default.Star,
                title = stringResource(R.string.rate_app),
                description = stringResource(R.string.rate_app_desc),
                onClick = {
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        data = Uri.parse("market://details?id=${context.packageName}")
                    }
                    try {
                        context.startActivity(intent)
                    } catch (e: Exception) {
                        val webIntent = Intent(Intent.ACTION_VIEW).apply {
                            data = Uri.parse("https://play.google.com/store/apps/details?id=${context.packageName}")
                        }
                        try { context.startActivity(webIntent) } catch (_: Exception) {}
                    }
                }
            )

            SettingsClickableItem(
                icon = Icons.Default.Share,
                title = stringResource(R.string.share_app),
                description = stringResource(R.string.share_app_desc),
                onClick = {
                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_SUBJECT, context.getString(R.string.app_name))
                        putExtra(Intent.EXTRA_TEXT, context.getString(R.string.share_app_text))
                    }
                    context.startActivity(Intent.createChooser(shareIntent, context.getString(R.string.share_app)))
                }
            )

            SettingsClickableItem(
                icon = Icons.Default.Lock,
                title = stringResource(R.string.privacy_policy),
                description = stringResource(R.string.privacy_policy),
                onClick = {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(context.getString(R.string.privacy_policy_url)))
                    try { context.startActivity(intent) } catch (_: Exception) {}
                }
            )

            SettingsClickableItem(
                icon = Icons.Default.Info,
                title = stringResource(R.string.about_app),
                description = stringResource(R.string.version_fmt, com.furkan.prayerapp.BuildConfig.VERSION_NAME),
                onClick = { }
            )

            Spacer(Modifier.height(32.dp))

        }
    }

    if (showTestDialog) {
        AlertDialog(
            onDismissRequest = { showTestDialog = false },
            title = { Text(stringResource(R.string.test_dialog_title)) },
            text = {
                Column {
                    val testOptions = listOf(
                        "fajr" to R.string.fajr,
                        "dhuhr" to R.string.dhuhr,
                        "asr" to R.string.asr,
                        "maghrib" to R.string.maghrib,
                        "isha" to R.string.isha
                    )
                    
                    testOptions.forEach { (prayerKey, nameResId) ->
                        val prayerName = stringResource(nameResId)
                        TextButton(
                            onClick = {
                                scope.launch {
                                    // Kanalları güncelle (ses dosyasının varlığını garantilemek için)
                                    NotificationHelper.recreateAllChannels(context, settings)
                                    NotificationHelper.showPrayerNotification(
                                        context = context,
                                        prayerName = prayerKey,
                                        title = context.getString(R.string.test_title_fmt, prayerName),
                                        text = context.getString(R.string.test_body_fmt, prayerName),
                                        vibrationEnabled = settings.vibrationEnabled,
                                        settings = settings
                                    )
                                }
                                showTestDialog = false
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(prayerName, color = Color.Black)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showTestDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            }
        )
    }

    if (showAdhanDialog) {
        val soundOptions = listOf(
            "default" to "Varsayılan",
            "nasip_sabah" to "Nasip - Sabah Makamı",
            "nasip_ogle" to "Nasip - Öğle Makamı",
            "nasip_ikindi" to "Nasip - İkindi Makamı",
            "nasip_aksam" to "Nasip - Akşam Makamı",
            "nasip_yatsi" to "Nasip - Yatsı Makamı"
        )

        AlertDialog(
            onDismissRequest = { showAdhanDialog = false },
            title = { Text("Ezan Sesi Seç") },
            text = {
                Column(modifier = Modifier.verticalScroll(rememberScrollState())) {
                    soundOptions.forEach { (value, name) ->
                        TextButton(
                            onClick = {
                                scope.launch {
                                    updateSoundForPrayer(context, selectedPrayerForSound, value)
                                    // Update local state explicitly
                                    // Update local state explicitly - REMOVED (handled by collectAsState)
                                    // Seçim sonrası kanalları güncelle
                                    val s = SettingsPrefs.observe(context).first()
                                    NotificationHelper.recreateAllChannels(context, s)
                                }
                                showAdhanDialog = false
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(name, color = Color.Black)
                        }
                    }

                    HorizontalDivider()

                    TextButton(
                        onClick = {
                            val permission = if (Build.VERSION.SDK_INT >= 33) {
                                android.Manifest.permission.READ_MEDIA_AUDIO
                            } else {
                                android.Manifest.permission.READ_EXTERNAL_STORAGE
                            }

                            if (androidx.core.content.ContextCompat.checkSelfPermission(context, permission) == android.content.pm.PackageManager.PERMISSION_GRANTED) {
                                val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                                    putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                                    putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Cihazdan Seç")
                                }
                                ringtonePickerLauncher.launch(intent)
                                showAdhanDialog = false
                            } else {
                                audioPermissionLauncher.launch(permission)
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text("Cihazdan Seç...", color = Color.Blue)
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showAdhanDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            }
        )
    }

    if (showApiDialog) {
        AlertDialog(
            onDismissRequest = { showApiDialog = false },
            title = { Text(stringResource(R.string.api_source)) },
            text = {
                Column {
                    listOf(
                        "aladhan" to stringResource(R.string.source_aladhan),
                        "diyanet" to stringResource(R.string.source_diyanet)
                    ).forEach { (value, name) ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable {
                                    scope.launch {
                                        SettingsPrefs.update(context) { it.copy(apiSource = value) }
                                    }
                                    showApiDialog = false
                                }
                                .padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = settings.apiSource == value,
                                onClick = null
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(name, fontSize = 15.sp)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showApiDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            }
        )
    }

    if (showMethodDialog) {
        AlertDialog(
            onDismissRequest = { showMethodDialog = false },
            title = { Text(stringResource(R.string.calc_method)) },
            text = {
                Column {
                    listOf(
                        13 to "Diyanet (Türkiye)",
                        2 to "Dünya İslam Birliği",
                        3 to "Mısır",
                        4 to "Mekke (Ümmül Kura)",
                        5 to "Karachi",
                        7 to "Tahran"
                    ).forEach { (value, name) ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable {
                                    scope.launch {
                                        SettingsPrefs.update(context) { it.copy(calculationMethod = value) }
                                    }
                                    showMethodDialog = false
                                }
                                .padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = settings.calculationMethod == value,
                                onClick = null
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(name)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showMethodDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            }
        )
    }

    if (showLanguageDialog) {
        AlertDialog(
            onDismissRequest = { showLanguageDialog = false },
            title = { Text(stringResource(R.string.select_language)) },
            text = {
                Column {
                    listOf(
                        "tr" to "Türkçe",
                        "en" to "English",
                        "ar" to "العربية",
                        "de" to "Deutsch",
                        "fr" to "Français",
                        "nl" to "Nederlands"
                    ).forEach { (code, name) ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable {
                                    scope.launch {
                                        SettingsPrefs.update(context) { it.copy(language = code) }
                                        val locales = if (code.isBlank() || code == "system")
                                            androidx.core.os.LocaleListCompat.getEmptyLocaleList()
                                        else
                                            androidx.core.os.LocaleListCompat.forLanguageTags(code)
                                        AppCompatDelegate.setApplicationLocales(locales)
                                        (context as? android.app.Activity)?.recreate()
                                    }
                                    showLanguageDialog = false
                                }
                                .padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(name, fontSize = 16.sp)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showLanguageDialog = false }) {
                    Text(stringResource(R.string.close))
                }
            }
        )
    }
}

// Helpers

@Composable
private fun SectionHeader(title: String) {
    Text(
        text = title,
        fontSize = 14.sp,
        fontWeight = FontWeight.Bold,
        color = Color.White.copy(alpha = 0.7f),
        modifier = Modifier.padding(vertical = 8.dp)
    )
}

@Composable
private fun SettingsSwitchItem(
    icon: ImageVector,
    title: String,
    description: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 6.dp),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.12f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                icon,
                contentDescription = null,
                tint = Color(0xFFFFD700), // Gold
                modifier = Modifier.size(28.dp)
            )
            Spacer(Modifier.width(16.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = title,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Medium,
                    color = Color.White
                )
                Text(
                    text = description,
                    fontSize = 12.sp,
                    color = Color.White.copy(alpha = 0.7f)
                )
            }
            Switch(
                checked = checked,
                onCheckedChange = onCheckedChange,
                colors = SwitchDefaults.colors(
                    checkedThumbColor = Color(0xFFFFD700), // Gold
                    checkedTrackColor = Color(0xFFFFD700).copy(alpha = 0.5f)
                )
            )
        }
    }
}

@Composable
private fun SettingsClickableItem(
    icon: ImageVector,
    title: String,
    description: String,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 6.dp)
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.12f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                icon,
                contentDescription = null,
                tint = Color(0xFFFFD700), // Gold
                modifier = Modifier.size(28.dp)
            )
            Spacer(Modifier.width(16.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = title,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Medium,
                    color = Color.White
                )
                Text(
                    text = description,
                    fontSize = 12.sp,
                    color = Color.White.copy(alpha = 0.7f)
                )
            }
            Icon(
                Icons.Default.ChevronRight,
                contentDescription = null,
                tint = Color.White.copy(alpha = 0.5f)
            )
        }
    }
}

private fun getMethodName(context: android.content.Context, method: Int): String {
    return when (method) {
        13 -> context.getString(R.string.method_diyanet)
        2 -> context.getString(R.string.method_mwl)
        3 -> context.getString(R.string.method_egypt)
        4 -> context.getString(R.string.method_makkah)
        5 -> context.getString(R.string.method_karachi)
        7 -> context.getString(R.string.method_tehran)
        else -> context.getString(R.string.method_unknown)
    }
}

private fun getSoundName(context: android.content.Context, uri: String): String {
    return when (uri) {
        "default" -> context.getString(R.string.sound_default)
        "nasip_sabah" -> context.getString(R.string.sound_fajr)
        "nasip_ogle" -> context.getString(R.string.sound_dhuhr)
        "nasip_ikindi" -> context.getString(R.string.sound_asr)
        "nasip_aksam" -> context.getString(R.string.sound_maghrib)
        "nasip_yatsi" -> context.getString(R.string.sound_isha)
        else -> context.getString(R.string.sound_custom)
    }
}

private suspend fun updateSoundForPrayer(context: android.content.Context, prayer: String, uri: String) {
    SettingsPrefs.update(context) { current ->
        when(prayer) {
            "fajr" -> current.copy(adhanSoundFajr = uri)
            "dhuhr" -> current.copy(adhanSoundDhuhr = uri)
            "asr" -> current.copy(adhanSoundAsr = uri)
            "maghrib" -> current.copy(adhanSoundMaghrib = uri)
            "isha" -> current.copy(adhanSoundIsha = uri)
            else -> current
        }
    }
}
