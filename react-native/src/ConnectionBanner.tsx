import { useEffect, useRef, useState, type ReactNode } from 'react';
import {
  Animated,
  Image,
  Pressable,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import Native from './NativeConnectionBanner';
import { useConnection } from './hooks';
import {
  ConnectionMonitor,
  type BannerType,
  type ConnectionConfig,
} from './monitor';
import { COLORS, own, wordsFor, type BannerStyle } from './style';

const ICONS = {
  offline: require('./icons/offline.png'),
  mobile_no_internet: require('./icons/mobile.png'),
  wifi_no_internet: require('./icons/wifi.png'),
  vpn_no_internet: require('./icons/vpn.png'),
  app_blocked: require('./icons/blocked.png'),
  wrong_clock: require('./icons/clock.png'),
  server_unreachable: require('./icons/server.png'),
  captive_portal: require('./icons/portal.png'),
  slow: require('./icons/slow.png'),
  back_online: require('./icons/online.png'),
};
const CLOSE = require('./icons/close.png');

export interface ConnectionBannerProviderProps {
  /** The app's API address. Read once, when the app starts. */
  serverUrl?: string;
  /** Other settings. Read once, when the app starts. */
  config?: ConnectionConfig;
  bannerStyle?: BannerStyle;
  /** Draws the app's own banner in place of the built-in one. */
  renderBanner?: (banner: BannerType) => ReactNode;
  children: ReactNode;
}

/**
 * Watches the connection and slides a banner in over the top of the app. Put
 * it around the whole app. A React Native `Modal` is its own window, so it
 * covers the banner.
 */
export function ConnectionBannerProvider({
  serverUrl,
  config,
  bannerStyle = {},
  renderBanner,
  children,
}: ConnectionBannerProviderProps) {
  useEffect(() => {
    ConnectionMonitor.start({ ...config, ...(serverUrl ? { serverUrl } : {}) });
    // Read once by design.
  }, []);

  return (
    <View style={styles.fill}>
      {children}
      <BannerSlot bannerStyle={bannerStyle} renderBanner={renderBanner} />
    </View>
  );
}

function BannerSlot({
  bannerStyle,
  renderBanner,
}: Pick<ConnectionBannerProviderProps, 'renderBanner'> & {
  bannerStyle: BannerStyle;
}) {
  const { banner } = useConnection();
  const topInset = useTopInset();
  // Kept while it slides out.
  const [shown, setShown] = useState<BannerType | null>(banner);
  const [height, setHeight] = useState(0);
  const slide = useRef(new Animated.Value(0)).current;

  if (banner && banner !== shown) setShown(banner);

  const measured = height > 0;
  useEffect(() => {
    if (!measured) return undefined;
    const animation = Animated.timing(slide, {
      toValue: banner ? 1 : 0,
      duration: 300,
      useNativeDriver: true,
    });
    animation.start(({ finished }) => {
      if (finished && !banner) {
        setShown(null);
        setHeight(0);
      }
    });
    return () => animation.stop();
  }, [banner, measured, slide]);

  if (!shown) return null;
  const translateY = slide.interpolate({
    inputRange: [0, 1],
    outputRange: [-(height || 1000), 0],
  });
  return (
    <Animated.View
      style={[styles.slot, { transform: [{ translateY }] }]}
      onLayout={(event) => setHeight(event.nativeEvent.layout.height)}
    >
      {renderBanner ? (
        renderBanner(shown)
      ) : (
        <Banner type={shown} topInset={topInset} bannerStyle={bannerStyle} />
      )}
    </Animated.View>
  );
}

function Banner({
  type,
  topInset,
  bannerStyle,
}: {
  type: BannerType;
  topInset: number;
  bannerStyle: BannerStyle;
}) {
  const words = wordsFor(bannerStyle.language);
  const { title, message } = own(bannerStyle.texts, type) ?? words.texts[type];
  const canRetry = type !== 'slow' && type !== 'back_online';
  const canDismiss =
    (bannerStyle.dismissible ?? true) && type !== 'back_online';
  return (
    <View
      style={[
        styles.banner,
        {
          backgroundColor: own(bannerStyle.colors, type) ?? COLORS[type],
          paddingTop: topInset + 4,
        },
      ]}
    >
      <View style={styles.iconCircle}>
        <Image source={ICONS[type]} style={styles.icon} />
      </View>
      <View
        style={styles.texts}
        accessible
        accessibilityRole="alert"
        accessibilityLiveRegion="polite"
        accessibilityLabel={`${title}. ${message}`}
      >
        <Text style={[styles.title, bannerStyle.titleStyle]} numberOfLines={1}>
          {title}
        </Text>
        <Text
          style={[styles.message, bannerStyle.messageStyle]}
          numberOfLines={2}
        >
          {message}
        </Text>
      </View>
      {canRetry && (
        <Pressable
          accessibilityRole="button"
          onPress={ConnectionMonitor.checkNow}
          style={({ pressed }) => [styles.retry, pressed && styles.pressed]}
        >
          <Text
            style={[styles.title, bannerStyle.titleStyle]}
            numberOfLines={1}
            adjustsFontSizeToFit
          >
            {bannerStyle.retryLabel ?? words.retry}
          </Text>
        </Pressable>
      )}
      {canDismiss && (
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={bannerStyle.dismissLabel ?? words.dismiss}
          onPress={ConnectionMonitor.dismissBanner}
          style={({ pressed }) => [styles.close, pressed && styles.pressed]}
        >
          <Image source={CLOSE} style={styles.icon} />
        </Pressable>
      )}
    </View>
  );
}

/** The status bar or notch over the content; asked again when the phone turns. */
function useTopInset(): number {
  const { width, height } = useWindowDimensions();
  const [inset, setInset] = useState(0);
  useEffect(() => {
    let current = true;
    Native?.getTopInset().then(
      (value) => current && setInset(value),
      () => {},
    );
    return () => {
      current = false;
    };
  }, [width, height]);
  return inset;
}

const styles = StyleSheet.create({
  fill: { flex: 1 },
  slot: { position: 'absolute', top: 0, left: 0, right: 0, elevation: 6, zIndex: 1000 },
  banner: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingStart: 16,
    paddingEnd: 4,
    paddingBottom: 4,
    minHeight: 56,
  },
  iconCircle: {
    padding: 7,
    borderRadius: 16,
    backgroundColor: 'rgba(255,255,255,0.2)',
  },
  icon: { width: 18, height: 18 },
  texts: { flex: 1, marginHorizontal: 12, marginVertical: 4 },
  title: { color: '#FFFFFF', fontSize: 14, fontWeight: '600' },
  message: { color: 'rgba(255,255,255,0.9)', fontSize: 12 },
  retry: {
    minHeight: 48,
    maxWidth: 120,
    paddingHorizontal: 12,
    justifyContent: 'center',
  },
  close: { width: 48, height: 48, alignItems: 'center', justifyContent: 'center' },
  pressed: { opacity: 0.5 },
});
