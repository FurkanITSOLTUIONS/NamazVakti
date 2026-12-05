package com.furkan.prayerapp.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.Event
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.furkan.prayerapp.R
import com.furkan.prayerapp.data.HijriDate
import java.time.LocalDate
import java.time.chrono.HijrahChronology
import java.time.chrono.HijrahDate
import java.time.format.DateTimeFormatter
import java.util.Locale

data class IslamicEvent(
    val nameRes: Int,
    val hijriMonth: Int,
    val hijriDay: Int
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun IslamicCalendarScreen(
    currentHijriDate: HijriDate?,
    onBackClick: () -> Unit
) {
    val events = listOf(
        IslamicEvent(R.string.event_new_year, 1, 1),
        IslamicEvent(R.string.event_ashura, 1, 10),
        IslamicEvent(R.string.event_mawlid, 3, 12),
        IslamicEvent(R.string.event_isra_miraj, 7, 27),
        IslamicEvent(R.string.event_berat, 8, 15),
        IslamicEvent(R.string.event_ramadan, 9, 1),
        IslamicEvent(R.string.event_kadir, 9, 27),
        IslamicEvent(R.string.event_eid_fitr, 10, 1),
        IslamicEvent(R.string.event_arafah, 12, 9),
        IslamicEvent(R.string.event_eid_adha, 12, 10)
    )

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(stringResource(R.string.islamic_calendar), color = Color.White) },
                navigationIcon = {
                    IconButton(onClick = onBackClick) {
                        Icon(Icons.Default.ArrowBack, contentDescription = null, tint = Color.White)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = Color.Transparent
                )
            )
        },
        containerColor = Color.Transparent
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    brush = Brush.verticalGradient(
                        colors = listOf(
                            Color(0xFF009688), // Turquoise
                            Color(0xFF004D40)  // Dark Teal
                        )
                    )
                )
                .padding(padding)
        ) {
            Column(modifier = Modifier.padding(16.dp)) {
                // Current Date Card
                currentHijriDate?.let { date ->
                    Card(
                        modifier = Modifier.fillMaxWidth().padding(bottom = 16.dp),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.15f))
                    ) {
                        Column(
                            modifier = Modifier.padding(20.dp).fillMaxWidth(),
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Text(
                                text = stringResource(R.string.today),
                                color = Color(0xFFFFD700),
                                fontSize = 14.sp,
                                fontWeight = FontWeight.Bold
                            )
                            Spacer(Modifier.height(8.dp))
                            Text(
                                text = "${date.day} ${stringResource(getHijriMonthRes(date.month.number))} ${date.year}",
                                color = Color.White,
                                fontSize = 24.sp,
                                fontWeight = FontWeight.Bold,
                                textAlign = TextAlign.Center
                            )
                            Spacer(Modifier.height(4.dp))
                            // Gregorian Date
                            // Assuming date.date is something like "DD.MM.YYYY" or we can use the separate fields if available
                            // But wait, HijriDate object in PrayerApi.kt has 'date' field which is the Hijri date string.
                            // We need the Gregorian date which is passed in PrayerData but not directly in HijriDate object usually.
                            // Ah, looking at PrayerApi.kt, PrayerData has 'date' which contains 'gregorian' and 'hijri'.
                            // But this screen only receives 'HijriDate'.
                            // We should probably pass the full 'DateInfo' or just the Gregorian string if we want to be precise.
                            // However, based on the current signature, we only have HijriDate.
                            // Let's try to calculate it or just use the passed data if possible.
                            // Actually, the caller of this screen likely passes `state.prayerTimes?.date?.hijri`.
                            // If we want Gregorian, we should change the parameter to `DateInfo` or pass Gregorian separately.
                            // For now, let's try to calculate it from Hijri using java.time if possible, OR
                            // better, let's assume the user will update the call site or we can't show it perfectly without changing the signature.
                            // BUT, I can't change the call site easily without seeing it.
                            // Wait, I can see `PrayerApi.kt`. `HijriDate` struct: val date: String, val day: String, val month: MonthInfo, val year: String.
                            // It doesn't have Gregorian info.
                            // I should probably use `getGregorianDateForHijri` for today as well if I can't change the signature.
                            // Or I can try to parse `date.year`, `date.month.number`, `date.day`.
                            
                            val gDate = getGregorianDateForHijri(
                                date.year.toIntOrNull() ?: 1447,
                                date.month.number,
                                date.day.toIntOrNull() ?: 1
                            )
                            Text(
                                text = gDate,
                                color = Color.White.copy(alpha = 0.8f),
                                fontSize = 16.sp,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                }

                Text(
                    text = stringResource(R.string.important_dates),
                    color = Color.White.copy(alpha = 0.8f),
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(bottom = 12.dp)
                )

                LazyColumn {
                    items(events) { event ->
                        EventItem(event, currentHijriDate)
                    }
                }
            }
        }
    }
}

