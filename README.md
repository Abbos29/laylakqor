<p align="center"><img src="docs/images/icon.png" width="128" height="128" alt="Laylakqor"></p>

<h1 align="center">Laylakqor</h1>

<p align="center">Snow on your Mac’s desktop. <i>Laylakqor</i> is Uzbek for snow that falls in large flakes.</p>

<p align="center"><a href="README.uz.md">Oʻzbekcha</a> · <a href="README.ru.md">Русский</a> · <a href="README.md">English</a></p>

<p align="center"><a href="https://github.com/Abbos29/laylakqor/releases/latest/download/Laylakqor.dmg"><b>Download for macOS</b></a><br><sub>macOS 14 or later · free and open source</sub></p>

<p align="center"><a href="https://abbos29.github.io/laylakqor/">abbos29.github.io/laylakqor</a></p>

![Snow on the desktop under a New Year garland](docs/images/hero.jpg)

Snow falls across the screen, settles on your windows and slips off when you drag them. Sweep the drifts aside with your cursor. Everything is in the menu bar, under the snowflake.

## Features

- **Focus timer.** A drift grows along the bottom of the screen for 25 minutes. When time is up a snowplow clears it.
- **Weather outside.** Choose a city, and it snows on your desktop when it snows there, just as hard. Off by default.
- **Navruz.** Apricot petals fall instead of snow. They come by themselves from March 20 to 23, and on any other day from the menu.
- **New Year garland.** Lights in the colours of Uzbek atlas silk hang under the menu bar from December 25 to January 2, and from the menu on any day from December 1 to January 14. Run the mouse along them and they swing and ring like glass baubles. At midnight the last seconds are counted down.
- **Snowman.** When the drift is deep enough, a snowman in a doppi stands in the corner of the screen. He watches the cursor and waves, loses his doppi to a quick swipe, and poked three times, throws a snowball at the screen.
- **Snowplow.** About every half an hour a little truck clears the drift along the bottom of the screen.
- **Snowballs.** A one-minute snowball fight against the snowman, from the menu.
- **Autumn leaves and Halloween** from Snowhush, too.
- **Uzbek, Russian and English.** Switch under *Til / Язык / Language* in the menu.
- **Sounds** come only from what you touch, and can be turned off in the menu.

<p align="center"><img src="docs/images/snowman.jpg" width="49%" alt="The snowman in a doppi"> <img src="docs/images/plow.jpg" width="49%" alt="The snowplow clearing the drift"></p>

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

Laylakqor collects nothing and asks for no permissions. It goes online only if you turn on the weather or search for a city: it then sends the city’s coordinates or name to [Open-Meteo](https://open-meteo.com/).

## Credits and license

Laylakqor is based on [Snowhush 0.6.1](https://github.com/mbezruchko/Snowhush/tree/v0.6.1) by Mykhailo Bezruchko and contributors, released under the MIT License. It isn’t affiliated with Snowhush.

[MIT License](LICENSE). Weather data by [Open-Meteo.com](https://open-meteo.com/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); its free service is for non-commercial use.
