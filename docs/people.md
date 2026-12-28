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

В игре 28 фигур. У каждой по три сезонных комплекта, 16 сочетаний цветов и три уровня детализации. Погоду учитывает `game/citizens.gd`. Последние пять фигур предназначены для прогулок в сопровождении взрослого.

| ID | Фигура | ID | Фигура |
|---|---|---|---|
| 0 | Молодой мужчина | 14 | Пожилой мужчина в очках |
| 1 | Худощавый парень | 15 | Молодой человек в круглых очках |
| 2 | Мужчина средних лет | 16 | Парень с сумкой через плечо |
| 3 | Крепкий мужчина | 17 | Бегунья с коротким хвостом |
| 4 | Пожилой мужчина в кепке | 18 | Высокая женщина с распущенными волосами |
| 5 | Девушка с хвостом и сумкой | 19 | Женщина в очках с удлинённым каре |
| 6 | Женщина с длинными волосами | 20 | Женщина среднего возраста с часами |
| 7 | Женщина с каре и сумкой | 21 | Пожилая женщина в тонкой оправе |
| 8 | Полная женщина | 22 | Девушка с рюкзаком |
| 9 | Бабушка в платке в холодную погоду | 23 | Подросток с рюкзаком |
| 10 | Пожилая женщина с сумкой | 24 | Школьник |
| 11 | Бегун | 25 | Школьница с хвостом |
| 12 | Широкоплечий мужчина с бородой | 26 | Младший школьник в кепке летом |
| 13 | Усатый мужчина | 27 | Старшая школьница |

`tools/folk.py` строит 14 исходных фигур из `PEOPLE`. Второй проход `tools/folk_cast.py` меняет черты лица, пропорции тела, форму пальцев, причёски и посадку одежды. Исходные взрослые сохраняют ID 0–10, три исходные детские фигуры переходят на места 23–25. Для новых фигур используются те же базовые сетки с собственными деформациями и палитрами. Соответствие исходникам задаёт `BASES`.

`tools/folk_details.py` добавляет объёмные оправы, ресницы на верхних веках, летние часы и аксессуары, подгоняет ремни и положение кистей на коленях. Посадка на скамейке учитывает длину каждого бедра и голени и высоту подошвы. При проверке измеряется просвет под обеими ногами взрослых в каждом кадре сидячего цикла для всех сезонов и уровней детализации. Дети могут сидеть, не касаясь ногами земли. На дальнем уровне мелкие детали исключены. Для глаз, щетины и ткани ближних фигур используются каналы `CUSTOM2.gba`, свободные на этих уровнях. У дальних фигур они хранят средний цвет материалов и маски волос и рукавов.

Финальную посадку и расцветки задаёт `tools/folk_tailoring.py`. Пять палитр футболок и рубашек сочетаются с брюками, юбками, куртками, шарфами и обувью. У каждого жителя 16 вариантов верха и низа, вместе 448 разных цветовых пар. На двух ближних уровнях детализации расстояния до швов и краёв выкройки записаны в `CUSTOM2`. Шейдер переносит по ткани строчку, мелкую вязку, карманы и складки при движениях рук и корпуса. На длинных рукавах есть объёмные трикотажные манжеты, связанные с предплечьем и кистью. Тени на коже ослаблены там, где запечённая поза с опущенными руками затеняла поднятую ладонь.

Для дальнего уровня `tools/folk_distance.py` строит голову из поперечных сечений ближней модели. Закрытая поверхность лица оставляет цельный силуэт в движении. Номер слоя кожи задан формулой `-3 - UV2.x`, координаты отсчитываются от переносицы. Рюкзак, сумки и кепка видны и на этой дистанции. Для лямок берётся контур ближней модели с меньшим числом точек.

На заключительном этапе сборки PED4 функция `oral_coordinates` в `tools/folk_cast.py` измеряет положение верхней губы каждой фигуры. На двух ближних уровнях детализации внутренние стенки рта сохраняют веса костей исходной модели. Координаты их кромок связаны с вершинами губ, чтобы уголки рта двигались вместе с ними. За губами генератор укладывает по изгибу челюсти поверхность из 24 треугольников. Шейдер `game/sh/walker.gdshader` использует её для зубов и затенения полости рта.

После измерений `tools/folk_relief.py` утапливает нижние углы зубного ряда под губы и подгоняет вырез парки. У пяти летних юбок он измеряет ткань заправленной футболки радиальными лучами и переносит профиль пояса на все три уровня. В зимней одежде остатки запястий под манжетой помечены значением `UV.y = -3` для окраски в тон подкладки перчаток.

В `tools/folk_shoes.py` генератор проецирует каждое пересечение шнурков на верхнюю часть обуви в исходной позе. Координаты и веса костей берутся из треугольника под этой точкой. Шнуровка, металлические люверсы и отвороты ботинок используют тот же материал и вызов отрисовки, что и фигура. Мелкие детали исчезают на втором уровне, а объёмные края сапог сохраняются. У обуви ближних фигур `CUSTOM2.gb` хранит положение относительно ширины и длины своей подошвы, `CUSTOM2.a` различает кожу, шнур и металл.

`game/sh/walker.gdshader` разделяет цвет кожи и рельеф, учитывает рассеяние тёплого света в полутени, прорисовывает веки, губы и отдельные волоски бровей. Контур века и тень от него привязаны к исходным координатам `eye_chart`, а радужка движется вместе со взглядом. `walker_hair.gdshader` меняет блик вдоль прядей. Рёбра трикотажа, стежки на швах, планки застёжек и складки в области локтя или колена вычисляются по положению ткани до анимации.

