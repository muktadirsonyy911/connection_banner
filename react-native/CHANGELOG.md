# Changelog

## 1.2.1

Documentation only, the code is the same as 1.2.0. The README has a new section on payments and other writes:
the package never sends a request again, and a retried payment should use the same idempotency key. The
description and search words on npm are clearer.

## 1.2.0

New: the banner asks for a Wi-Fi sign-in on hotspots that block `https` until the user signs in. Before, it
said "Wi-Fi has no internet" there. Android is asked whether it found a sign-in page; on an iPhone the
two internet checks are repeated over plain `http`, only on Wi-Fi and only when `https` got no answer. That
request is not encrypted, and carries nothing about the app or its user. `config={{ signInPageCheck: false }}`
turns it off.

## 1.1.0

New: Hindi, Arabic and Spanish, next to English and Bangla. They follow the language of the phone, so
users with one of these languages now see it in place of English. To keep English, set
`bannerStyle={{ language: 'en' }}`.

Fixed: a new React Native 0.80 app did not build on Android, because the library asked for `compileSdk` 36.

## 1.0.0

The first stable version: from here on, a change that breaks your code comes only with 2.0.0.
Nothing in 0.2.0 has to be changed in your app.

New: after a tap on "Retry" the banner says "Checking…" until the check ends. Without it, a check that
found nothing better looked like a dead button. `checkingLabel` in `bannerStyle` changes the word, and
`checking` from `useConnection()` is there for your own banner.

## 0.2.0

New: the banner says why there is no internet: `mobile_no_internet`,
`wifi_no_internet`, `vpn_no_internet`, `app_blocked` and `wrong_clock`.
The status is still `disconnected`. Your own words and colour for `offline` serve them all, until you
set their own.

New: `position` in `bannerStyle` puts the banner at the top or the bottom, and `bottomOffset` keeps it
above the app's own bottom bar.

New: a "Settings" button in place of "Retry" where the phone's settings can fix the problem. It opens the
right page: six banners on Android, `app_blocked` on an iPhone. `settingsButton` in `bannerStyle` turns it
off, and `ConnectionMonitor.openSettings` opens the page from your own screen.

New: `hiddenBanners` in `config` names banners never to show.

New: the banner fades in place if the user has turned animations down on the phone.

New: `secondCheckUrl`. When your server doesn't answer, Cloudflare's connectivity check is now asked
next to Google's, for networks where one is blocked. Null turns it off.

Fixed:
- On mobile data the banner could ask for a Wi-Fi sign-in.
- 502, 503 and 504 now count as "can't reach the server".
- On a very weak network the banner comes in about half the time or less.
- No checks in the background after a network change.

Changed: while your server stays down, checks get rarer, up to 30 s apart. Clearer built-in messages.
A `renderBanner` that lists every banner needs the five new ones.

## 0.1.1

Changed: the banner's title takes one line. The message still takes up to two.
Some built-in messages are shorter, so that they fit on small phones.

## 0.1.0

First version.
