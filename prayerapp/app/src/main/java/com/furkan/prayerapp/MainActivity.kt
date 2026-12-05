package com.furkan.prayerapp

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccessTime
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.furkan.prayerapp.data.SettingsPrefs
import com.furkan.prayerapp.ui.screens.PrayerTimesScreen
import com.furkan.prayerapp.ui.screens.QiblaScreen
import com.furkan.prayerapp.ui.screens.SettingsScreen
import com.furkan.prayerapp.ui.screens.TasbihScreen
import com.furkan.prayerapp.ui.theme.PrayerAppTheme
import com.furkan.prayerapp.notifications.NotificationHelper
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

class MainActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val settingsFlow = remember { SettingsPrefs.observe(this) }
            val settings by settingsFlow.collectAsState(initial = com.furkan.prayerapp.data.Settings())

            PrayerAppTheme(
                darkTheme = settings.darkMode,
                uiScale = settings.uiScale
            ) {
                MainScreen()
            }
        }
        
        // Bildirim kanallarını ilk açılışta oluştur
        CoroutineScope(Dispatchers.IO).launch {
            val settings = SettingsPrefs.observe(this@MainActivity).first()
            NotificationHelper.recreateAllChannels(this@MainActivity, settings)
        }
    }
}

@Composable
private fun MainScreen() {
    val navController = rememberNavController()
    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = backStackEntry?.destination?.route

    Scaffold(
        bottomBar = {
            NavigationBar(
                containerColor = androidx.compose.ui.graphics.Color(0xFF004D40), // Deep Teal
                contentColor = androidx.compose.ui.graphics.Color.White
            ) {
                NavigationBarItem(
                    icon = { Icon(Icons.Filled.AccessTime, null) },
                    label = { Text(stringResource(R.string.prayer_times)) },
                    selected = currentRoute == "prayer_times",
                    onClick = {
                        navController.navigate("prayer_times") {
                            popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                            launchSingleTop = true
                            restoreState = true
                        }
                    },
                    colors = androidx.compose.material3.NavigationBarItemDefaults.colors(
                        selectedIconColor = androidx.compose.ui.graphics.Color(0xFF004D40),
                        selectedTextColor = androidx.compose.ui.graphics.Color(0xFFFFD700), // Gold
                        indicatorColor = androidx.compose.ui.graphics.Color(0xFFFFD700), // Gold
                        unselectedIconColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f),
                        unselectedTextColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f)
                    )
                )
                NavigationBarItem(
                    icon = { Icon(Icons.Filled.Explore, null) },
                    label = { Text(stringResource(R.string.qibla)) },
                    selected = currentRoute == "qibla",
                    onClick = {
                        navController.navigate("qibla") {
                            popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                            launchSingleTop = true
                            restoreState = true
                        }
                    },
                    colors = androidx.compose.material3.NavigationBarItemDefaults.colors(
                        selectedIconColor = androidx.compose.ui.graphics.Color(0xFF004D40),
                        selectedTextColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        indicatorColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        unselectedIconColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f),
                        unselectedTextColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f)
                    )
                )
                NavigationBarItem(
                    icon = { Icon(Icons.Filled.GridView, null) },
                    label = { Text(stringResource(R.string.tasbih)) },
                    selected = currentRoute == "tasbih",
                    onClick = {
                        navController.navigate("tasbih") {
                            popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                            launchSingleTop = true
                            restoreState = true
                        }
                    },
                    colors = androidx.compose.material3.NavigationBarItemDefaults.colors(
                        selectedIconColor = androidx.compose.ui.graphics.Color(0xFF004D40),
                        selectedTextColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        indicatorColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        unselectedIconColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f),
                        unselectedTextColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f)
                    )
                )
                NavigationBarItem(
                    icon = { Icon(Icons.Filled.Settings, null) },
                    label = { Text(stringResource(R.string.settings)) },
                    selected = currentRoute == "settings",
                    onClick = {
                        navController.navigate("settings") {
                            popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                            launchSingleTop = true
                            restoreState = true
                        }
                    },
                    colors = androidx.compose.material3.NavigationBarItemDefaults.colors(
                        selectedIconColor = androidx.compose.ui.graphics.Color(0xFF004D40),
                        selectedTextColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        indicatorColor = androidx.compose.ui.graphics.Color(0xFFFFD700),
                        unselectedIconColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f),
                        unselectedTextColor = androidx.compose.ui.graphics.Color.White.copy(alpha = 0.7f)
                    )
                )
            }
        }
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = "prayer_times",
            modifier = Modifier.padding(innerPadding)
        ) {
            composable("prayer_times") { PrayerTimesScreen() }
            composable("qibla") { QiblaScreen() }
            composable("tasbih") { TasbihScreen() }
            composable("settings") { SettingsScreen() }
        }
    }
}
