import type { TextStyle } from 'react-native';
import type { BannerType } from './monitor';

export interface BannerText {
  title: string;
  message: string;
}

export interface BannerStyle {
  /** Language of the built-in words. "en", "bn", "hi", "ar" or "es". Default: the phone's. */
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

const HINDI: Words = {
  texts: {
    offline: {
      title: 'इंटरनेट कनेक्शन नहीं है',
      message: 'Wi-Fi या मोबाइल डेटा देखें। कनेक्शन अपने आप जुड़ जाएगा।',
    },
    mobile_no_internet: {
      title: 'मोबाइल डेटा में इंटरनेट नहीं',
      message: 'डेटा चालू है, पर इंटरनेट नहीं। बैलेंस या सिग्नल देखें।',
    },
    wifi_no_internet: {
      title: 'Wi-Fi में इंटरनेट नहीं',
      message: 'Wi-Fi जुड़ा है, पर इंटरनेट नहीं। राउटर या मोबाइल डेटा देखें।',
    },
    vpn_no_internet: {
      title: 'VPN में इंटरनेट नहीं',
      message: 'VPN जुड़ा है, पर इंटरनेट नहीं। VPN बंद करके देखें।',
    },
    app_blocked: {
      title: 'इस ऐप का डेटा बंद है',
      message: 'सेटिंग में डेटा चालू करें या Wi-Fi से जुड़ें।',
    },
    wrong_clock: {
      title: 'तारीख और समय देखें',
      message: 'फ़ोन का समय गलत लगता है। सेटिंग में ऑटोमैटिक करें।',
    },
    server_unreachable: {
      title: 'सर्वर से संपर्क नहीं हो रहा',
      message: 'आपका इंटरनेट चल रहा है। कुछ मिनट बाद फिर कोशिश करें।',
    },
    captive_portal: {
      title: 'Wi-Fi में साइन इन करें',
      message: 'ब्राउज़र से साइन इन करें या मोबाइल डेटा इस्तेमाल करें।',
    },
    slow: {
      title: 'धीमा कनेक्शन',
      message: 'कुछ चीज़ें लोड होने में ज़्यादा समय लग सकता है।',
    },
    back_online: {
      title: 'फिर से ऑनलाइन',
      message: 'आपका कनेक्शन वापस आ गया है।',
    },
  },
  retry: 'फिर कोशिश',
  settings: 'सेटिंग',
  checking: 'जाँच हो रही है…',
  dismiss: 'बंद करें',
};

const ARABIC: Words = {
  texts: {
    offline: {
      title: 'لا يوجد اتصال بالإنترنت',
      message: 'تحقق من Wi-Fi أو بيانات الجوال. سنعيد الاتصال تلقائيًا.',
    },
    mobile_no_internet: {
      title: 'بيانات الجوال بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من الرصيد أو الإشارة.',
    },
    wifi_no_internet: {
      title: 'شبكة Wi-Fi بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من الراوتر أو استخدم بيانات الجوال.',
    },
    vpn_no_internet: {
      title: 'اتصال VPN بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من VPN أو أوقفه.',
    },
    app_blocked: {
      title: 'البيانات متوقفة لهذا التطبيق',
      message: 'اسمح له باستخدام البيانات من الإعدادات، أو اتصل بشبكة Wi-Fi.',
    },
    wrong_clock: {
      title: 'تحقق من التاريخ والوقت',
      message: 'يبدو أن الوقت غير صحيح. اضبطه تلقائيًا من الإعدادات.',
    },
    server_unreachable: {
      title: 'تعذر الوصول إلى الخادم',
      message: 'الإنترنت لديك يعمل. حاول مرة أخرى بعد بضع دقائق.',
    },
    captive_portal: {
      title: 'يلزم تسجيل الدخول إلى Wi-Fi',
      message: 'سجّل الدخول من المتصفح، أو استخدم بيانات الجوال.',
    },
    slow: {
      title: 'الاتصال بطيء',
      message: 'قد يستغرق تحميل بعض المحتوى وقتًا أطول.',
    },
    back_online: {
      title: 'عاد الاتصال',
      message: 'تمت استعادة اتصالك بالإنترنت.',
    },
  },
  retry: 'أعد المحاولة',
  settings: 'الإعدادات',
  checking: 'جارٍ التحقق…',
  dismiss: 'إغلاق',
};

const SPANISH: Words = {
  texts: {
    offline: {
      title: 'Sin conexión a internet',
      message: 'Revisa el Wi-Fi o tus datos. Te reconectaremos.',
    },
    mobile_no_internet: {
      title: 'Datos sin internet',
      message: 'Conectado, sin internet. Revisa tu saldo o la señal.',
    },
    wifi_no_internet: {
      title: 'Wi-Fi sin internet',
      message: 'Conectado, sin internet. Revisa el router o usa tus datos.',
    },
    vpn_no_internet: {
      title: 'VPN sin internet',
      message: 'Conectado, sin internet. Revisa la VPN o apágala.',
    },
    app_blocked: {
      title: 'La app no tiene datos',
      message: 'Actívalos en Ajustes o conéctate a una red Wi-Fi.',
    },
    wrong_clock: {
      title: 'Revisa la fecha y la hora',
      message: 'La hora parece incorrecta. Ponla en automático en Ajustes.',
    },
    server_unreachable: {
      title: 'El servidor no responde',
      message: 'Tu internet funciona. Inténtalo en unos minutos.',
    },
    captive_portal: {
      title: 'Inicia sesión en el Wi-Fi',
      message: 'Hazlo desde el navegador o usa los datos móviles.',
    },
    slow: {
      title: 'Conexión lenta',
      message: 'Parte del contenido puede tardar más en cargar.',
    },
    back_online: {
      title: 'De nuevo en línea',
      message: 'Se ha restablecido tu conexión.',
    },
  },
  retry: 'Reintentar',
  settings: 'Ajustes',
  checking: 'Comprobando…',
  dismiss: 'Cerrar',
};

const BY_LANGUAGE: Record<string, Words> = {
  bn: BANGLA,
  hi: HINDI,
  ar: ARABIC,
  es: SPANISH,
};

const phoneLanguage = (): string => {
  try {
    return Intl.DateTimeFormat().resolvedOptions().locale;
  } catch {
    return 'en';
  }
};

export function wordsFor(language: string = phoneLanguage()): Words {
  return BY_LANGUAGE[language.toLowerCase().split(/[-_]/)[0] ?? ''] ?? ENGLISH;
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