@Composable
fun EventItem(event: IslamicEvent, currentHijriDate: HijriDate?) {
    val isToday = currentHijriDate?.let {
        it.month.number == event.hijriMonth && it.day.toIntOrNull() == event.hijriDay
    } ?: false

    val isPast = currentHijriDate?.let {
        if (it.month.number > event.hijriMonth) true
        else it.month.number == event.hijriMonth && (it.day.toIntOrNull() ?: 0) > event.hijriDay
    } ?: false

    val alpha = if (isPast) 0.6f else 1f
    val iconTint = if (isToday) Color(0xFFFFD700) else Color.White

    // Calculate Gregorian Date for the event
    val currentYear = currentHijriDate?.year?.toIntOrNull() ?: 1447
    // If the event is in a month before the current month, it might be next year? 
    // Usually Islamic calendars show the current Hijri year's events.
    val gregDate = getGregorianDateForHijri(currentYear, event.hijriMonth, event.hijriDay)

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 6.dp),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = 0.1f))
    ) {
        Row(
            modifier = Modifier
                .padding(16.dp)
                .fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                imageVector = if (isToday) Icons.Default.Star else Icons.Default.Event,
                contentDescription = null,
                tint = iconTint.copy(alpha = alpha),
                modifier = Modifier.size(24.dp)
            )
            Spacer(Modifier.width(16.dp))
            Column(
                modifier = Modifier.weight(1f),
                horizontalAlignment = Alignment.CenterHorizontally // Center text
            ) {
                Text(
                    text = stringResource(event.nameRes),
                    color = Color.White.copy(alpha = alpha),
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "${event.hijriDay} ${stringResource(getHijriMonthRes(event.hijriMonth))}",
                    color = Color.White.copy(alpha = 0.7f * alpha),
                    fontSize = 14.sp,
                    textAlign = TextAlign.Center
                )
                // Show Gregorian Date
                Text(
                    text = gregDate,
                    color = Color(0xFFFFD700).copy(alpha = 0.8f * alpha), // Gold color for distinction
                    fontSize = 13.sp,
                    textAlign = TextAlign.Center
                )
            }
            if (isToday) {
                Spacer(Modifier.width(8.dp))
                Text(
                    text = stringResource(R.string.today),
                    color = Color(0xFFFFD700),
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold
                )
            }
        }
    }
}

fun getHijriMonthRes(month: Int): Int {
    return when (month) {
        1 -> R.string.hijri_month_1
        2 -> R.string.hijri_month_2
        3 -> R.string.hijri_month_3
        4 -> R.string.hijri_month_4
        5 -> R.string.hijri_month_5
        6 -> R.string.hijri_month_6
        7 -> R.string.hijri_month_7
        8 -> R.string.hijri_month_8
        9 -> R.string.hijri_month_9
        10 -> R.string.hijri_month_10
        11 -> R.string.hijri_month_11
        12 -> R.string.hijri_month_12
        else -> R.string.hijri_month_1 // Fallback
    }
}

fun getGregorianDateForHijri(hYear: Int, hMonth: Int, hDay: Int): String {
    return try {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            val hijrahDate = HijrahDate.of(hYear, hMonth, hDay)
            val localDate = LocalDate.from(hijrahDate)
            val formatter = DateTimeFormatter.ofPattern("d MMMM yyyy", Locale.getDefault())
            localDate.format(formatter)
        } else {
            "" // Fallback for older versions if desugaring not available
        }
    } catch (e: Exception) {
        "" // Fallback on error
    }
}
