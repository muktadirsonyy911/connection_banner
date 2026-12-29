# Connection Banner

Tells the user what is wrong with the connection, and loads failed screens again when it is back.
For Android (Kotlin and Java), iOS, Flutter and React Native. [বাংলা](README.bn.md)

## Start

Install it, then add one line with the address of your own server:

| Platform | Install | The line |
|---|---|---|
| [Android](#android) | `io.github.muktadirsonyy911:connection-banner` | `ConnectionBanner.install(this, "https://api.example.com")` |
| [iOS](#ios) | Swift Package Manager, this repository | `.connectionBanner(serverURL: "https://api.example.com")` |
| [Flutter](#flutter) | `flutter pub add connection_banner` | `builder: ConnectionBanner.init(serverUrl: 'https://api.example.com')` |
| [React Native](#react-native) | `npm install react-native-connection-banner` | `<ConnectionBannerProvider serverUrl="https://api.example.com">` |

That's all: there are no permissions to add. Turn on airplane mode to see the banner. Everything
else below is optional.

## What it tells apart

| Status | Meaning |
|---|---|
| `connected` | The server answers quickly |
| `slow` | The server answers, but slowly |
| `server_unreachable` | The internet works, but your server doesn't answer |
| `captive_portal` | The Wi-Fi needs a sign-in page first |
| `disconnected` | No internet |

It checks your server with a light `HEAD` request: every 45 s while all is well, every 5 s during a
problem, never in the background. If your server doesn't answer, it asks Google's connectivity
check, to tell "server down" from "no internet". The phone's own network events and your API calls
make it react at once.

## Android

```kotlin
implementation("io.github.muktadirsonyy911:connection-banner:0.1.0")
implementation("io.github.muktadirsonyy911:connection-banner-okhttp:0.1.0")  // optional
implementation("io.github.muktadirsonyy911:connection-banner-compose:0.1.0") // optional
```

One line shows the banner in every activity, with Views or Compose:

```kotlin
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        ConnectionBanner.install(this, "https://api.example.com")
    }
}
```

```java
ConnectionBanner.install(this, "https://api.example.com"); // Java: the same
```

Let it learn from your API calls:

```kotlin
OkHttpClient.Builder().addInterceptor(ConnectionInterceptor(ConnectionBanner.monitor))
```

In Compose, `rememberConnectionState()` gives the state and `OnReconnect { reload() }` loads again.
To draw the banner with Compose, start with `ConnectionBanner.startMonitor(...)` and wrap the app in
`ConnectionBannerHost { }`. `ConnectionBanner.skip(activity)` keeps it off one activity.

## iOS

Swift Package Manager: add `https://github.com/muktadirsonyy911/connection_banner`. iOS 15 and later. With CocoaPods:

```ruby
pod 'ConnectionBanner', :git => 'https://github.com/muktadirsonyy911/connection_banner.git', :tag => '0.1.1'
```

```swift
ContentView()
    .connectionBanner(serverURL: "https://api.example.com")

OrdersView()
    .onReconnect { reload() }
```

UIKit, or to stay above sheets:

```swift
ConnectionCenter.shared.start(serverURL: "https://api.example.com")
ConnectionCenter.shared.showOverlay()
```

API calls: `try await URLSession.shared.watchedData(for: request)`, or
`ConnectionCenter.shared.report(error)` in your own client.

## Flutter

`flutter pub add connection_banner`, and `connection_banner_dio` if you use Dio.

```dart
MaterialApp(
  builder: ConnectionBanner.init(serverUrl: 'https://api.example.com'),
)
```

If the app has a `builder` already, pass it: `ConnectionBanner.init(..., builder: yours)`.

```dart
dio.interceptors.add(ConnectionInterceptor()); // package connection_banner_dio
final client = WatchedHttpClient();            // package http

RetryOnReconnect(onRetry: reload, child: ErrorView());
```

`ConnectionMonitor.instance` is a `ValueListenable<ConnectionInfo>`. On the web the browser hides
the answer's status, so a Wi-Fi sign-in page shows as "no internet". On desktop the status stays
`connected`.

## React Native

`npm install react-native-connection-banner`. React Native 0.80 or later, with the New Architecture.

```tsx
<ConnectionBannerProvider serverUrl="https://api.example.com">
  <App />
</ConnectionBannerProvider>
```

```tsx
const { status, isOnline, checkNow } = useConnection();
useOnReconnect(reload);

const api = watchFetch();   // use it in place of fetch
watchAxios(axiosInstance);
```

A React Native `Modal` covers the banner.

## Settings

Times, the slow limits and the check address are in `ConnectionConfig` (`ConnectionOptions` in
Swift). Words, colours and fonts are in `BannerStyle`. The built-in words are Bangla and English.

The title takes one line and the message up to two. To change their font and style:

| Platform | All the text | Title | Message |
|---|---|---|---|
| Android | `typeface` | `titleTextAppearance` | `messageTextAppearance` |
| Compose (`ConnectionBannerHost`) | `fontFamily` | `titleStyle` | `messageStyle` |
| iOS | | `titleFont` | `messageFont` |
| Flutter | `textStyle` | `titleStyle` | `messageStyle` |
| React Native (`bannerStyle`) | | `titleStyle` | `messageStyle` |

**Give the interceptors only to clients that call your own server.** Another site being down says
nothing about yours.

## This repository

| Folder | What |
|---|---|
| `spec/` | How it must behave: every engine runs `scenarios.json` |
| `core/` | The detection, in Kotlin Multiplatform |
| `android/` | Banner, OkHttp, Compose, and a sample app |
| `ios/` | The Swift package |
| `flutter/` | The plugin (with a Dart engine for the web) and the Dio adapter |
| `react-native/` | The npm package |

After a change in `core/`, run `scripts/sync-binaries.sh`. To change behaviour, change
`spec/scenarios.json` first, then the Kotlin and the Dart engine. See also
[RELEASING.md](RELEASING.md).
