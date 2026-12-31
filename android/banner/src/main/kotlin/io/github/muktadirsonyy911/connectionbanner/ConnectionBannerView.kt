package io.github.muktadirsonyy911.connectionbanner

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.text.TextUtils
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.accessibility.AccessibilityEvent
import android.view.animation.DecelerateInterpolator
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import io.github.muktadirsonyy911.connectionbanner.core.BannerTexts
import io.github.muktadirsonyy911.connectionbanner.core.BannerType
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionListener
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor

/**
 * The banner itself. [ConnectionBanner.install] adds it to every activity; place it in a layout
 * yourself only if you started the monitor with [ConnectionBanner.startMonitor].
 */
public class ConnectionBannerView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : FrameLayout(context, attrs) {
    public var style: BannerStyle = BannerStyle()
        set(value) {
            field = value
            requestApplyInsets()
        }

    /** What to show the state of; null shows nothing. */
    public var monitor: ConnectionMonitor? = null
        set(value) {
            if (isAttachedToWindow) field?.removeListener(listener)
            field = value
            if (isAttachedToWindow) value?.addListener(listener)
        }

    private val listener = ConnectionListener {
        checking = it.checking
        show(it.banner)
        fillMessage()
    }
    private var shown: BannerType? = null
    private var checking = false

