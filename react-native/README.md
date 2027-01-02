# react-native-connection-banner

Tells your users why they are offline: no internet, a captive portal (Wi-Fi sign-in), a slow connection or a
server that is down. Loads failed screens again when the connection is back.

<img src="https://raw.githubusercontent.com/muktadirsonyy911/connection_banner/main/docs/demo.gif" width="720" alt="An iPhone and an Android phone going through the ten banners, one after another">

Ten situations, each with its own message, and the same on iPhone and Android. [Watch as a video](https://github.com/muktadirsonyy911/connection_banner/blob/main/docs/demo.mp4)

<sub>Recorded with the Flutter package on an iPhone simulator and an Android emulator. The demo app sets each state itself.</sub>

## Start

React Native 0.80 or later, with the New Architecture. Android 7 and iOS 15 or later.

```bash
npm install react-native-connection-banner
cd ios && pod install
```

Put the provider around your app, with the address of your own server:

```tsx
import { ConnectionBannerProvider } from 'react-native-connection-banner';

export default function Root() {
  return (
    <ConnectionBannerProvider serverUrl="https://api.example.com">
      <App />
    </ConnectionBannerProvider>
  );
}
```

That's all: no permissions to add and no native code to write. Build the app again, then turn on
airplane mode to see the banner. It has native code, so Expo Go can't run it.

On React Native 0.80, a first Android release build can stop with "given source ... which is not an
existing directory". That is React Native's own, with any library that has native code of this kind; run
`./gradlew generateCodegenArtifactsFromSchema` once before it.

## What it tells apart

<img src="https://raw.githubusercontent.com/muktadirsonyy911/connection_banner/main/docs/banners.png" width="390" alt="The ten banners: no connection, mobile data, Wi-Fi or VPN without internet, data off for the app, wrong clock, server unreachable, Wi-Fi sign-in, slow, back online">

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
`config`. (From version 1.2.0.)

## Optional

```tsx
const { status, isOnline, checkNow } = useConnection(); // the status
useOnReconnect(reload);     // load a failed screen again

const api = watchFetch();   // use it in place of fetch: the banner reacts at once
watchAxios(axiosInstance);  // the same for axios
```

Use `watchFetch` and `watchAxios` only for calls to your own server. Another site being down says
nothing about yours.

Words, colours and text styles are in the provider's `bannerStyle`, times and limits in `config`:

```tsx
<ConnectionBannerProvider
  serverUrl="https://api.example.com"
  bannerStyle={{
    titleStyle: { fontFamily: 'Inter-SemiBold' },
    messageStyle: { fontFamily: 'Inter-Regular', fontSize: 13 },
  }}
>
```

The title takes one line and the message up to two, so keep your own words short. To draw your own
banner, pass `renderBanner`.

To move the banner to the bottom, set `position: 'bottom'` in `bannerStyle`. If the app has a tab bar,
add its height, without the home indicator: `bottomOffset: 49`. The banner moves above the keyboard
while that is open.

If the phone's settings can fix the problem, the button says "Settings" in place of "Retry" and opens
the right page; the connection is checked again when the user comes back. On Android these are `offline`,
`wifi_no_internet`, `vpn_no_internet`, `app_blocked`, `wrong_clock` and `captive_portal`. On an iPhone it is
only `app_blocked`, as iOS lets an app open only its own page. For "Retry" everywhere, set
`settingsButton: false` in `bannerStyle`. From your own banner or screen, call
`ConnectionMonitor.openSettings(banner)` where `hasSettings(banner)` is true.

After a tap on "Retry" the banner says "Checking…" until the check ends. For your own banner, that is
`checking` from `useConnection()`.

To hide some banners, name them in `config`: `hiddenBanners: ['slow', 'back_online']`. The status still
tells what is wrong.

If the user has turned animations down on the phone, the banner fades in place.

A React Native `Modal` covers the banner.

## Payments and other writes

The package never sends your app's requests again by itself, neither a read nor a write. The add-ons for API calls
only watch them. After a reconnect it runs the code you gave to `useOnReconnect`, and nothing else.

- Give it code that loads a screen, not code that pays, orders or saves. Keep a "Pay" button's own retry out of it.
- A payment that timed out may still have gone through: perhaps only the answer was lost. Ask your server
  for its status before you offer "Pay again".
- Send an idempotency key with each payment, so that your server can ignore a repeat. Create it once, save it
  before the request goes out, and use the same key for every retry: with a new key it is a second payment.
- Your HTTP client may have retries of its own. Check its settings.

Android, iOS and Flutter: https://github.com/muktadirsonyy911/connection_banner

## Author

Created and maintained by [Muktadir Sony](https://muktadirsony.vercel.app).
