# react-native-connection-banner

Tells the user what is wrong with the connection, and loads failed screens again when it is back.

## Start

React Native 0.80 or later, with the New Architecture.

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

A React Native `Modal` covers the banner.

Android, iOS and Flutter: https://github.com/muktadirsonyy911/connection_banner
