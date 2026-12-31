package io.github.muktadirsonyy911.connectionbanner.compose

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.tween
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.add
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.muktadirsonyy911.connectionbanner.BannerPosition
import io.github.muktadirsonyy911.connectionbanner.ConnectionBanner
import io.github.muktadirsonyy911.connectionbanner.closeIconRes
import io.github.muktadirsonyy911.connectionbanner.core.BannerColors
import io.github.muktadirsonyy911.connectionbanner.core.BannerTexts
import io.github.muktadirsonyy911.connectionbanner.core.BannerType
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionListener
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionState
import io.github.muktadirsonyy911.connectionbanner.iconRes

/** The connection, as Compose state. */
@Composable
public fun rememberConnectionState(
    monitor: ConnectionMonitor = ConnectionBanner.monitor,
): State<ConnectionState> {
    val state = remember(monitor) { mutableStateOf(monitor.state) }
    DisposableEffect(monitor) {
        val listener = ConnectionListener { state.value = it }
        monitor.addListener(listener)
        onDispose { monitor.removeListener(listener) }
    }
    return state
}

/** Runs [action] each time the app gets back online, to load again what failed. */
@Composable
public fun OnReconnect(
    monitor: ConnectionMonitor = ConnectionBanner.monitor,
    action: () -> Unit,
) {
    val state by rememberConnectionState(monitor)
    val latest by rememberUpdatedState(action)
    var seen by remember(monitor) { mutableIntStateOf(monitor.state.reconnectCount) }
    LaunchedEffect(state.reconnectCount) {
        if (state.reconnectCount != seen) {
            seen = state.reconnectCount
            latest()
        }
    }
}

/**
 * Shows the banner over [content]. For apps that start the monitor with
 * [ConnectionBanner.startMonitor]; with [ConnectionBanner.install] every activity has a banner
 * already, Compose ones too.
 *
 * [fontFamily] sets the font of all the text. [titleStyle] (also for the button) and [messageStyle]
 * are merged over the built-in look.
 *
 * With [settingsButton], a banner that the phone's settings can fix has a "Settings" button in the
 * place of "Retry". The connection is checked again when the user comes back.
 *
 * A banner at the bottom moves above the keyboard while that is open. [bottomOffset] keeps it above
 * the app's own bottom bar: the height of that bar, without the phone's navigation bar. 80.dp for a
 * Material 3 `NavigationBar`.
 */
@Composable
public fun ConnectionBannerHost(
    modifier: Modifier = Modifier,
    monitor: ConnectionMonitor = ConnectionBanner.monitor,
    texts: BannerTexts? = null,
    colors: BannerColors = remember { BannerColors() },
    fontFamily: FontFamily? = null,
    dismissible: Boolean = true,
    titleStyle: TextStyle = TextStyle.Default,
    messageStyle: TextStyle = TextStyle.Default,
    position: BannerPosition = BannerPosition.TOP,
    bottomOffset: Dp = 0.dp,
    settingsButton: Boolean = true,
    content: @Composable () -> Unit,
) {
    val state by rememberConnectionState(monitor)
    val language = LocalConfiguration.current.locales[0].language
    val words = texts ?: remember(language) { BannerTexts.forLanguage(language) }
    val atBottom = position == BannerPosition.BOTTOM
    val edge = if (atBottom) 1 else -1
    Box(modifier) {
        content()
        AnimatedContent(
            targetState = state.banner,
            modifier = if (atBottom) {
                Modifier.align(Alignment.BottomCenter)
                    .windowInsetsPadding(liftInsets(bottomOffset))
                    .clipToBounds()
            } else {
                Modifier.align(Alignment.TopCenter)
            },
            contentAlignment = if (atBottom) Alignment.BottomCenter else Alignment.TopCenter,
            transitionSpec = {
                slideInVertically(tween(300)) { it * edge } togetherWith
                    slideOutVertically(tween(300)) { it * edge }
            },
            label = "connection banner",
        ) { type ->
            if (type != null) {
                val settings = settingsButton && type.hasSettings
                Banner(
                    type = type,
                    atBottom = atBottom,
                    texts = words,
                    checking = state.checking,
                    color = Color(colors.of(type)),
                    titleStyle = TextStyle(
                        // By its own words, for Arabic in an app laid out left to right.
                        textDirection = TextDirection.Content,
                        color = Color.White,
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold,
                        fontFamily = fontFamily,
                    ).merge(titleStyle),
                    messageStyle = TextStyle(
                        textDirection = TextDirection.Content,
                        color = Color.White.copy(alpha = 0.9f),
                        fontSize = 12.sp,
                        fontFamily = fontFamily,
                    ).merge(messageStyle),
                    button = if (settings) words.settings else words.retry,
                    onButton = when {
                        settings -> ({ monitor.openSettings(type) })
                        type.canRetry -> monitor::checkNow
                        else -> null
                    },
                    onDismiss = if (dismissible && type != BannerType.BACK_ONLINE) {
                        monitor::dismissBanner
                    } else {
                        null
                    },
                )
            }
        }
    }
}

