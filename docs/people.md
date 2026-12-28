# Прохожие: источники, лицензии, сборка

## Источники

Две точки загрузки:

- репозиторий [makehumancommunity/makehuman, метка v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data), лицензия данных в [LICENSE.md](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.md), раздел C;
- пакет Debian [makehuman-data 1.1.1-1.2](https://archive.debian.org/debian/pool/main/m/makehuman/makehuman-data_1.1.1-1.2_all.deb), SHA-1 `904db8eeb3b690bccb1e3d04830d5338359e72ec`.

«Список» ниже — поимённый [перечень system assets с пометкой CC0](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html).

| Файл | Для чего | Откуда взят | Пометка |
|---|---|---|---|
| `3dobjs/base.obj` | сетка тела hm08 | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `rigs/default.mhskel, default_weights.mhw` | скелет и веса | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `targets/macrodetails/** (caucasian, asian, universal, height, proportions)` | пол, возраст, мышцы, вес, рост | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `targets/breast/female-*` | форма груди у взрослых женщин; у девочки только `female-child-…-mincup` | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `targets/{cheek/: [lr]-cheek-bones-decr, [lr]-cheek-bones-incr, [lr]-cheek-volume-decr, [lr]-cheek-volume-incr; chin/: chin-bones-decr, chin-bones-incr, chin-height-decr, chin-height-incr, chin-prominent-decr, chin-prominent-incr, chin-width-decr, chin-width-incr; ears/: [lr]-ear-lobe-incr, [lr]-ear-scale-incr, [lr]-ear-wing-incr; eyebrows/: eyebrows-trans-backward, eyebrows-trans-down, eyebrows-trans-up; eyes/: [lr]-eye-bag-incr, [lr]-eye-scale-decr, [lr]-eye-scale-incr; forehead/: forehead-scale-vert-decr, forehead-trans-forward; head/: head-age-decr, head-fat-decr, head-fat-incr, head-oval, head-rectangular, head-round, head-square; mouth/: mouth-angles-up, mouth-lowerlip-volume-incr, mouth-scale-horiz-incr, mouth-upperlip-volume-decr; nose/: nose-curve-concave, nose-flaring-incr, nose-hump-decr, nose-hump-incr, nose-point-down, nose-point-up, nose-point-width-incr, nose-scale-depth-decr, nose-scale-depth-incr, nose-scale-horiz-decr, nose-scale-horiz-incr, nose-scale-vert-decr, nose-scale-vert-incr, nose-volume-decr, nose-volume-incr, nose-width1-incr, nose-width2-decr, nose-width3-incr}` | черты лица | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `targets/{eyebrows/eyebrows-trans-up, mouth/mouth-angles-up, mouth/mouth-lowerlip-volume-incr, expression/units/caucasian/eyebrows-left-inner-up, eyebrows-right-inner-up, mouth-corner-puller}` | спокойное выражение | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `eyes/high-poly` | глазные яблоки | [репозиторий v1.3.0](https://github.com/makehumancommunity/makehuman/tree/v1.3.0/makehuman/data) | CC0, LICENSE.md, раздел C |
| `eyes/materials/blue_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `eyes/materials/bluegreen_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `eyes/materials/brown_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `eyes/materials/brownlight_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `eyes/materials/green_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `eyes/materials/grey_eye.png` | глаза | пакет Debian | CC0, есть в списке |
| `skins/textures/young_lightskinned_male_diffuse.png` | кожа; в списке `young_caucasian_male` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/young_lightskinned_male_diffuse2.png` | кожа; в списке `young_caucasian_male2` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/middleage_lightskinned_male_diffuse.png` | кожа; в списке `middleage_caucasian_male` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/old_lightskinned_male_diffuse.png` | кожа; в списке `old_caucasian_male` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/young_lightskinned_female_diffuse.png` | кожа; в списке `young_caucasian_female` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/young_lightskinned_female_diffuse2.png` | кожа; в списке `young_caucasian_female2` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/middleage_lightskinned_female_diffuse.png` | кожа; в списке `middleage_caucasian_female` | пакет Debian | CC0, есть в списке под этим именем |
| `skins/textures/old_lightskinned_female_diffuse.png` | кожа; в списке `old_caucasian_female` | пакет Debian | CC0, есть в списке под этим именем |
| `eyebrows/eyebrow001` | брови | пакет Debian | CC0, есть в списке |
| `eyebrows/eyebrow004` | брови | пакет Debian | CC0, есть в списке |
| `eyebrows/eyebrow005` | брови | пакет Debian | CC0, есть в списке |
| `eyebrows/eyebrow009` | брови | пакет Debian | CC0, есть в списке |
| `eyebrows/eyebrow010` | брови | пакет Debian | CC0, есть в списке |
| `eyebrows/eyebrow012` | брови | пакет Debian | CC0, есть в списке |
| `eyelashes/eyelashes01` | ресницы | пакет Debian | CC0, есть в списке |
| `eyelashes/eyelashes02` | ресницы | пакет Debian | CC0, есть в списке |
| `hair/short01` | причёска | пакет Debian | CC0, есть в списке |
| `hair/short02` | причёска | пакет Debian | CC0, есть в списке |
| `hair/short04` | причёска | пакет Debian | CC0, есть в списке |
| `hair/bob01` | причёска | пакет Debian | CC0, есть в списке |
| `hair/bob02` | причёска | пакет Debian | CC0, есть в списке |
| `hair/long01` | причёска | пакет Debian | CC0, есть в списке |
| `hair/ponytail01` | причёска | пакет Debian | CC0, есть в списке |
| `clothes/male_casualsuit02` | кофта с длинным рукавом | пакет Debian | CC0, есть в списке |
| `clothes/male_casualsuit03` | рубашка в полоску | пакет Debian | CC0, есть в списке |
| `clothes/male_casualsuit04` | футболка, джинсы | пакет Debian | CC0, есть в списке |
| `clothes/male_casualsuit05` | куртка и рубашка | пакет Debian | CC0, есть в списке |
| `clothes/male_casualsuit06` | футболка | пакет Debian | CC0, есть в списке |
| `clothes/female_casualsuit01` | футболка, брюки | пакет Debian | CC0, есть в списке |
| `clothes/female_elegantsuit01` | блузка | пакет Debian | CC0, есть в списке |
| `clothes/shoes01` | обувь | пакет Debian | CC0, есть в списке |
| `clothes/shoes03` | обувь | пакет Debian | CC0, есть в списке |
| `clothes/shoes05` | обувь | пакет Debian | CC0, есть в списке |
| `clothes/shoes06` | обувь | пакет Debian | CC0, есть в списке |

Пуховики, парки, пальто, юбки, голенища сапог, шапки, кепка, капюшоны, платки, шарфы, перчатки, колготки, рюкзаки, сумки и зонты сделаны своим кодом (`tools/folk_wear.py`, `tools/folk_umbrella.py`). Чужих файлов в них нет.

**О метке в пакете Debian.** Пакет собран в 2017–2019 годах, в его файлах ещё стоит AGPLv3. В сентябре 2020 года правообладатель (Data Collection AB, Joel Palmius, Jonas Hauquier) выпустил ассеты программы под CC0. Костюмы, обувь и причёски поимённо перечислены с пометкой CC0 в [списке system assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). Три файла, которые есть и в пакете, и в нынешнем репозитории (`high-poly.mhclo`, `base.mhclo`, `default.mhskel`), сравнены: меняются шапка с лицензией и, в скелете, несколько имён суставов глазницы. Побайтно с архивом system assets файлы не сверялись: его зеркало закрыто для автоматической загрузки в `robots.txt`, поэтому оттуда ничего не скачивалось. Кожа в пакете называется `*_lightskinned_*`, в списке `*_caucasian_*`. Восемь листов сопоставлены на глаз с официальными миниатюрами. Листы, которых в списке нет (`diffuse3`, вторые варианты среднего и пожилого возраста), не используются.

Из сторонних наборов (CC-BY, GPL) ничего не взято. Захват движения не используется, походка рассчитана в `tools/folk_gait.py`.

## Что изменено

- Лица — вымышленные сочетания ползунков формы. Портретов реальных людей нет.
- С футболок убрана эмблема MakeHuman, с кроссовок — фирменные знаки.
- Ткани переведены в светлоту и рельеф, цвет задаёт палитра. Складки и строчка части вещей рассчитаны в `folk_paint.py`.
- Рост в головах и ширина плеч заданы для каждого человека (`heads`, `span`, функция `Body.proportions` в `tools/folk.py`): взрослые 1:7,4, подросток 1:6,9, школьники 1:6,4 и 1:6,3.
- Общие смягчающие ползунки: `CALM` для всех, `SOFT` для женщин и детей, `CHILD` для детей.
- Брови и ресницы впечатаны в кожу. Цвет бровей даёт палитра волос, густота задана в `FACES` (`tools/folk_paint.py`).
- Полоски рубашек нарисованы заново по выкройке, полосы исходного листа не используются.

Исходники в игру не входят. Внутри проекта только `data/pedestrians.bin`, `tex/folk_skin.png`, `tex/folk_cloth.png`.

## Состав

Четырнадцать человек, у каждого летний, осенний и зимний комплект и шестнадцать наборов цвета. Описания лежат в `PEOPLE` (`tools/folk.py`). Последние три — подросток и двое школьников. Дети ходят только рядом со взрослым.

Комплект выбирает `game/citizens.gd` по месяцу, температуре и дождю. Часть прохожих идёт парами, часть разговаривает у края дорожки, часть сидит на обычных скамейках. Доли задают `PAIRS`, `TALKS`, `SITTERS` в `game/people.gd`, ноль выключает группу.

## Сборка

```
set LN_FOLK=<папка с исходниками: mh/ и npz/>
python tools/folk_paint.py skin    лист кожи, 4 x 4
python tools/folk_paint.py cloth   лист тканей и волос, 4 x 4
Godot --headless --import          после смены листов
python tools/folk.py               фигуры, скелеты, палитра: data/pedestrians.bin
```

`folk.py` читает готовый лист тканей, поэтому идёт последним. Если меняется число слоёв, поправьте `slices/horizontal` и `slices/vertical` в `tex/folk_*.png.import`.

`tools/citizens.py`, `gait.py`, `portrait.py`, `outerwear.py` нужны водителям (`tools/cabins.py`). Прохожих они больше не строят.
