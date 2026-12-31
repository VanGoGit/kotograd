# Запуск и сборка

[Страница игры](../README.md) · [Путеводитель](guide.md) · [Мастерская Котограда](../art/README.md)

## Запуск в редакторе

Откройте [project.godot](../project.godot) в Godot и нажмите **F5**. Игра стартует с [заставки](../scenes/loading.tscn), затем загружает [город](../scenes/harbor.tscn).

Котиков, центральную площадь, городские службы и транспорт сделали в Blender. В [мастерской](../art/README.md) можно узнать, как изменить модели города, [объёмные значки и кнопки](../art/README.md#как-изменить-интерфейс).

## Веб-версия

Для локальной сборки нужны Godot, шаблоны экспорта той же версии и Python 3 для запуска сервера. Локальная сборка проверена на Godot 4.8, [сайт](https://vangogit.github.io/kotograd/) собирается на Godot 4.7.2.

Выполните команды из корня проекта. Если `godot` отсутствует в `PATH`, укажите полный путь к исполняемому файлу.

### macOS и Linux

```sh
(
    set -e
    mkdir -p build/3d
    touch build/.gdignore
    godot --headless --path . --import
    for test in tests/*_test.gd; do
        godot --headless --path . -s "res://$test"
    done
    godot --headless --path . --export-release "Web" build/3d/index.html
    python3 play_3d.py
)
```

### Windows

Если веб-версия уже собрана в `build/3d`, запустите [play-3d.cmd](../play-3d.cmd). Для сборки с нуля используйте PowerShell.

```powershell
New-Item -ItemType Directory -Force build/3d
New-Item -ItemType File -Force build/.gdignore
godot --headless --path . --import
if ($LASTEXITCODE) { throw "Ошибка импорта" }
foreach ($test in (Get-ChildItem tests -Filter '*_test.gd')) {
    godot --headless --path . -s "res://tests/$($test.Name)"
    if ($LASTEXITCODE) { throw $test.Name }
}
godot --headless --path . --export-release "Web" build/3d/index.html
if ($LASTEXITCODE) { throw "Ошибка экспорта" }
python play_3d.py
```

Игра откроется [в браузере](http://127.0.0.1:8063/). Для остановки сервера нажмите **Ctrl+C** в терминале или закройте окно сервера.

## Замер производительности большого города

Для сравнения двух версий используйте один и тот же экспорт города v5. Тест загружает временную копию, прогревает сцену на паузе, затем измеряет время обработки кадра скриптами без отрисовки. Шаг времени фиксирован и равен 1/60 секунды. В отчёте `p50` — медиана, в `p95` укладываются 95% кадров. Меньшие значения в миллисекундах лучше.

```powershell
godot --headless --path . -s res://tests/endgame_benchmark.gd -- 1 600 0
godot --headless --path . -s res://tests/endgame_benchmark.gd -- 3 600 271
```

После `--` укажите скорость, число кадров, высоту камеры (0 возле мэра, 271 для обзора острова) и при необходимости путь к JSON. По умолчанию тест ищет локальный файл `saves/san-andreas.json`. Для проверки полного игрового дня на скорости ×3 задайте 7200 кадров.