/** What a banner at the bottom stays above: the keyboard, and the app's bar if it has an offset. */
@Composable
private fun liftInsets(offset: Dp): WindowInsets {
    if (offset <= 0.dp) return WindowInsets.ime.only(WindowInsetsSides.Bottom)
    val bar = WindowInsets.navigationBars.union(WindowInsets.displayCutout)
        .add(WindowInsets(bottom = offset))
    return WindowInsets.ime.union(bar).only(WindowInsetsSides.Bottom)
}

@Composable
private fun Banner(
    type: BannerType,
    atBottom: Boolean,
    texts: BannerTexts,
    checking: Boolean,
    color: Color,
    titleStyle: TextStyle,
    messageStyle: TextStyle,
    button: String,
    onButton: (() -> Unit)?,
    onDismiss: (() -> Unit)?,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(color)
            // Taps must not reach the screen underneath.
            .clickable(remember { MutableInteractionSource() }, indication = null) {}
            .windowInsetsPadding(
                WindowInsets.safeDrawing.only(
                    WindowInsetsSides.Horizontal +
                        if (atBottom) WindowInsetsSides.Bottom else WindowInsetsSides.Top,
                ),
            )
            .padding(start = 16.dp, top = 4.dp, end = 4.dp, bottom = 4.dp)
            .semantics { liveRegion = LiveRegionMode.Polite },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Image(
            painterResource(type.iconRes),
            contentDescription = null,
            modifier = Modifier
                .background(Color.White.copy(alpha = 0.2f), CircleShape)
                .padding(7.dp)
                .size(18.dp),
        )
        Column(
            modifier = Modifier.weight(1f).padding(horizontal = 12.dp, vertical = 4.dp),
            verticalArrangement = Arrangement.Center,
        ) {
            BasicText(
                texts.title(type),
                style = titleStyle,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            // "Checking…" takes the place of the message, at the same height, so nothing moves.
            Box {
                BasicText(
                    texts.message(type),
                    modifier = if (checking) {
                        Modifier.alpha(0f).clearAndSetSemantics {}
                    } else {
                        Modifier
                    },
                    style = messageStyle,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                )
                if (checking) BasicText(texts.checking, style = messageStyle, maxLines = 1)
            }
        }
        if (onButton != null) {
            Box(
                Modifier
                    .clip(CircleShape)
                    .clickable(role = Role.Button, onClick = onButton)
                    .heightIn(min = 48.dp)
                    .padding(horizontal = 12.dp),
                contentAlignment = Alignment.Center,
            ) {
                BasicText(
                    button,
                    modifier = Modifier.alpha(if (checking && button == texts.retry) 0.5f else 1f),
                    style = titleStyle,
                    maxLines = 1,
                )
            }
        }
        if (onDismiss != null) {
            Image(
                painterResource(closeIconRes),
                contentDescription = null,
                modifier = Modifier
                    .clip(CircleShape)
                    .clickable(role = Role.Button, onClick = onDismiss)
                    .semantics { contentDescription = texts.dismiss }
                    .padding(15.dp)
                    .size(18.dp),
            )
        }
    }
}
