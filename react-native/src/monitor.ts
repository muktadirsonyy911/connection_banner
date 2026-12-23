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

/** `back_online` shows briefly after an outage the user could have noticed. */
export type BannerType =
  | 'offline'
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
}

/** What to check and how often. The defaults suit most apps. Times in ms. */
export interface ConnectionConfig {
  /** Without it only the internet is checked, never `server_unreachable`. */
  serverUrl?: string;
  /** Must answer 204 when the internet works. */
  internetCheckUrl?: string;
  /** How long one step of a check (connect, or read) may take. */
  probeTimeoutMs?: number;
  connectedIntervalMs?: number;
  slowIntervalMs?: number;
  problemIntervalMs?: number;
  /** A check slower than this means "slow"; one within `recoverWithinMs` ends it. */
  slowAfterMs?: number;
  recoverWithinMs?: number;
  /** "Slow" too when the median of the last API answers is above this. */
  apiSlowAfterMs?: number;
  showSlowBanner?: boolean;
  backOnlineDurationMs?: number;
  minOutageForBackOnlineMs?: number;
}

let state: ConnectionState = {
  status: 'connected',
  banner: null,
  reconnectCount: 0,
};
let started = false;
const listeners = new Set<() => void>();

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
      };
      listeners.forEach((listener) => listener());
    });
    // Undefined values don't cross to native.
    Native.start(JSON.parse(JSON.stringify(config)));
  },

  /** Checks the connection now (the banner's "Retry"). */
  checkNow: (): void => Native?.checkNow(),

  /** Hides the banner until the status changes. */
  dismissBanner: (): void => Native?.dismissBanner(),

  /** Tell it that an API call got no answer because of the network. */
  reportNetworkFailure: (): void => Native?.reportNetworkFailure(),

  /** Tell it that the server answered an API call, with any HTTP status. */
  reportServerAnswered: (tookMs: number): void =>
    Native?.reportServerAnswered(tookMs),
};
