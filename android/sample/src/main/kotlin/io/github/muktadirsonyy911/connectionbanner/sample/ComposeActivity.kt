package io.github.muktadirsonyy911.connectionbanner.sample

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import io.github.muktadirsonyy911.connectionbanner.ConnectionBanner
import io.github.muktadirsonyy911.connectionbanner.compose.ConnectionBannerHost
import io.github.muktadirsonyy911.connectionbanner.compose.OnReconnect
import io.github.muktadirsonyy911.connectionbanner.compose.rememberConnectionState

/** Kotlin and Compose, with the Compose banner in place of the installed one. */
class ComposeActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ConnectionBanner.skip(this)
        setContent {
            ConnectionBannerHost(Modifier.fillMaxSize()) {
                val state by rememberConnectionState()
                var reloads by remember { mutableIntStateOf(0) }
                OnReconnect { reloads++ }
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    BasicText("${state.status.wireName}, reloaded $reloads times")
                }
            }
        }
    }
}
