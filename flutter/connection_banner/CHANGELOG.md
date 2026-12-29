# Changelog

## 0.1.1

Fixed: in a `MaterialApp` the banner's text was monospace and extra bold. It now uses the phone's
own font, or the one in `BannerStyle.textStyle`.

New: `BannerStyle.titleStyle` and `messageStyle`, to style the title and the message apart.

Changed: the title takes one line. The message still takes up to two.
Some built-in messages are shorter, so that they fit on small phones.

## 0.1.0

First version.
