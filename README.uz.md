<p align="center"><img src="docs/images/icon.png" width="128" height="128" alt="Laylakqor"></p>

<h1 align="center">Laylakqor</h1>

<p align="center">Mac ish stolingizda qor yogʻadi. <i>Laylakqor</i> — yirik-yirik boʻlib yogʻadigan qor.</p>

<p align="center"><a href="README.uz.md">Oʻzbekcha</a> · <a href="README.ru.md">Русский</a> · <a href="README.md">English</a></p>

<p align="center"><a href="https://github.com/Abbos29/laylakqor/releases/latest/download/Laylakqor.dmg"><b>macOS uchun yuklab olish</b></a><br><sub>macOS 14 va undan yangi · bepul, ochiq kodli</sub></p>

<p align="center"><a href="https://abbos29.github.io/laylakqor/uz/">abbos29.github.io/laylakqor</a></p>

![Yangi yil chiroqlari ostidagi ish stolida qor](docs/images/hero.jpg)

Qor butun ekran boʻylab yogʻadi, oynalar ustiga toʻplanadi va ularni surganingizda toʻkilib tushadi. Uyumlarni kursor bilan supurib tashlash mumkin. Hamma sozlamalar menyu satridagi qor uchqunida.

## Imkoniyatlari

- **Fokus taymeri.** 25 daqiqa davomida ekran pastida qor uyumi oʻsadi. Vaqt tugagach, uni qor tozalagich mashina tozalab ketadi.
- **Koʻchadagi ob-havo.** Shaharni tanlang: u yerda qor yogʻsa, ekraningizda ham xuddi shunday yogʻadi. Dastlab oʻchiq turadi.
- **Navroʻz.** Qor oʻrniga oʻrik gulbarglari toʻkiladi. 20–23-mart kunlari oʻzi yoqiladi, boshqa kunlari menyudan tanlanadi.
- **Yangi yil chiroqlari.** 25-dekabrdan 2-yanvargacha menyu satri ostida atlas ranglaridagi chiroqlar osilib turadi, 1-dekabrdan 14-yanvargacha esa ularni menyudan yoqish mumkin. Sichqonchani ular ustidan yurgizsangiz, chiroqlar tebranib, shisha oʻyinchoqlardek jaranglaydi. Yarim tunda soniyalar sanaladi.
- **Qorbola.** Qor uyumi yetarlicha chuqur boʻlsa, ekran burchagida doʻppi kiygan qorbola paydo boʻladi. U kursorni kuzatadi va qoʻl siltaydi, sichqoncha bilan tez siltasangiz doʻppisini tushirib yuboradi, uch marta tegsangiz esa ekranga qor otadi.
- **Qor tozalagich.** Taxminan har yarim soatda ekran pastidagi qor uyumini kichkina mashina tozalab oʻtadi.
- **Qorboʻron.** Menyudan qorbola bilan bir daqiqalik qorboʻron oʻyinini boshlash mumkin.
- **Kuz barglari va Xellouin** ham Snowhush ilovasidan saqlab qolingan.
- **Oʻzbek, rus va ingliz tillari.** Til menyuda almashtiriladi: *Til / Язык / Language*.
- **Tovushlar** faqat siz tekkan narsadan chiqadi, ularni menyuda oʻchirib qoʻyish mumkin.

<p align="center"><img src="docs/images/snowman.jpg" width="49%" alt="Doʻppili qorbola"> <img src="docs/images/plow.jpg" width="49%" alt="Qor tozalagich uyumni tozalamoqda"></p>

![Navroʻzda oʻrik gulbarglari](docs/images/navruz.jpg)

## Oʻrnatish

1. `Laylakqor.dmg` faylini yuklab oling, oching va Laylakqor ilovasini Applications jildiga suring.
2. Laylakqor ilovasini oching. macOS ilovani tekshira olmasligini aytadi, chunki u Apple’ning pullik dasturchi hisobi bilan imzolanmagan. **Done** tugmasini bosing.
3. **System Settings → Privacy & Security** boʻlimini oching, pastga tushing va **Open Anyway** tugmasini bosing.

Buni yuklab olingan har bir versiya uchun bir marta qilish kerak. Istamasangiz, ilovani oʻzingiz yigʻib oling.

## Yigʻish

Buning uchun Xcode kerak.

```sh
./build.sh
open build/Laylakqor.app
```

Testlar `swift test` buyrugʻi bilan ishga tushadi. Matnlar `Resources/*.lproj/Localizable.strings` fayllarida: tuzatishlar va yangi tillar uchun minnatdor boʻlamiz.

## Maxfiylik

Laylakqor hech qanday maʼlumot yigʻmaydi va hech qanday ruxsat soʻramaydi. Ilova internetga faqat ob-havo yoqilganda yoki shahar qidirilganda ulanadi: bunda [Open-Meteo](https://open-meteo.com/) xizmatiga shaharning koordinatalari yoki nomi yuboriladi.

## Mualliflar va litsenziya

Laylakqor Mykhailo Bezruchko va loyiha ishtirokchilarining MIT litsenziyasi ostidagi [Snowhush 0.6.1](https://github.com/mbezruchko/Snowhush/tree/v0.6.1) ilovasi asosida yaratilgan. U Snowhush loyihasiga aloqador emas.

[MIT litsenziyasi](LICENSE). Ob-havo maʼlumotlari: [Open-Meteo.com](https://open-meteo.com/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); bepul xizmat faqat notijorat maqsadlar uchun.
