package io.github.muktadirsonyy911.connectionbanner.sample;

import android.app.Application;

import io.github.muktadirsonyy911.connectionbanner.BannerStyle;
import io.github.muktadirsonyy911.connectionbanner.ConnectionBanner;
import io.github.muktadirsonyy911.connectionbanner.core.BannerType;
import io.github.muktadirsonyy911.connectionbanner.core.BannerTexts;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionConfig;

/** Set up from Java, with a few things changed. */
public class SampleApplication extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        ConnectionConfig config = new ConnectionConfig("https://example.com");
        config.setSlowAfterMs(2_000);

        BannerStyle style = new BannerStyle();
        style.setTexts(BannerTexts.english().set(
                BannerType.SERVER_UNREACHABLE,
                "Can't reach the sample server",
                "Please try again shortly."));
        style.getColors().offline = 0xFFB91C1C;

        ConnectionBanner.install(this, config, style);
    }
}
