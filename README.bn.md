# Connection Banner

সংযোগে কী সমস্যা, ব্যবহারকারীকে তা জানায়। সংযোগ ফিরলে যে স্ক্রিন লোড হয়নি, সেটা আবার লোড করে।
Android (Kotlin ও Java), iOS, Flutter ও React Native-এর জন্য। [English](README.md)

## শুরু

Install করুন, তারপর নিজের সার্ভারের ঠিকানা দিয়ে এক লাইন লিখুন:

| Platform | Install | যে লাইন লিখবেন |
|---|---|---|
| [Android](#android) | `io.github.muktadirsonyy911:connection-banner` | `ConnectionBanner.install(this, "https://api.example.com")` |
| [iOS](#ios) | Swift Package Manager, এই repository | `.connectionBanner(serverURL: "https://api.example.com")` |
| [Flutter](#flutter) | `flutter pub add connection_banner` | `builder: ConnectionBanner.init(serverUrl: 'https://api.example.com')` |
| [React Native](#react-native) | `npm install react-native-connection-banner` | `<ConnectionBannerProvider serverUrl="https://api.example.com">` |

এতেই কাজ শেষ, আলাদা কোনো permission দিতে হয় না। Airplane mode চালু করলেই ব্যানার দেখবেন। নিচের বাকি সব ঐচ্ছিক।

## কোন অবস্থার কী মানে

| Status | মানে |
|---|---|
| `connected` | সার্ভার দ্রুত সাড়া দিচ্ছে |
| `slow` | সার্ভার সাড়া দিচ্ছে, কিন্তু ধীরে |
| `server_unreachable` | ইন্টারনেট আছে, কিন্তু আপনার সার্ভার সাড়া দিচ্ছে না |
| `captive_portal` | Wi-Fi-তে আগে সাইন ইন করতে হবে |
| `disconnected` | ইন্টারনেট নেই |

সব ঠিক থাকলে ৪৫ সেকেন্ড পরপর, সমস্যার সময় ৫ সেকেন্ড পরপর আপনার সার্ভারে ছোট একটা `HEAD` request
যায়। অ্যাপ background-এ থাকলে কিছু যায় না। সার্ভার সাড়া না দিলে Google-এর connectivity check দেখে বোঝা
হয় সার্ভার ডাউন, নাকি ইন্টারনেটই নেই। ফোনের network event আর আপনার API কলের ফল থেকেও সাথে সাথে বোঝা যায়।

## Android

```kotlin
implementation("io.github.muktadirsonyy911:connection-banner:0.1.0")
implementation("io.github.muktadirsonyy911:connection-banner-okhttp:0.1.0")  // ঐচ্ছিক
implementation("io.github.muktadirsonyy911:connection-banner-compose:0.1.0") // ঐচ্ছিক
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

Swift Package Manager-এ `https://github.com/muktadirsonyy911/connection_banner` যোগ করুন। iOS 15 থেকে চলে। CocoaPods হলে:

```ruby
pod 'ConnectionBanner', :git => 'https://github.com/muktadirsonyy911/connection_banner.git', :tag => '0.1.0'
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

## মনে রাখুন

- Interceptor শুধু সেই client-এ দিন, যেটা আপনার নিজের সার্ভারে কল করে। অন্য সাইট বন্ধ থাকলে তা আপনার
  সার্ভারের খবর নয়।
- সময় ও সীমা বদলাতে `ConnectionConfig` (Swift-এ `ConnectionOptions`), লেখা ও রং বদলাতে `BannerStyle`।
- শিরোনাম এক লাইনে আর বার্তা সর্বোচ্চ দুই লাইনে দেখায়। Font ও style বদলাতে Flutter-এ `textStyle`, `titleStyle`,
  `messageStyle`; React Native-এ `titleStyle`, `messageStyle`; iOS-এ `titleFont`, `messageFont`; Android-এ
  `typeface`, `titleTextAppearance`, `messageTextAppearance`।
- তৈরি লেখা বাংলা ও ইংরেজিতে আছে; ফোন বা অ্যাপের ভাষা অনুযায়ী বদলায়।
