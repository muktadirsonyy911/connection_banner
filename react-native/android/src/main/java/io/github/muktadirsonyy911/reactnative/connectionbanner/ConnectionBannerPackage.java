package io.github.muktadirsonyy911.reactnative.connectionbanner;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.facebook.react.BaseReactPackage;
import com.facebook.react.bridge.NativeModule;
import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.module.model.ReactModuleInfo;
import com.facebook.react.module.model.ReactModuleInfoProvider;

import java.util.Collections;

public class ConnectionBannerPackage extends BaseReactPackage {
    @Nullable
    @Override
    public NativeModule getModule(@NonNull String name, @NonNull ReactApplicationContext context) {
        return name.equals(ConnectionBannerModule.NAME)
                ? new ConnectionBannerModule(context)
                : null;
    }

    @NonNull
    @Override
    public ReactModuleInfoProvider getReactModuleInfoProvider() {
        return () -> Collections.singletonMap(
                ConnectionBannerModule.NAME,
                new ReactModuleInfo(
                        ConnectionBannerModule.NAME,
                        ConnectionBannerModule.class.getName(),
                        false, // canOverrideExistingModule
                        false, // needsEagerInit
                        false, // isCxxModule
                        true)); // isTurboModule
    }
}
