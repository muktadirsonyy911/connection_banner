# react-native-connection-banner

Tells the user what is wrong with the connection, and loads failed screens again when it is back.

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

## Use

React Native 0.80 or later, with the New Architecture.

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

**Give the interceptors only to clients that call your own server.** Another site being down says
nothing about yours.

Full guide: https://github.com/muktadirsonyy911/connection_banner
