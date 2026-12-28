# Как обновить участок Лениногорска

Этот порядок рассчитан на Windows и локальную копию игры. Владелец запускает игру через [play.cmd](../play.cmd). Все команды ниже запускаются в PowerShell из папки с `project.godot`. Выполняйте только шаги, которых требуют изменения. Игровые данные хранятся в `data/`, тестовые файлы и фотографии для сравнения — в `build/`.

## Данные и координаты

- [Очередь](street_queue.md) → [наблюдения и источники](streets.md) → [опись](../data/src/street_areas.json). В описи `pose` хранит два ориентира в метрах. Пример для Набережной — `s1064`, набор `tools/survey_kuibysheva.json`. Группа указывает на имя файла. В проекте могут быть отдельные модели той же улицы.
- `tools/street_survey.py` задаёт допустимые поля и приоритет. Сначала сохраняются достопримечательности и фасады с отдельной геометрией. Затем применяются параметры по зданию, по улице и значения по умолчанию. Таблица с нулём по объектам для Осипенко не означает, что улица пуста. Проверьте `game/osipenko.gd` и `tools/osipenko.py`.
- В поле `buildings` ключом служит идентификатор здания. Сверяйте его с `data/world.json` и `data/city.json`. Пропущенные здания добавляются в `tools/survey_<группа>_infill.json` по образцу соседних записей с уникальным отрицательным идентификатором. Проверьте, что нет второго контура того же дома. Для сравнения полезны `tools/photo_*.py`, `game/streets/*.gd`, `tools/yards_*.json` и [схемы дворов](yards.md).
- Сохраняйте в `refs` прямую публичную ссылку либо существующий ключ `pan:имя` из `data/src/street_sources.json`. Локальные `build/refs/pan/имя.json` и соответствующий JPG часто содержат камеру, направление, вход и вид. Для новых ключей `survey_report.py --update` проверяет поле `view`. Не используйте временные подписанные ссылки. Данные в `data/src` обеспечивают локальную пересборку.
- Начало координат — 54.6066° с. ш., 52.4459° в. д. По [geodesy.py](../tools/geodesy.py), `x = (lon - LON) * KX` на восток, `z = (LAT - lat) * KZ` на юг, `y` вверх. Прямоугольник здания задаётся как `[x,z,ширина,глубина,угол]` с поворотом в радианах. В режиме снимков `survey` передавайте азимут и наклон в градусах. Игра сама меняет знак азимута.
- Если меняется путь, скамья или лестница, поправьте и поверхность, и прохождение в `game/town.gd` или в модуле объекта. Внесите контрольные точки в `tests/walks.json`. Для новой локации проверьте `game/atlas.gd`, `tools/map_index.py` и привязку камеры.

## Среда

```powershell
$OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:PYTHONUTF8 = '1'
$py = "$env:LOCALAPPDATA/Programs/Python/Python312/python.exe"
$queue = 'build/render_queue.py'
& $py -c "import cv2, numpy, scipy, shapely, numba, PIL"
& $py $queue --probe
```

Очередь запускает локальный Godot 4.5.1, использует отдельный каталог сохранений в `build` и пониженный приоритет. Если игра владельца открыта, отложите тяжёлые тесты. Код 75 при рендере означает прерванный предпросмотр. Для новой копии проекта без `build` сохраните прежние черновики отдельно и восстановите очередь из этой рабочей папки.

## Сборка

Если изменены только наблюдения в документации, не собирайте мир. Для изменения исходных данных карты, геометрии, высот, дворов или дорожной сети используйте новую свободную папку, например `survey55a`. Скрипт последовательно запускает `build_world`, `build_city`, `district_mesh`, `map_index`, `skylight`. Команда `build` проверяет результат отдельно от рабочей карты. `check` можно запустить повторно. `publish` переносит проверенные файлы и сохраняет старые в `build/<имя>/previous/`. Перед переносом убедитесь, что все нужные геометрические модули подключены, игра и другая сборка не используют файлы.

```powershell
$stage = 'survey55a'
& $py tools/stage_world.py $stage build
if ($LASTEXITCODE -ne 0) { throw 'Проверьте сборку карты' }
& $py tools/stage_world.py $stage check
if ($LASTEXITCODE -ne 0) { throw 'Проверьте данные' }
```

Проверьте изменения. Для принятого результата выполните следующие команды.

```powershell
& $py tools/stage_world.py $stage publish
if ($LASTEXITCODE -ne 0) { throw 'Перенос остановлен' }
& $py tools/survey_report.py --update
if ($LASTEXITCODE -ne 0) { throw 'Проверьте источники улиц' }
& $py tools/yard_report.py --update
if ($LASTEXITCODE -ne 0) { throw 'Проверьте дворы' }
```

