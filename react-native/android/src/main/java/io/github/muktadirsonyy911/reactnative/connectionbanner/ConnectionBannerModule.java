package io.github.muktadirsonyy911.reactnative.connectionbanner;

import android.app.Activity;
import android.os.Build;
import android.view.View;
import android.view.WindowInsets;

import androidx.annotation.NonNull;

import io.github.muktadirsonyy911.connectionbanner.core.AndroidConnectionMonitor;
import io.github.muktadirsonyy911.connectionbanner.core.BannerType;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionConfig;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor;
import com.facebook.react.bridge.Arguments;
import com.facebook.react.bridge.Promise;
import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.bridge.ReadableMap;
import com.facebook.react.bridge.UiThreadUtil;

/** Passes calls to the core's monitor, and its state back. */
public class ConnectionBannerModule extends NativeConnectionBannerSpec {
    public static final String NAME = "ConnectionBanner";

    private volatile ConnectionMonitor monitor;

    public ConnectionBannerModule(ReactApplicationContext context) {
        super(context);
    }

    @NonNull
    @Override
    public String getName() {
        return NAME;
    }

    @Override
    public void start(ReadableMap config) {
        stop();
        ConnectionMonitor monitor = AndroidConnectionMonitor.create(
                getReactApplicationContext(), ConnectionConfig.fromMap(config.toHashMap()));
        this.monitor = monitor;
        monitor.addListener(state -> emitOnState(Arguments.makeNativeMap(state.toMap())));
        monitor.start();
    }

    @Override
    public void checkNow() {
        if (monitor != null) monitor.checkNow();
    }

    @Override
    public void openSettings(String banner) {
        BannerType type = BannerType.of(banner);
        if (monitor != null && type != null) monitor.openSettings(type);
    }

    @Override
    public void dismissBanner() {
        if (monitor != null) monitor.dismissBanner();
    }

    @Override
    public void reportNetworkFailure() {
        if (monitor != null) monitor.reportNetworkFailure();
    }

    @Override
    public void reportServerAnswered(double tookMs) {
        if (monitor != null) monitor.reportServerAnswered((long) tookMs);
    }

    @Override
    public void getTopInset(Promise promise) {
        UiThreadUtil.runOnUiThread(() -> promise.resolve(topInset()));
    }

    /** What the status bar and notch cover of the content; 0 if it starts below them. */
    private double topInset() {
        Activity activity = getReactApplicationContext().getCurrentActivity();
        View content = activity == null ? null : activity.findViewById(android.R.id.content);
        WindowInsets insets = content == null ? null : content.getRootWindowInsets();
        if (insets == null) return 0;
        int bar = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
                ? insets.getInsets(WindowInsets.Type.statusBars()
                        | WindowInsets.Type.displayCutout()).top
                : insets.getSystemWindowInsetTop();
        int[] position = new int[2];
        content.getLocationInWindow(position);
        float density = activity.getResources().getDisplayMetrics().density;
        return Math.max(0, bar - position[1]) / density;
    }

    @Override
    public void getBottomInset(Promise promise) {
        UiThreadUtil.runOnUiThread(() -> promise.resolve(bottomInset(false)));
    }

    @Override
    public void getKeyboardInset(Promise promise) {
        UiThreadUtil.runOnUiThread(() -> promise.resolve(bottomInset(true)));
    }

    /** What the navigation bar, or the open keyboard, covers of the content's bottom. */
    private double bottomInset(boolean keyboard) {
        Activity activity = getReactApplicationContext().getCurrentActivity();
        View content = activity == null ? null : activity.findViewById(android.R.id.content);
        WindowInsets insets = content == null ? null : content.getRootWindowInsets();
        if (insets == null) return 0;
        int covered;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            covered = insets.getInsets(keyboard
                    ? WindowInsets.Type.ime()
                    : WindowInsets.Type.navigationBars()
                            | WindowInsets.Type.displayCutout()).bottom;
        } else {
            int all = insets.getSystemWindowInsetBottom();
            int bar = Math.min(all, insets.getStableInsetBottom());
            covered = keyboard ? (all > bar ? all : 0) : bar;
        }
        int[] position = new int[2];
        content.getLocationInWindow(position);
        int below = content.getRootView().getHeight() - position[1] - content.getHeight();
        float density = activity.getResources().getDisplayMetrics().density;
        return Math.max(0, covered - below) / density;
    }

    @Override
    public void invalidate() {
        stop();
        super.invalidate();
    }

    private void stop() {
        if (monitor != null) monitor.stop();
        monitor = null;
    }
}
