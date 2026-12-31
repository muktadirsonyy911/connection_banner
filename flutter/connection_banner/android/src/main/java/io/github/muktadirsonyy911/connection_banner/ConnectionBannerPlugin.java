package io.github.muktadirsonyy911.connection_banner;

import android.content.Context;

import androidx.annotation.NonNull;

import io.github.muktadirsonyy911.connectionbanner.core.AndroidConnectionMonitor;
import io.github.muktadirsonyy911.connectionbanner.core.BannerType;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionConfig;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor;

import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Passes calls to the core's monitor, and its state back. */
public class ConnectionBannerPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private Context context;
    private ConnectionMonitor monitor;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "connection_banner");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        stop();
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (call.method.equals("start")) {
            stop(); // A hot restart starts again.
            Map<String, Object> config = call.arguments();
            monitor = AndroidConnectionMonitor.create(context, ConnectionConfig.fromMap(config));
            monitor.addListener(state -> channel.invokeMethod("state", state.toMap()));
            monitor.start();
        } else if (monitor != null) {
            switch (call.method) {
                case "checkNow":
                    monitor.checkNow();
                    break;
                case "openSettings":
                    BannerType type = BannerType.of(call.arguments());
                    if (type != null) monitor.openSettings(type);
                    break;
                case "dismissBanner":
                    monitor.dismissBanner();
                    break;
                case "reportNetworkFailure":
                    monitor.reportNetworkFailure();
                    break;
                case "reportServerAnswered":
                    Number tookMs = call.arguments();
                    monitor.reportServerAnswered(tookMs.longValue());
                    break;
                default:
                    result.notImplemented();
                    return;
            }
        }
        result.success(null);
    }

    private void stop() {
        if (monitor != null) monitor.stop();
        monitor = null;
    }
}
