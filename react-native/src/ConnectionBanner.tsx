import { useEffect, useRef, useState, type ReactNode } from 'react';
import {
  AccessibilityInfo,
  Animated,
  Dimensions,
  Image,
  Keyboard,
  Platform,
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
  hasSettings,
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
 * Watches the connection and slides a banner in over the app, at the top or the
 * bottom. Put it around the whole app. A React Native `Modal` is its own window, so it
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
  const { banner, checking } = useConnection();
  const atBottom = bannerStyle.position === 'bottom';
  const inset = useInset(atBottom);
  const keyboard = useKeyboard(atBottom);
  const lessMotion = useLessMotion();
  const offset = bannerStyle.bottomOffset ?? 0;
  // How far above the bottom of the screen the banner sits.
  const lift = atBottom ? Math.max(keyboard, offset > 0 ? offset + inset : 0) : 0;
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
    outputRange: [(height || 1000) * (atBottom ? 1 : -1), 0],
  });
  return (
    <View
      pointerEvents="box-none"
      style={[
        styles.slot,
        atBottom ? { bottom: lift } : styles.top,
        // Slides out from behind the app's bottom bar, not over it.
        lift > 0 && styles.clip,
      ]}
    >
      <Animated.View
        style={lessMotion ? { opacity: slide } : { transform: [{ translateY }] }}
        onLayout={(event) => setHeight(event.nativeEvent.layout.height)}
      >
        {renderBanner ? (
          renderBanner(shown)
        ) : (
          <Banner
            type={shown}
            checking={checking}
            topInset={atBottom ? 0 : inset}
            bottomInset={atBottom && lift === 0 ? inset : 0}
            bannerStyle={bannerStyle}
          />
        )}
      </Animated.View>
    </View>
  );
}

function Banner({
  type,
  checking,
  topInset,
  bottomInset,
  bannerStyle,
}: {
  type: BannerType;
  checking: boolean;
  topInset: number;
  bottomInset: number;
  bannerStyle: BannerStyle;
}) {
  const words = wordsFor(bannerStyle.language);
  const { title, message } = own(bannerStyle.texts, type) ?? words.texts[type];
  const settings = (bannerStyle.settingsButton ?? true) && hasSettings(type);
  const checkingText = bannerStyle.checkingLabel ?? words.checking;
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
          paddingBottom: bottomInset + 4,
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
        accessibilityLabel={`${title}. ${checking ? checkingText : message}`}
      >
        <Text style={[styles.title, bannerStyle.titleStyle]} numberOfLines={1}>
          {title}
        </Text>
        <View>
          <Text
            style={[
              styles.message,
              bannerStyle.messageStyle,
              checking && styles.hidden,
            ]}
            numberOfLines={2}
          >
            {message}
          </Text>
          {/* In the place of the message, at the same height, so nothing moves. */}
          {checking && (
            <Text
              style={[styles.message, bannerStyle.messageStyle, styles.over]}
              numberOfLines={1}
            >
              {checkingText}
            </Text>
          )}
        </View>
      </View>
      {(settings || canRetry) && (
        <Pressable
          accessibilityRole="button"
          onPress={
            settings
              ? () => ConnectionMonitor.openSettings(type)
              : ConnectionMonitor.checkNow
          }
          style={({ pressed }) => [
            styles.button,
            (pressed || (checking && !settings)) && styles.pressed,
          ]}
        >
          <Text
            style={[styles.title, bannerStyle.titleStyle]}
            numberOfLines={1}
            adjustsFontSizeToFit
          >
            {settings
              ? (bannerStyle.settingsLabel ?? words.settings)
              : (bannerStyle.retryLabel ?? words.retry)}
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

/** The phone's own setting for less motion: the banner fades in place then. */
function useLessMotion(): boolean {
  const [less, setLess] = useState(false);
  useEffect(() => {
    let current = true;
    AccessibilityInfo.isReduceMotionEnabled().then(
      (value) => current && setLess(value),
      () => {},
    );
    const change = AccessibilityInfo.addEventListener('reduceMotionChanged', setLess);
    return () => {
      current = false;
      change.remove();
    };
  }, []);
  return less;
}

/** The system's bar or notch over that edge of the content; asked again when the phone turns. */
function useInset(atBottom: boolean): number {
  const { width, height } = useWindowDimensions();
  const [inset, setInset] = useState(0);
  useEffect(() => {
    let current = true;
    (atBottom ? Native?.getBottomInset() : Native?.getTopInset())?.then(
      (value) => current && setInset(value),
      () => {},
    );
    return () => {
      current = false;
    };
  }, [atBottom, width, height]);
  return inset;
}

/** How much of the content's bottom the open keyboard covers. */
function useKeyboard(enabled: boolean): number {
  const [covered, setCovered] = useState(0);
  useEffect(() => {
    if (!enabled) return undefined;
    if (Platform.OS === 'ios') {
      const change = Keyboard.addListener('keyboardWillChangeFrame', (event) =>
        setCovered(
          Math.max(0, Dimensions.get('screen').height - event.endCoordinates.screenY),
        ),
      );
      return () => {
        change.remove();
        setCovered(0);
      };
    }
    // Android may make the window smaller instead, so ask what is still covered.
    let current = true;
    const ask = () => {
      Native?.getKeyboardInset().then(
        (value) => current && setCovered(value),
        () => {},
      );
    };
    ask();
    const show = Keyboard.addListener('keyboardDidShow', ask);
    const hide = Keyboard.addListener('keyboardDidHide', ask);
    return () => {
      current = false;
      show.remove();
      hide.remove();
      setCovered(0);
    };
  }, [enabled]);
  return covered;
}

const styles = StyleSheet.create({
  fill: { flex: 1 },
  slot: { position: 'absolute', left: 0, right: 0, elevation: 6, zIndex: 1000 },
  top: { top: 0 },
  clip: { overflow: 'hidden' },
  banner: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingStart: 16,
    paddingEnd: 4,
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
  button: {
    minHeight: 48,
    maxWidth: 120,
    paddingHorizontal: 12,
    justifyContent: 'center',
  },
  close: { width: 48, height: 48, alignItems: 'center', justifyContent: 'center' },
  pressed: { opacity: 0.5 },
  hidden: { opacity: 0 },
  over: { position: 'absolute', top: 0, start: 0, end: 0 },
});