## Сборка

Готовые файлы в проекте позволяют играть без исходных материалов MakeHuman. Для проверки готового набора в корне проекта выполните `python tools/folk_cast.py --check`. Команда проверяет структуру сеток, веса костей, разные сочетания одежды, наличие глаз и ресниц, геометрию шнурков и отворотов, целостность кистей и положение подошв у сидящих взрослых во всех трёх сезонах.

Для повторной сборки внешние исходники нужны только на первом этапе. Если есть исходный PED4 с 14 фигурами, положите его в `build/folk/stock.bin` и начните с `folk_cast.py`. Для работы с PED4 нужны NumPy и SciPy. Для сборки рук водителя дополнительно нужны Pillow, scikit-image и Numba.

```powershell
New-Item -ItemType Directory -Force build/folk
$env:LN_FOLK = '<папка с каталогами mh и npz>'
$env:LN_FOLK_OUT = 'build/folk/stock.bin'
python tools/folk_paint.py skin
python tools/folk_paint.py cloth
Godot --headless --import
python tools/folk.py
python tools/folk_cast.py build/folk/stock.bin
python tools/motion.py
python tools/motion_skate.py
python tools/keeper_vests.py
python tools/car_hands.py
python tools/folk_cast.py --check
```

`folk.py` читает готовый лист тканей. Оба листа разбиты на 4 × 4 слоя. Если меняется их количество, поправьте `slices/horizontal` и `slices/vertical` в `tex/folk_*.png.import`. При замене скелетов или поз пересоберите `data/resident_motion.bin` и `data/resident_skate.bin` командами `python tools/motion.py` и `python tools/motion_skate.py` соответственно.

Жилеты и рабочие перчатки для девяти типажей дворников строятся поверх сезонных сеток PED4 с теми же весами костей. `tools/keeper_vests.py` записывает их в `data/keeper_vests.bin`.

Для водителя синего седана `tools/car_hands.py` измеряет кисть летней модели № 0 и берёт оттенок кожи из `tex/folk_skin.png`. Положение пальцев рассчитано для обода руля радиусом 172 мм. Скрипт сохраняет руки, одежду, ремень и обувь в `data/car_hands.bin`. Цвета и сезонные варианты соответствуют расцветке № 4. Летом на левом запястье видны часы с игровым временем. В холодную погоду водитель надевает куртку, зимой добавляются перчатки. При нажатии на тормоз правая стопа переносится с педали газа. При смене камеры руки и руль остаются на месте.

После правки сеток, материалов или костей можно проверить соответствие обоих файлов текущему PED4 без перезаписи. Два теста Godot проверяют рабочие позы, высоты на всех 20 участках уборки, хват руля, видимость приборов и положение ног водителя.

```powershell
python tools/keeper_vests.py --check
python tools/car_hands.py --check
Godot --headless --path . --script res://tests/keepers.gd -- --full
Godot --headless --path . --script res://tests/car_hands.gd
```

При переносе участков уборки или изменении рельефа снега и границ дорожек обновите `data/keeper_sites.bin` командой `Godot --headless --path . --script res://tests/keepers_sites.gd -- bake`. Без параметра `bake` тот же стенд проверяет сохранённые значения.

## Проверка внешнего вида

Осмотреть фигуры отдельно от города можно на стенде с графическим рендерером Godot. Каждый кадр задаётся номером фигуры, ракурсом, углом в градусах и при необходимости сезоном, палитрой, уровнем детализации, фазой шага, дождём и действием. Для проверки мимики после действия `talk` можно задать ещё три числа в порядке раскрытия рта, изменения ширины губ и улыбки. Ракурс `row` показывает четыре соседние фигуры, `wardrobe` показывает четыре комплекта одной фигуры. Результаты сохраняются в `build/folk/`.

```powershell
Godot --path . --script res://tests/folk_studio.gd -- sample "17,face,30;6,sit,0;22,half,0,0,13,0,-1,0,selfie;23,row,-30,2,1;11,wardrobe,0,0,3"
Godot --path . --script res://tests/folk_studio.gd -- speech "25,face,-43,0,3,0,-1,0,talk,.9,-.08,.14"
Godot --path . --script res://tests/keepers_studio.gd -- crew
Godot --path . --script res://tests/car_hands_studio.gd -- wheel
Godot --path . --script res://tests/car_hands_studio.gd -- wheel seasons
```

Для ракурсов `talking`, `street` и `group` стенд использует угол 68° и расстояния 1,15, 2,85 и 6,9 м соответственно. `boots` показывает голень и ботинок, `shoe` приближает шнуровку. В конце записи можно указать освещение `@sun`, `@shade`, `@snow` или `@dusk`. Сам сезон определяется четвёртым числом.

```powershell
Godot --path . --script res://tests/folk_studio.gd -- streets "5,talking,9,0,5,0,-1,0,talk,.49,-.06,.28,@sun;21,street,-4,0,2,1,.7,@shade;8,shoe,34,2,14,@snow;18,head,38,1,7,@dusk"
```

Для проверки переходов между соседними уровнями детализации выполните `Godot --path . --script res://tests/folk_studio.gd -- sample distance`. На каждом кадре фигуры идут парами, слева более подробная модель. Стенд показывает обе сетки на расстояниях 9,5 и 29,5 м при углах обзора 68° и 30°. Все расстояния задаются явно, чтобы проверка не зависела от поправки игровой камеры на приближение.

`tools/citizens.py`, `gait.py`, `portrait.py`, `outerwear.py` нужны водителям (`tools/cabins.py`). Прохожих они больше не строят.
