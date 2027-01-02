# Connection Banner

Tells your users why they are offline: no internet, a captive portal (Wi-Fi sign-in), a slow connection or a
server that is down. Loads failed screens again when the connection is back.
For Android (Kotlin and Java), iOS, Flutter and React Native. [বাংলা](README.bn.md)

<img src="docs/demo.gif" width="720" alt="An iPhone and an Android phone going through the ten banners, one after another">

Ten situations, each with its own message, and the same on iPhone and Android. [Watch as a video](docs/demo.mp4)

<sub>Recorded with the Flutter package on an iPhone simulator and an Android emulator. The demo app sets each state itself.</sub>

## Start

Install it, then add one line with the address of your own server:

| Platform | Install | The line |
|---|---|---|
| [Android](#android) | `io.github.muktadirsonyy911:connection-banner` | `ConnectionBanner.install(this, "https://api.example.com")` |
| [iOS](#ios) | Swift Package Manager, this repository ([Swift Package Index](https://swiftpackageindex.com/muktadirsonyy911/connection_banner)) | `.connectionBanner(serverURL: "https://api.example.com")` |
| [Flutter](#flutter) | `flutter pub add connection_banner` | `builder: ConnectionBanner.init(serverUrl: 'https://api.example.com')` |
| [React Native](#react-native) | `npm install react-native-connection-banner` | `<ConnectionBannerProvider serverUrl="https://api.example.com">` |

That's all: there are no permissions to add. Turn on airplane mode to see the banner. Everything
else below is optional.

## What it tells apart

<img src="docs/banners.png" width="390" alt="The ten banners: no connection, mobile data, Wi-Fi or VPN without internet, data off for the app, wrong clock, server unreachable, Wi-Fi sign-in, slow, back online">

<sub>As on Android. On an iPhone only "Data is off for this app" has "Settings"; the others have "Retry".</sub>

| Status | Banner | Meaning |
|---|---|---|
| `connected` | | The server answers quickly |
| `slow` | `slow` | The server answers, but slowly |
| `server_unreachable` | `server_unreachable` | The internet works, but your server doesn't answer |
| `captive_portal` | `captive_portal` | The Wi-Fi needs a sign-in page first |
| `disconnected` | `offline` | The phone has no network |
| `disconnected` | `mobile_no_internet` | Mobile data is on but has no internet: often no data left, or a weak signal |
| `disconnected` | `wifi_no_internet` | Wi-Fi is connected but has no internet |
| `disconnected` | `vpn_no_internet` | A VPN is on but has no internet |
| `disconnected` | `app_blocked` | The user or the system keeps this app off the network |
| `disconnected` | `wrong_clock` | The phone's date or time is wrong, so no secure connection works |

A phone can't tell an app how much data is left, so the mobile data banner asks the user to check it.

It checks your server with a light `HEAD` request: every 45 s while all is well, every 5 s during a
problem (slowly rarer, up to 30 s, while your server stays down), never in the background. If your
server doesn't answer, it asks Google's and Cloudflare's connectivity checks, to tell "server down"
from "no internet". The phone's own network events and your API calls make it react at once.

Give it an `https` address: without it, a Wi-Fi sign-in page can pass for your server. An error page
counts as an answer, except 502, 503 and 504: those come from a gateway whose server is down.

Some hotspots block `https` until the user signs in, which looks like "no internet". So if the `https`
checks get no answer on Wi-Fi, the package asks Android whether it found a sign-in page. On an iPhone it asks the same two
addresses once more over plain `http`. That request is not encrypted, and carries nothing about your app or
its user. It needs no change in `Info.plist`. To turn this off, set `signInPageCheck` to false in
`ConnectionConfig` (`ConnectionOptions` in Swift). (From version 1.2.0.)

## What it needs

| | At least | Tried with |
|---|---|---|
| Android | Android 7 (API 24) | up to API 37; Java, Kotlin and Compose |
| iOS | iOS 15 | up to iOS 27 |
| Flutter | 3.35 | 3.35 and the latest |
| React Native | 0.80, New Architecture | 0.80 and the latest |

## Android

```kotlin
implementation("io.github.muktadirsonyy911:connection-banner:1.2.1")
implementation("io.github.muktadirsonyy911:connection-banner-okhttp:1.2.1")  // optional
implementation("io.github.muktadirsonyy911:connection-banner-compose:1.2.1") // optional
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

Swift Package Manager: add `https://github.com/muktadirsonyy911/connection_banner`. iOS 15 and later. It is
on the [Swift Package Index](https://swiftpackageindex.com/muktadirsonyy911/connection_banner) too. With CocoaPods:

```ruby
pod 'ConnectionBanner', :git => 'https://github.com/muktadirsonyy911/connection_banner.git', :tag => '1.2.1'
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

## Payments and other writes

The package never sends your app's requests again by itself, neither a read nor a write. The add-ons for API calls
only watch them. After a reconnect it runs the code you gave to `onReconnect` (`OnReconnect`,
`RetryOnReconnect` or `useOnReconnect`), and nothing else.

- Give it code that loads a screen, not code that pays, orders or saves. Keep a "Pay" button's own retry out of it.
- A payment that timed out may still have gone through: perhaps only the answer was lost. Ask your server
  for its status before you offer "Pay again".
- Send an idempotency key with each payment, so that your server can ignore a repeat. Create it once, save it
  before the request goes out, and use the same key for every retry: with a new key it is a second payment.
- Your HTTP client may have retries of its own. Check its settings.

## Settings

Times, the slow limits and the check address are in `ConnectionConfig` (`ConnectionOptions` in
Swift). Words, colours and fonts are in `BannerStyle`. The built-in words are in
English, Bangla, Hindi, Arabic and Spanish, and follow the language of the phone or the app. For any other
language, set your own.

The title takes one line and the message up to two. To change their font and style:

| Platform | All the text | Title | Message |
|---|---|---|---|
| Android | `typeface` | `titleTextAppearance` | `messageTextAppearance` |
| Compose (`ConnectionBannerHost`) | `fontFamily` | `titleStyle` | `messageStyle` |
| iOS | | `titleFont` | `messageFont` |
| Flutter | `textStyle` | `titleStyle` | `messageStyle` |
| React Native (`bannerStyle`) | | `titleStyle` | `messageStyle` |

The position, the "Settings" button and `hiddenBanners` below need version 0.2.0.

The banner sits at the top. To move it to the bottom, set `position`. If the app has its own bottom
bar, set the bar's height too, without the phone's navigation bar or home indicator:

| Platform | Position | Height of the app's bar |
|---|---|---|
| Android | `BannerStyle.position = BannerPosition.BOTTOM` | `bottomOffsetDp = 80` |
| Compose (`ConnectionBannerHost`) | `position = BannerPosition.BOTTOM` | `bottomOffset = 80.dp` |
| iOS | `BannerStyle.position = .bottom` | `bottomOffset = 49` |
| Flutter | `BannerStyle(position: BannerPosition.bottom)` | `bottomOffset: 80` |
| React Native (`bannerStyle`) | `position: 'bottom'` | `bottomOffset: 49` |

At the bottom it moves above the keyboard while that is open.

If the phone's settings can fix the problem, the button says "Settings" in place of "Retry", and opens
the right page. The connection is checked again when the user comes back.

| Phone | Banners with "Settings" |
|---|---|
| Android | `offline`, `wifi_no_internet`, `vpn_no_internet`, `app_blocked`, `wrong_clock`, `captive_portal` |
| iPhone | `app_blocked`: iOS lets an app open only its own page |

For "Retry" everywhere, set `settingsButton` to false in `BannerStyle` (a parameter of
`ConnectionBannerHost` in Compose, `bannerStyle` in React Native). To open the page from your own
screen, call `openSettings` on the monitor (`ConnectionCenter` in Swift).

After a tap on "Retry" the banner says "Checking…" until the check ends. For your own banner, that is
`checking` in the state. (From version 1.0.0.)

To hide some banners, name them in `hiddenBanners`, next to the times:

| Platform | |
|---|---|
| Android | `ConnectionConfig(url).apply { hiddenBanners = setOf(BannerType.BACK_ONLINE) }` |
| iOS | `options.hiddenBanners = [.backOnline]` |
| Flutter | `ConnectionConfig(serverUrl: url, hiddenBanners: {BannerKind.backOnline})` |
| React Native (`config`) | `hiddenBanners: ['back_online']` |

The status still tells what is wrong.

If the user has turned animations down on the phone, the banner doesn't slide.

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

## Author

Created and maintained by [Muktadir Sony](https://muktadirsony.vercel.app).
