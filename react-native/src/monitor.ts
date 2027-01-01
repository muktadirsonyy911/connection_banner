import { Platform } from 'react-native';
import Native from './NativeConnectionBanner';

/**
 * - `connected`: the server answers quickly.
 * - `slow`: the server answers, but slowly.
 * - `server_unreachable`: the internet works, but the app's server doesn't answer.
 * - `captive_portal`: joined to a Wi-Fi network that needs a sign-in page first.
 * - `disconnected`: no internet at all.
 */
export type ConnectionStatus =
  | 'connected'
  | 'slow'
  | 'server_unreachable'
  | 'captive_portal'
  | 'disconnected';

/**
 * - `offline`: joined to no network.
 * - `mobile_no_internet`: mobile data is on but leads nowhere: often no data left, or a weak signal.
 * - `wifi_no_internet`: joined to a Wi-Fi network that has no internet itself.
 * - `vpn_no_internet`: connected through a VPN that leads nowhere.
 * - `app_blocked`: the user or the system keeps this app off the network.
 * - `wrong_clock`: the phone's date or time is wrong, so no secure connection works.
 * - `back_online`: shows briefly after an outage the user could have noticed.
 */
export type BannerType =
  | 'offline'
  | 'mobile_no_internet'
  | 'wifi_no_internet'
  | 'vpn_no_internet'
  | 'app_blocked'
  | 'wrong_clock'
  | 'server_unreachable'
  | 'captive_portal'
  | 'slow'
  | 'back_online';

export interface ConnectionState {
  status: ConnectionStatus;
  /** The banner to show now, or null for none. */
  banner: BannerType | null;
  /** Goes up by one each time the app gets back online. */
  reconnectCount: number;
  /**
   * True while a check asked for with `checkNow` (the banner's "Retry") runs, as long
   * as the app is not online.
   */
  checking: boolean;
}

/** What to check and how often. The defaults suit most apps. Times in ms. */
export interface ConnectionConfig {
  /** Without it only the internet is checked, never `server_unreachable`. */
  serverUrl?: string;
  /** Must answer 204 when the internet works. */
  internetCheckUrl?: string;
  /**
   * Asked together with `internetCheckUrl`, for networks where one of the two is blocked. Must
   * answer 204 too. Null asks only the first.
   */
  secondCheckUrl?: string | null;
  /**
   * Some hotspots block https until the user signs in, which looks like "no internet". When the
   * https checks get no answer on Wi-Fi, this finds such a sign-in page: on Android by asking the
   * system, on iOS with the same addresses over plain http. That request is not encrypted; it
   * carries nothing about the app or the user. On by default.
   */
  signInPageCheck?: boolean;
  /** How long one step of a check (connect, or read) may take. */
  probeTimeoutMs?: number;
  connectedIntervalMs?: number;
  slowIntervalMs?: number;
  /** While the server stays down this grows, to at most 30 s. */
  problemIntervalMs?: number;
  /** A check slower than this means "slow"; one within `recoverWithinMs` ends it. */
  slowAfterMs?: number;
  recoverWithinMs?: number;
  /** "Slow" too when the median of the last API answers is above this. */
  apiSlowAfterMs?: number;
  showSlowBanner?: boolean;
  /**
   * Banners never to show, such as `back_online`. Each is hidden on its own, and
   * the status still tells what is wrong.
   */
  hiddenBanners?: BannerType[];
  backOnlineDurationMs?: number;
  minOutageForBackOnlineMs?: number;
}

let state: ConnectionState = {
  status: 'connected',
  banner: null,
  reconnectCount: 0,
  checking: false,
};
let started = false;
const listeners = new Set<() => void>();

/**
 * Whether this phone has a settings page that can fix it. An iPhone app can open
 * only its own page.
 */
export const hasSettings = (banner: BannerType): boolean =>
  Platform.OS === 'ios'
    ? banner === 'app_blocked'
    : banner === 'offline' ||
      banner === 'wifi_no_internet' ||
      banner === 'vpn_no_internet' ||
      banner === 'app_blocked' ||
      banner === 'wrong_clock' ||
      banner === 'captive_portal';

export const isOnline = (status: ConnectionStatus): boolean =>
  status === 'connected' || status === 'slow';

/** Watches the connection for the whole app. */
export const ConnectionMonitor = {
  getState: (): ConnectionState => state,

  subscribe(listener: () => void): () => void {
    listeners.add(listener);
    return () => {
      listeners.delete(listener);
    };
  },

  /** Starts watching. Later calls change nothing. The provider calls it. */
  start(config: ConnectionConfig): void {
    if (started || !Native) return;
    started = true;
    Native.onState((next) => {
      state = {
        status: next.status as ConnectionStatus,
        banner: (next.banner as BannerType | undefined) ?? null,
        reconnectCount: next.reconnectCount,
        checking: Boolean(next.checking), // iOS may send 1 for true.
      };
      listeners.forEach((listener) => listener());
    });
    // Undefined values don't cross to native.
    Native.start(JSON.parse(JSON.stringify(config)));
  },

  /** Checks the connection now (the banner's "Retry"). */
  checkNow: (): void => Native?.checkNow(),

  /**
   * Opens the phone's settings page that can fix `banner` (the banner's "Settings").
   * Does nothing if there is none: see `hasSettings`.
   */
  openSettings: (banner: BannerType): void => Native?.openSettings(banner),

  /** Hides the banner until the status changes. */
  dismissBanner: (): void => Native?.dismissBanner(),

  /** Tell it that an API call got no answer because of the network. */
  reportNetworkFailure: (): void => Native?.reportNetworkFailure(),

  /** Tell it that the server answered an API call, with any HTTP status. */
  reportServerAnswered: (tookMs: number): void =>
    Native?.reportServerAnswered(tookMs),
};
