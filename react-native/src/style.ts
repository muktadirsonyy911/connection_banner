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
  dismissLabel?: string;
  /** Replaces the colours of some banners. Text and icons are white. */
  colors?: Partial<Record<BannerType, string>>;
  titleStyle?: TextStyle;
  messageStyle?: TextStyle;
  /** Whether the user may close the banner. Default true. */
  dismissible?: boolean;
}

interface Words {
  texts: Record<BannerType, BannerText>;
  retry: string;
  dismiss: string;
}

export const COLORS: Record<BannerType, string> = {
  offline: '#DC2626',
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
    server_unreachable: {
      title: "Can't reach the server",
      message:
        "Your internet works, but the server isn't answering. Please try again shortly.",
    },
    captive_portal: {
      title: 'Wi-Fi sign-in needed',
      message:
        'This Wi-Fi needs you to sign in. Open your browser to sign in, or switch to mobile data.',
    },
    slow: {
      title: 'Slow connection',
      message: 'Things may take longer to load.',
    },
    back_online: {
      title: 'Back online',
      message: "Refreshing what didn't load.",
    },
  },
  retry: 'Retry',
  dismiss: 'Dismiss',
};

const BANGLA: Words = {
  texts: {
    offline: {
      title: 'ইন্টারনেট সংযোগ নেই',
      message:
        'আপনার Wi-Fi বা মোবাইল ডেটা পরীক্ষা করুন। সংযোগ ফিরলে স্বয়ংক্রিয়ভাবে যুক্ত হবে।',
    },
    server_unreachable: {
      title: 'সার্ভারে পৌঁছানো যাচ্ছে না',
      message:
        'আপনার ইন্টারনেট চালু আছে, কিন্তু সার্ভার সাড়া দিচ্ছে না। কিছুক্ষণ পর আবার চেষ্টা করুন।',
    },
    captive_portal: {
      title: 'Wi-Fi-তে সাইন ইন প্রয়োজন',
      message:
        'এই Wi-Fi ব্যবহার করতে সাইন ইন করতে হবে। ব্রাউজার খুলে সাইন ইন করুন, অথবা মোবাইল ডেটা ব্যবহার করুন।',
    },
    slow: {
      title: 'ধীর সংযোগ',
      message: 'লোড হতে বেশি সময় লাগতে পারে।',
    },
    back_online: {
      title: 'আবার অনলাইনে',
      message: 'যা লোড হয়নি তা আবার লোড হচ্ছে।',
    },
  },
  retry: 'আবার চেষ্টা',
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
