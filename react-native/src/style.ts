import type { TextStyle } from 'react-native';
import type { BannerType } from './monitor';

export interface BannerText {
  title: string;
  message: string;
}

export interface BannerStyle {
  /** Language of the built-in words. Default: the phone's, "bn" or "en". */
  language?: string;
  /** Replaces the words of some banners. */
  texts?: Partial<Record<BannerType, BannerText>>;
  retryLabel?: string;
  settingsLabel?: string;
  /** In the place of the message while "Retry" checks. */
  checkingLabel?: string;
  dismissLabel?: string;
  /** Replaces the colours of some banners. Text and icons are white. */
  colors?: Partial<Record<BannerType, string>>;
  /** The title (one line) and the button: `fontFamily`, `fontSize`... */
  titleStyle?: TextStyle;
  /** The message (up to two lines). */
  messageStyle?: TextStyle;
  /** Whether the user may close the banner. Default true. */
  dismissible?: boolean;
  /**
   * Whether a banner that the phone's settings can fix has a "Settings" button, in
   * the place of "Retry". The connection is checked again when the user comes back.
   * Default true.
   */
  settingsButton?: boolean;
  /**
   * The edge of the screen the banner sits at. Default "top". At the bottom it
   * moves above the keyboard while that is open.
   */
  position?: 'top' | 'bottom';
  /**
   * Keeps a banner at the bottom above the app's own bottom bar: the height of
   * that bar, without the phone's navigation bar or home indicator. 49 for the
   * tab bar of React Navigation.
   */
  bottomOffset?: number;
}

interface Words {
  texts: Record<BannerType, BannerText>;
  retry: string;
  settings: string;
  checking: string;
  dismiss: string;
}

export const COLORS: Record<BannerType, string> = {
  offline: '#DC2626',
  mobile_no_internet: '#DC2626',
  wifi_no_internet: '#DC2626',
  vpn_no_internet: '#DC2626',
  app_blocked: '#DC2626',
  wrong_clock: '#DC2626',
  server_unreachable: '#C2410C',
  captive_portal: '#B45309',
  slow: '#A16207',
  back_online: '#15803D',
};

// The same words as spec/banner.json; a test compares them.
const ENGLISH: Words = {
  texts: {
    offline: {
      title: 'No internet connection',
      message: "Check your Wi-Fi or mobile data. We'll reconnect automatically.",
    },
    mobile_no_internet: {
      title: 'Mobile data has no internet',
      message:
        "Connected, but offline. Check your data balance or signal.",
    },
    wifi_no_internet: {
      title: 'Wi-Fi has no internet',
      message:
        "Connected, but offline. Check your router or use mobile data.",
    },
    vpn_no_internet: {
      title: 'VPN has no internet',
      message:
        "Connected, but offline. Check your VPN or turn it off.",
    },
    app_blocked: {
      title: 'Data is off for this app',
      message:
        'Allow it to use data in Settings, or connect to Wi-Fi.',
    },
    wrong_clock: {
      title: 'Check your date and time',
      message:
        "The clock seems wrong. Set it to automatic in Settings.",
    },
    server_unreachable: {
      title: "Can't reach the server",
      message:
        "Your internet is working. Please try again in a few minutes.",
    },
    captive_portal: {
      title: 'Wi-Fi sign-in needed',
      message:
        'Sign in from your browser, or switch to mobile data.',
    },
    slow: {
      title: 'Slow connection',
      message: 'Some content may take longer to load.',
    },
    back_online: {
      title: 'Back online',
      message: "Your connection has been restored.",
    },
  },
  retry: 'Retry',
  settings: 'Settings',
  checking: 'Checking…',
  dismiss: 'Dismiss',
};

const BANGLA: Words = {
  texts: {
    offline: {
      title: 'ইন্টারনেট সংযোগ নেই',
      message:
        'Wi-Fi বা মোবাইল ডেটা দেখুন। নিজে থেকেই আবার যুক্ত হবে।',
    },
    mobile_no_internet: {
      title: 'মোবাইল ডেটায় ইন্টারনেট নেই',
      message:
        'ডেটা চালু, কিন্তু ইন্টারনেট নেই। ব্যালেন্স বা সিগন্যাল দেখুন।',
    },
    wifi_no_internet: {
      title: 'Wi-Fi-তে ইন্টারনেট নেই',
      message:
        'Wi-Fi যুক্ত, কিন্তু ইন্টারনেট নেই। রাউটার বা মোবাইল ডেটা দেখুন।',
    },
    vpn_no_internet: {
      title: 'VPN-এ ইন্টারনেট নেই',
      message:
        'VPN যুক্ত, কিন্তু ইন্টারনেট নেই। VPN বন্ধ করে দেখুন।',
    },
    app_blocked: {
      title: 'এই অ্যাপের ডেটা বন্ধ',
      message:
        'Settings-এ অ্যাপের ডেটা চালু করুন, অথবা Wi-Fi নিন।',
    },
    wrong_clock: {
      title: 'তারিখ ও সময় দেখুন',
      message:
        'ফোনের সময় ভুল মনে হচ্ছে। Settings-এ স্বয়ংক্রিয় করুন।',
    },
    server_unreachable: {
      title: 'সার্ভারে পৌঁছানো যাচ্ছে না',
      message:
        'ইন্টারনেট আছে, সার্ভার সাড়া দিচ্ছে না। একটু পর চেষ্টা করুন।',
    },
    captive_portal: {
      title: 'Wi-Fi-তে সাইন ইন প্রয়োজন',
      message:
        'ব্রাউজারে সাইন ইন করুন, অথবা মোবাইল ডেটা ব্যবহার করুন।',
    },
    slow: {
      title: 'ধীর সংযোগ',
      message: 'কিছু তথ্য লোড হতে বেশি সময় লাগতে পারে।',
    },
    back_online: {
      title: 'আবার অনলাইনে',
      message: 'আপনার সংযোগ ফিরে এসেছে।',
    },
  },
  retry: 'আবার চেষ্টা',
  settings: 'সেটিংস',
  checking: 'দেখা হচ্ছে…',
  dismiss: 'বন্ধ করুন',
};

const phoneLanguage = (): string => {
  try {
    return Intl.DateTimeFormat().resolvedOptions().locale;
  } catch {
    return 'en';
  }
};

export function wordsFor(language: string = phoneLanguage()): Words {
  return language.toLowerCase().split(/[-_]/)[0] === 'bn' ? BANGLA : ENGLISH;
}

const NO_INTERNET: BannerType[] = [
  'mobile_no_internet',
  'wifi_no_internet',
  'vpn_no_internet',
  'app_blocked',
  'wrong_clock',
];

/** The app's own value for a banner; the one for `offline` serves every reason for no internet. */
export function own<T>(
  values: Partial<Record<BannerType, T>> | undefined,
  type: BannerType,
): T | undefined {
  return values?.[type] ?? (NO_INTERNET.includes(type) ? values?.offline : undefined);
}
