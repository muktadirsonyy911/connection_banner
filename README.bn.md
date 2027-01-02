# Connection Banner

ব্যবহারকারীকে জানায় কেন সে অফলাইন: ইন্টারনেট নেই, Wi-Fi-তে সাইন ইন বাকি (captive portal), সংযোগ ধীর, নাকি সার্ভার বন্ধ। সংযোগ ফিরলে যে স্ক্রিন লোড হয়নি, সেটা আবার লোড করে।
Android (Kotlin ও Java), iOS, Flutter ও React Native-এর জন্য। [English](README.md)

<img src="docs/demo.gif" width="720" alt="iPhone ও Android ফোনে একে একে দশটি ব্যানার">

দশ রকম অবস্থা, প্রতিটির আলাদা বার্তা, iPhone ও Android-এ একই। [ভিডিও দেখুন](docs/demo.mp4)

<sub>Flutter package দিয়ে iPhone simulator ও Android emulator-এ রেকর্ড করা। প্রতিটি অবস্থা demo অ্যাপ নিজে সেট করেছে।</sub>

## শুরু

Install করুন, তারপর নিজের সার্ভারের ঠিকানা দিয়ে এক লাইন লিখুন:

| Platform | Install | যে লাইন লিখবেন |
|---|---|---|
| [Android](#android) | `io.github.muktadirsonyy911:connection-banner` | `ConnectionBanner.install(this, "https://api.example.com")` |
| [iOS](#ios) | Swift Package Manager, এই repository ([Swift Package Index](https://swiftpackageindex.com/muktadirsonyy911/connection_banner)) | `.connectionBanner(serverURL: "https://api.example.com")` |
| [Flutter](#flutter) | `flutter pub add connection_banner` | `builder: ConnectionBanner.init(serverUrl: 'https://api.example.com')` |
| [React Native](#react-native) | `npm install react-native-connection-banner` | `<ConnectionBannerProvider serverUrl="https://api.example.com">` |

এতেই কাজ শেষ, আলাদা কোনো permission দিতে হয় না। Airplane mode চালু করলেই ব্যানার দেখবেন। নিচের বাকি সব ঐচ্ছিক।

## কোন অবস্থার কী মানে

<img src="docs/banners.png" width="390" alt="দশটি ব্যানার">

| Status | ব্যানার | মানে |
|---|---|---|
| `connected` | | সার্ভার দ্রুত সাড়া দিচ্ছে |
| `slow` | `slow` | সার্ভার সাড়া দিচ্ছে, কিন্তু ধীরে |
| `server_unreachable` | `server_unreachable` | ইন্টারনেট আছে, কিন্তু আপনার সার্ভার সাড়া দিচ্ছে না |
| `captive_portal` | `captive_portal` | Wi-Fi-তে আগে সাইন ইন করতে হবে |
| `disconnected` | `offline` | ফোনে কোনো নেটওয়ার্ক নেই |
| `disconnected` | `mobile_no_internet` | মোবাইল ডেটা চালু, কিন্তু ইন্টারনেট নেই: সাধারণত ডেটা শেষ, বা সিগন্যাল দুর্বল |
| `disconnected` | `wifi_no_internet` | Wi-Fi যুক্ত, কিন্তু ইন্টারনেট নেই |
| `disconnected` | `vpn_no_internet` | VPN চালু, কিন্তু ইন্টারনেট নেই |
| `disconnected` | `app_blocked` | এই অ্যাপের জন্য ডেটা বন্ধ করা আছে |
| `disconnected` | `wrong_clock` | ফোনের তারিখ বা সময় ভুল, তাই নিরাপদ সংযোগ হয় না |

কত MB বাকি আছে, ফোন তা অ্যাপকে জানায় না। তাই মোবাইল ডেটার ব্যানার ব্যবহারকারীকে ব্যালেন্স দেখতে বলে।

সব ঠিক থাকলে ৪৫ সেকেন্ড পরপর, সমস্যার সময় ৫ সেকেন্ড পরপর আপনার সার্ভারে ছোট একটা `HEAD` request
যায়। সার্ভার ডাউন থাকলে বিরতি ধীরে ধীরে বেড়ে ৩০ সেকেন্ড পর্যন্ত হয়। অ্যাপ background-এ থাকলে কিছু যায় না।
সার্ভার সাড়া না দিলে Google ও Cloudflare-এর connectivity check দেখে বোঝা হয় সার্ভার ডাউন, নাকি ইন্টারনেটই নেই। ফোনের network event আর আপনার API কলের ফল থেকেও সাথে সাথে বোঝা যায়।

কিছু হটস্পট সাইন ইন করার আগে `https` আটকে রাখে, তখন মনে হয় ইন্টারনেট নেই। তাই Wi-Fi-তে `https` চেকের কোনো উত্তর না এলে
Android-কে জিজ্ঞেস করা হয় সে সাইন-ইন পেজ পেয়েছে কি না, আর iPhone-এ একই দুই ঠিকানায় `http` দিয়ে আরেকবার দেখা হয়।
ওই request এনক্রিপ্টেড নয়, তবে তাতে অ্যাপ বা ব্যবহারকারীর কোনো তথ্য থাকে না। `Info.plist`-এ কিছু বদলাতে হয় না।
বন্ধ করতে `ConnectionConfig`-এ (Swift-এ `ConnectionOptions`) `signInPageCheck` false করুন। (version 1.2.0 থেকে।)

## কী লাগবে

Android 7 (API 24), iOS 15, Flutter 3.35, React Native 0.80 (New Architecture), অথবা এর পরের যেকোনো version।

## Android

```kotlin
implementation("io.github.muktadirsonyy911:connection-banner:1.2.1")
implementation("io.github.muktadirsonyy911:connection-banner-okhttp:1.2.1")  // ঐচ্ছিক
implementation("io.github.muktadirsonyy911:connection-banner-compose:1.2.1") // ঐচ্ছিক
```

`Application.onCreate`-এ এক লাইন লিখলেই সব activity-তে ব্যানার আসবে। Kotlin আর Java-তে প্রায় একই:

```kotlin
ConnectionBanner.install(this, "https://api.example.com")
```

API কলের ফল জানাতে:

```kotlin
OkHttpClient.Builder().addInterceptor(ConnectionInterceptor(ConnectionBanner.monitor))
```

Compose-এ `rememberConnectionState()` থেকে অবস্থা পাবেন, আর `OnReconnect { reload() }` আবার লোড করবে।

## iOS

Swift Package Manager-এ `https://github.com/muktadirsonyy911/connection_banner` যোগ করুন। iOS 15 থেকে চলে।
[Swift Package Index](https://swiftpackageindex.com/muktadirsonyy911/connection_banner)-এও আছে। CocoaPods হলে:

```ruby
pod 'ConnectionBanner', :git => 'https://github.com/muktadirsonyy911/connection_banner.git', :tag => '1.2.1'
```

```swift
ContentView()
    .connectionBanner(serverURL: "https://api.example.com")
```

UIKit হলে, বা sheet-এর উপরেও ব্যানার দেখাতে চাইলে:

```swift
ConnectionCenter.shared.start(serverURL: "https://api.example.com")
ConnectionCenter.shared.showOverlay()
```

## Flutter

`flutter pub add connection_banner`, আর Dio ব্যবহার করলে `connection_banner_dio`।

```dart
MaterialApp(
  builder: ConnectionBanner.init(serverUrl: 'https://api.example.com'),
)

dio.interceptors.add(ConnectionInterceptor()); // package connection_banner_dio
RetryOnReconnect(onRetry: reload, child: ErrorView());
```

Web-এ browser উত্তরের status লুকিয়ে রাখে, তাই Wi-Fi সাইন ইন পেজ "ইন্টারনেট নেই" হিসেবে দেখায়।

## React Native

`npm install react-native-connection-banner`। React Native 0.80 বা তার পরের version, New Architecture সহ।

```tsx
<ConnectionBannerProvider serverUrl="https://api.example.com">
  <App />
</ConnectionBannerProvider>

const { status, isOnline, checkNow } = useConnection();
useOnReconnect(reload);
const api = watchFetch(); // fetch-এর বদলে
watchAxios(axiosInstance);
```

## পেমেন্ট ও অন্য write

প্যাকেজটি নিজে থেকে কোনো request আবার পাঠায় না, read-ও না, write-ও না। API কলের interceptor শুধু দেখে। সংযোগ
ফিরলে শুধু সেই কোড চলে, যা আপনি `onReconnect`-এ (`OnReconnect`, `RetryOnReconnect` বা `useOnReconnect`) দিয়েছেন।

- সেখানে স্ক্রিন লোড করার কোড দিন; টাকা দেওয়া, অর্ডার বা সেভ করার কোড নয়।
- Timeout হওয়া পেমেন্টও সফল হয়ে থাকতে পারে, কারণ হয়তো শুধু উত্তরটা হারিয়েছে। "আবার পেমেন্ট করুন" দেখানোর আগে
  সার্ভার থেকে অবস্থা জেনে নিন।
- প্রতিটি পেমেন্টের সঙ্গে idempotency key পাঠান, যাতে একই পেমেন্ট আবার এলে সার্ভার বাদ দিতে পারে। Key একবারই তৈরি করুন,
  request পাঠানোর আগে সেভ করুন, আর আবার চেষ্টা করলে একই key দিন: নতুন key দিলে সেটা দ্বিতীয় পেমেন্ট হয়ে যায়।
- আপনার HTTP client নিজে থেকে আবার চেষ্টা করতে পারে। তার settings দেখে নিন।

## মনে রাখুন

- সার্ভারের ঠিকানা `https` দিন, নইলে Wi-Fi-র সাইন ইন পেজকে আপনার সার্ভার মনে হতে পারে।
- 502, 503 ও 504 মানে সার্ভার ডাউন; অন্য error পেজকে সার্ভারের উত্তর ধরা হয়।
- Interceptor শুধু সেই client-এ দিন, যেটা আপনার নিজের সার্ভারে কল করে। অন্য সাইট বন্ধ থাকলে তা আপনার
  সার্ভারের খবর নয়।
- সময় ও সীমা বদলাতে `ConnectionConfig` (Swift-এ `ConnectionOptions`), লেখা ও রং বদলাতে `BannerStyle`।
- শিরোনাম এক লাইনে আর বার্তা সর্বোচ্চ দুই লাইনে দেখায়। Font ও style বদলাতে Flutter-এ `textStyle`, `titleStyle`,
  `messageStyle`; React Native-এ `titleStyle`, `messageStyle`; iOS-এ `titleFont`, `messageFont`; Android-এ
  `typeface`, `titleTextAppearance`, `messageTextAppearance`।
- ব্যানার থাকে উপরে। নিচে নিতে `position`-এ `bottom` দিন: Flutter ও iOS-এ `BannerStyle`-এ, React Native-এ
  `bannerStyle`-এ, Compose-এ `ConnectionBannerHost`-এ, Android-এ `BannerStyle`-এ `BannerPosition.BOTTOM`। অ্যাপের নিচে মেনু থাকলে
  তার উচ্চতা `bottomOffset`-এ দিন (Android-এ `bottomOffsetDp`), তাহলে ব্যানার মেনুর উপরে বসবে। Keyboard খুললে ব্যানার তার উপরে ওঠে।
- যে সমস্যা ফোনের Settings থেকে ঠিক করা যায়, সেখানে "আবার চেষ্টা"-র বদলে "সেটিংস" বোতাম থাকে, আর চাপলে ঠিক পাতাটা
  খোলে। iPhone-এ এটা শুধু "এই অ্যাপের ডেটা বন্ধ" ব্যানারে, কারণ iOS অ্যাপকে অন্য পাতা খুলতে দেয় না। না চাইলে
  `settingsButton`-এ `false` দিন।
- "আবার চেষ্টা" চাপলে চেক শেষ না হওয়া পর্যন্ত ব্যানারে "দেখা হচ্ছে…" লেখা থাকে (1.0.0 থেকে)।
- কোনো ব্যানার না চাইলে তার নাম `ConnectionConfig`-এর `hiddenBanners`-এ দিন (Swift-এ `ConnectionOptions`)।
- ফোনে animation কমানো থাকলে ব্যানার পিছলে আসে না।
- তৈরি লেখা বাংলা, ইংরেজি, হিন্দি, আরবি ও স্প্যানিশে আছে; ফোন বা অ্যাপের ভাষা অনুযায়ী বদলায়।

## নির্মাতা

তৈরি ও রক্ষণাবেক্ষণ করেন [Muktadir Sony](https://muktadirsony.vercel.app)।