Два отчёта обновляют создаваемые автоматически файлы. Вносите наблюдения в исходные данные или генератор. Отдельно запускайте `tools/survey_report.py` и `tools/yard_report.py` без флага, чтобы проверить связи источников. Первый из них всегда пересоздаёт `docs/streets.md` и `docs/street_queue.md`.

Для новых ресурсов или скриптов выполните импорт, затем проверьте проект и шейдеры. Для изменения статических объектов, домов или рельефа пересоберите `data/architecture.res`. Условия актуальности находятся в `game/town_buffer.gd`. Только изменение кода шейдера обычно не требует пересборки геометрии. Изменения модели деревьев требуют проверки `tests/crowns.gd`.

```powershell
function Invoke-LeninogorskCheck([string]$Name, [string[]]$EngineArgs) {
    $log = "build/$Name.log"
    & $py $queue --path . --log-file $log --audio-driver Dummy @EngineArgs
    if ($LASTEXITCODE -ne 0) { throw "Сбой $Name" }
    if (Select-String -Path $log -Pattern 'SCRIPT ERROR|SHADER ERROR|Failed to load|Parse Error|Assertion failed|Compilation failed' -Quiet) {
        throw "Проверьте $log"
    }
}
Invoke-LeninogorskCheck 'import_next' @('--headless','--single-threaded-scene','--import')
Invoke-LeninogorskCheck 'parse_next' @('--headless','--script','res://game/main.gd','--check-only')
$window = @('--position','9000,9000','--disable-vsync')
Invoke-LeninogorskCheck 'shader_next' ($window + @('--resolution','256x144','--script','res://tests/shaders.gd'))
Invoke-LeninogorskCheck 'cache_next' @('--headless','--script','res://tests/cache.gd')
```

Проверьте `Town baked true` и затем `Loaded … static meshes`. На этой машине иногда появляется сообщение Windows о чтении хранилища сертификатов. Оно не подтверждает успешную сборку. Проверяйте все остальные сообщения и итоговые строки тестов.

## Препятствия, тени и маршруты

После изменения препятствий или рельефа выполните последовательно. `shots=obstacles` формирует локальную геометрию в `build` для расчёта движения и теней. Не запускайте расчёт теней по старому экспорту. Для одного изменения материала эта цепочка не нужна.

```powershell
function Test-LeninogorskRoute([string]$Mode) {
    Invoke-LeninogorskCheck "next_$Mode" @('--headless','--quit-after','1800','--',"shots=$Mode")
}
Test-LeninogorskRoute 'obstacles'
Invoke-LeninogorskCheck 'roof_next' @('--headless','--script','res://tests/raincover.gd')
foreach ($job in @('footpaths','waterbirds','exposure','drifts','contact_light')) {
    & $py "tools/$job.py"
    if ($LASTEXITCODE -ne 0) { throw "Проверьте $job" }
}
foreach ($mode in @('walk','dest','traffic','people','flow','birds','outings')) {
    Test-LeninogorskRoute $mode
}
```

У каждого `walk` должно быть `stuck 0`, у скамеек `wrong 0`, в проверке карты `0 invalid`. Ищите разрывы пути, пересечения объектов и чрезмерный сдвиг игрока при переносе. Даже при нулевом коде выхода открывайте логи. Не ослабляйте тест ради успешного прохождения.

## Ракурс и плавность

Пример с Осипенко 5 и мостом у спорткомплекса. Готовые JPEG находятся в `build`. Формат задают `game/main.gd` и `game/nature/climate.gd`. После времени указываются сезон и погода. В примере лето с переменной облачностью. Для сравнения повторите с теми же координатами под новым названием.

```powershell
$env:LN_RENDER_QUALITY = '2'
$views = 'shots=next_os5,16.3~1~2,survey,18.233,66.08,-6.893,9.496,40.294,1.66;next_iron,17.29~1~2,survey,355.11,-170.21,256.36,-.94,59.1,1.58'
Invoke-LeninogorskCheck 'next_views' ($window + @('--resolution','1280x720','--quit-after','2000','--',$views))
$env:LN_BENCH_NAME = 'next_motion'
$env:LN_BENCH_FRAMES = '180'
Invoke-LeninogorskCheck 'next_motion' ($window + @('--resolution','1600x900','--quit-after','6000','--','shots=cadence'))
```

Сравнивайте измерения при одинаковой нагрузке, разрешении и качестве по каждой сцене. Смотрите медиану и редкие замедления. Время одного неподвижного кадра не показывает плавность ходьбы.

Для ручной проверки откройте `play.cmd`. На карте выберите точку и направление. Клавиша M открывает карту, Q — занятия, B — велосипед, V — звонок, G — отдых на траве, F — рыбалка у воды, E — действие, R — чтение. В читалке Ctrl+O открывает локальный TXT, FB2 или EPUB без защиты. Проверьте посадку на велосипед, поворот, спуск, выход из занятия, телепортацию и возвращение к книге.