    private val icon = ImageView(context).apply {
        setPadding(dp(7), dp(7), dp(7), dp(7))
        background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(0x33FFFFFF)
        }
    }
    private val title = label(14f, Color.WHITE, lines = 1)
    private val message = label(12f, 0xE6FFFFFF.toInt(), lines = 2)
    private val button = label(14f, Color.WHITE, lines = 1).apply {
        gravity = Gravity.CENTER
        minHeight = dp(48)
        setPadding(dp(12), 0, dp(12), 0)
        background = ripple()
    }
    private val close = ImageView(context).apply {
        setImageResource(closeIconRes)
        setPadding(dp(15), dp(15), dp(15), dp(15))
        background = ripple()
        setOnClickListener { monitor?.dismissBanner() }
    }
    private val row = LinearLayout(context).apply {
        gravity = Gravity.CENTER_VERTICAL
        setPaddingRelative(dp(16), dp(4), dp(4), dp(4))
        val texts = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            addView(title)
            addView(message)
        }
        addView(icon, LinearLayout.LayoutParams(dp(32), dp(32)))
        addView(
            texts,
            LinearLayout.LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(12)
                topMargin = dp(4)
                bottomMargin = dp(4)
            },
        )
        addView(button)
        addView(close, LinearLayout.LayoutParams(dp(48), dp(48)))
    }

    init {
        addView(row, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        elevation = dp(6).toFloat()
        isClickable = true // Taps must not reach the screen underneath.
        visibility = GONE
        accessibilityLiveRegion = ACCESSIBILITY_LIVE_REGION_POLITE
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        requestApplyInsets()
        monitor?.addListener(listener)
    }

    override fun onDetachedFromWindow() {
        monitor?.removeListener(listener)
        super.onDetachedFromWindow()
    }

    /** Keeps the words clear of the system's bars and any notch, with the colour behind them. */
    override fun onApplyWindowInsets(insets: WindowInsets): WindowInsets {
        val left: Int
        val top: Int
        val right: Int
        val bar: Int
        val keyboard: Int
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bars = insets.getInsets(
                WindowInsets.Type.statusBars() or WindowInsets.Type.displayCutout(),
            )
            left = bars.left
            top = bars.top
            right = bars.right
            bar = insets.getInsets(
                WindowInsets.Type.navigationBars() or WindowInsets.Type.displayCutout(),
            ).bottom
            keyboard = insets.getInsets(WindowInsets.Type.ime()).bottom
        } else {
            @Suppress("DEPRECATION")
            run {
                left = insets.systemWindowInsetLeft
                top = insets.systemWindowInsetTop
                right = insets.systemWindowInsetRight
                bar = minOf(insets.systemWindowInsetBottom, insets.stableInsetBottom)
                // The bottom inset covers the bar, or the keyboard while that is open.
                keyboard = if (insets.systemWindowInsetBottom > bar) {
                    insets.systemWindowInsetBottom
                } else {
                    0
                }
            }
        }
        if (atBottom) {
            val offset = dp(style.bottomOffsetDp)
            setLift(maxOf(keyboard, if (offset > 0) offset + bar else 0))
            setPadding(left, 0, right, if (lift > 0) 0 else bar)
        } else {
            setLift(0)
            setPadding(left, top, right, 0)
        }
        return insets
    }

    private val atBottom get() = style.position == BannerPosition.BOTTOM

    /** How far above the bottom of the screen the banner sits. */
    private var lift = 0

    private fun setLift(value: Int) {
        if (value == lift) return
        lift = value
        if (shown != null && visibility == VISIBLE) {
            animator?.cancel()
            moveTo(0f)
        }
    }

    /** Puts the banner [out] pixels past its edge. A lifted one slides behind the app's bar. */
    private fun moveTo(out: Float) {
        translationY = if (atBottom) out - lift else -out
        clipBounds = if (lift > 0 && out > 0) Rect(0, 0, width, height - out.toInt()) else null
    }

    private var animator: ValueAnimator? = null

    private fun slide(from: Float, to: Float) {
        animator = ValueAnimator.ofFloat(from, to).apply {
            duration = ANIMATION_MS
            interpolator = DecelerateInterpolator(2f)
            addUpdateListener { moveTo(it.animatedValue as Float) }
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    if (shown == null) visibility = GONE
                }
            })
            start()
        }
    }

    private fun show(type: BannerType?) {
        if (type == shown) return
        val wasShown = shown != null
        shown = type
        animator?.cancel()
        if (type == null) {
            slide(0f, height.toFloat())
            return
        }
        fill(type)
        if (wasShown) {
            moveTo(0f)
            return
        }
        visibility = INVISIBLE
        // Slides in once its height is known.
        post {
            if (shown == null) return@post
            visibility = VISIBLE
            moveTo(height.toFloat())
            slide(height.toFloat(), 0f)
        }
    }

    private fun fill(type: BannerType) {
        val texts = texts()
        setBackgroundColor(style.colors.of(type))
        icon.setImageResource(type.iconRes)
        title.text = texts.title(type)
        setLook(title, style.titleTextAppearance, Typeface.BOLD)
        setLook(message, style.messageTextAppearance, Typeface.NORMAL)
        val settings = hasSettings(type)
        button.text = if (settings) texts.settings else texts.retry
        button.setOnClickListener {
            if (settings) monitor?.openSettings(type) else monitor?.checkNow()
        }
        setLook(button, style.titleTextAppearance, Typeface.BOLD)
        button.visibility = if (settings || type.canRetry) VISIBLE else GONE
        close.contentDescription = texts.dismiss
        close.visibility =
            if (style.dismissible && type != BannerType.BACK_ONLINE) VISIBLE else GONE
        sendAccessibilityEvent(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED)
    }

    /** "Checking…" takes the place of the message, at the same height, so nothing moves. */
    private fun fillMessage() {
        val type = shown ?: return
        val words = if (checking) texts().checking else texts().message(type)
        message.minHeight = if (checking) message.height else 0
        if (message.text.toString() != words) message.text = words
        button.alpha = if (checking && !hasSettings(type)) 0.5f else 1f
    }

    private fun hasSettings(type: BannerType) = style.settingsButton && type.hasSettings

    private fun texts() = style.texts ?: BannerTexts.forLanguage(language())

    private fun language(): String = resources.configuration.locales[0].language

    private fun setLook(view: TextView, appearance: Int, weight: Int) {
        if (appearance != 0) view.setTextAppearance(appearance)
        if (appearance == 0 || style.typeface != null) view.setTypeface(style.typeface, weight)
    }

    private fun label(sizeSp: Float, color: Int, lines: Int) = TextView(context).apply {
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
        setTextColor(color)
        maxLines = lines
        ellipsize = TextUtils.TruncateAt.END
    }

    private fun ripple() = RippleDrawable(
        ColorStateList.valueOf(0x33FFFFFF),
        null,
        GradientDrawable().apply {
            cornerRadius = dp(24).toFloat()
            setColor(Color.WHITE)
        },
    )

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private companion object {
        const val ANIMATION_MS = 300L
    }
}
