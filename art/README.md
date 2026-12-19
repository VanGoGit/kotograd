# Мастерская Котограда

Откройте **Kotograd.blend** в Blender. На переднем плане собрана площадь с мэром, а за ней рядами разложены варианты деревьев, пляжной мебели и мордочек. Нажмите `F12`, чтобы увидеть площадь с камеры. Файл подготовлен в Blender 5.3.1.

## Как поправить модель вручную

1. Выберите объект, например `townhall`. Для окон есть отдельный `townhall_glass`. Геометрию правьте в Edit Mode, окраску — в Vertex Paint на слое `Paint`. У окон в альфа-канале хранится номер секции для вечерней подсветки.
2. Сохраните имена и локальное начало координат. Положение на витрине можно менять свободно. Для переноса, поворота или масштабирования геометрии в самой игре меняйте вершины в Edit Mode. У второй руки и ноги мэра общая сетка с первой. В игре части персонажа собираются и анимируются отдельно.
3. Сохраните файл, затем из корня проекта выполните команды ниже. Укажите путь к программе, если она не добавлена в PATH.

```powershell
blender -b --factory-startup --disable-autoexec --python-exit-code 1 art/Kotograd.blend --python art/blender/studio.py -- --export-only
godot --headless --path . --import
godot --headless --path . -s res://tests/terrain_test.gd
godot --headless --path . -s res://tests/people_test.gd
godot --headless --path . -s res://tests/face_test.gd
godot --headless --path . -s res://tests/activity_test.gd
```

Экспортируются только объекты со свойством `game_asset`. Подставка, камера и дубли лап остаются в мастерской. Готовый **assets/promenade.glb** хранится в Git. Godot использует его и при локальной сборке, и на GitHub Pages. Папку `art` из игры исключает `.gdignore`.

## Как изменить стиль

Тонкие контуры котов, мебели и зданий рисует игровая камера. В `scripts/harbor/outlines.gdshader` линии проходят по перепадам глубины и исчезают вдали. В Blender видна только заливка и детали рисунка. При экспорте сохраните альфа-канал слоя `Paint`. Он отмечает группы вершин, которые двигаются вместе, например усы и кончики ушей.

Мимикой управляют `people_face.gd` и `people_face.gdshader`, позами мэра и котиков — `people_actor.gd`. Модель когтеточки собирается в `art/blender/scratcher.py`. При изменении размеров мебели проверьте положение лап в `activity.gd`. За анимацию фонтана и часов отвечает `terrain_square.gdshader`, за цветовые пятна на фасадах и машинах — `cel.gdshader`, за растительность — `terrain_palm.gdshader` и `terrain_verge.gdshader`. Небо и море заданы в `pacific.gdshader` и `terrain_sea.gdshader`.

## Как пересобрать исходную сцену

**Команда ниже перезапишет Kotograd.blend и ручные правки в нём.** Для экспорта внесённых вручную изменений используйте предыдущую команду с `--export-only`.

```powershell
blender -b --factory-startup --disable-autoexec --python-exit-code 1 --python art/blender/studio.py
```

В папке `blender` за персонажей отвечает `cats.py`, за архитектуру — `houses.py`, за причал — `jetty.py`, за озеленение и уличную мебель — `park.py`. Объекты собираются через `kit.py` в метрах. Ось Y направлена вверх, фасад обращён к +Z, как в Godot. Геометрия каждой детали и её краски хранятся в одной сетке. Импортёр `scripts/harbor/blender_import.gd` подготавливает цвета к отрисовке в WebGL. Расцветки домов и котов подбираются в `terrain_models.gd` и `people_actor.gd`.
