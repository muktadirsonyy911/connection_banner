/// Watches the connection and shows a banner when something is wrong with it.
library;

export 'src/banner.dart' show ConnectionBanner, ConnectionBannerBuilder;
export 'src/banner_style.dart' show BannerPosition, BannerStyle, BannerText;
export 'src/http_client.dart' show WatchedHttpClient;
export 'src/model.dart';
export 'src/monitor.dart' show ConnectionMonitor;
export 'src/retry_on_reconnect.dart' show RetryOnReconnect;
