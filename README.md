<p align="center"><img src="docs/images/icon.png" width="128" height="128" alt="Laylakqor"></p>

<h1 align="center">Laylakqor</h1>

<p align="center">Snow on your Mac’s desktop. <i>Laylakqor</i> is Uzbek for snow that falls in large flakes.</p>

<p align="center"><a href="README.uz.md">Oʻzbekcha</a> · <a href="README.ru.md">Русский</a> · <a href="README.md">English</a></p>

<p align="center"><a href="https://github.com/Abbos29/laylakqor/releases/latest/download/Laylakqor.dmg"><b>Download for macOS</b></a><br><sub>macOS 14 or later · free and open source</sub></p>

![Snow on the desktop under a New Year garland](docs/images/hero.jpg)

Snow falls across the screen, settles on your windows and slips off when you drag them. Sweep the drifts aside with your cursor. Everything is in the menu bar, under the snowflake.

## Features

- **Focus timer.** A drift grows along the bottom of the screen for 25 minutes. When time is up the wind blows it away.
- **Weather outside.** Choose a city, and it snows on your desktop when it snows there, just as hard. Off by default.
- **Navruz.** Apricot petals fall instead of snow. They come by themselves from March 20 to 23, and on any other day from the menu.
- **New Year garland.** Lights in the colours of Uzbek atlas silk hang under the menu bar from December 25 to January 2, with a countdown to midnight.
- **Autumn leaves and Halloween** from Snowhush, too.
- **Uzbek, Russian and English.** Switch under *Til / Язык / Language* in the menu.

![Apricot petals at Navruz](docs/images/navruz.jpg)

## Installing

1. Download `Laylakqor.dmg`, open it and drag Laylakqor to Applications.
2. Open Laylakqor. macOS says it can’t check the app, because it isn’t signed with a paid Apple developer account. Click **Done**.
3. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

This is needed once for each version you download. If you’d rather not, build the app yourself.

## Building

You need Xcode.

```sh
./build.sh
open build/Laylakqor.app
```

`swift test` runs the tests. The texts are in `Resources/*.lproj/Localizable.strings`: corrections and new languages are welcome.

## Privacy

Laylakqor collects nothing. It goes online only if you turn on the weather or search for a city: it then sends the city’s coordinates or name to [Open-Meteo](https://open-meteo.com/).

## Credits and license

Laylakqor is based on [Snowhush 0.6.1](https://github.com/mbezruchko/Snowhush/tree/v0.6.1) by Mykhailo Bezruchko and contributors, released under the MIT License. It isn’t affiliated with Snowhush.

[MIT License](LICENSE). Weather data by [Open-Meteo.com](https://open-meteo.com/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); its free service is for non-commercial use.
