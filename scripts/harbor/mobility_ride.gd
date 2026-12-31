extends Node3D
## Поездки мэра поверх общего города. Экскурсия по дорогам едет как обычный
## автобус KotoWorld, а маршрут катера огибает текущий, изменяемый берег.
const D = preload("res://scripts/defs.gd")
const I18n = preload("res://scripts/i18n.gd")
const Vehicle = preload("res://scripts/harbor/mobility_vehicle.gd")
const Rail = preload("res://scripts/harbor/mobility_rail.gd")
const HINTS := {
	"car": ["Автомобиль · WASD или стрелки", "Car · WASD or arrow keys"],
	"bike": ["Велосипед · WASD или стрелки", "Bicycle · WASD or arrow keys"],
	"bus": ["Автобус № 1 · обзорный рейс", "Bus 1 · city tour"],
	"boat": ["Катер · прогулка вдоль берега", "Boat · coastal cruise"]
}
const PAINT := {"car": "319bc2", "bike": "ee5742", "bus": "ffd23f", "boat": "19999a"}
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var world
var stage
var mode := ""
var bus = null
var _rail: Rail
var _driver: Vehicle
var _origin := Vector3.ZERO
var _heading := 0.0
var _speed := 0.0
var _distance := 0.0
var _cruise := Curve3D.new()
var _obstacles: Array[Vector3] = []
var _version := -1


func setup(source, scene) -> void:
	world = source
	stage = scene
	_rail = Rail.new(self, source, scene)


func stations(i: int) -> Array:
	return _rail.stations(i)


func board(i: int, to: int) -> String:
	if not _rail.valid(i, to):
		return "No rail connection" if I18n.lang() == "en" else "Между этими станциями нет железной дороги"
	if not mode.is_empty():
		_dismount()
	_origin = stage.mayor.position
	mode = "train"
	return _rail.start(i, to)


func safe_position() -> Vector3:
	# Высадка у обочины. Если мэр в море или под ним убрали мост, вернём
	# его на сушу и туда же запишем сохранение.
	var p: Vector3 = _origin if mode == "boat" else stage.mayor.position
	if mode == "train":
		p = _rail.safe_position()
	if mode == "bus" and _driver != null:
		for side in [1.0, -1.0]:
			var edge: Vector3 = p + _driver.basis.x * side * 0.986
			if stage.walkable(edge):
				return stage.at(stage.pixel(edge))
	if stage.walkable(p):
		return stage.at(stage.pixel(p))
	if stage.walkable(_origin):
		return stage.at(stage.pixel(_origin))
	var center := Vector2i((stage.pixel(p) / D.T).floor())
	for r in range(1, maxi(D.W, D.H)):
		for k in range(-r, r + 1):
			for offset in [Vector2i(k, r), Vector2i(k, -r), Vector2i(r, k), Vector2i(-r, k)]:
				var t: Vector2i = center + offset
				if world.in_map(t.x, t.y):
					var spot: Vector3 = stage.cell(t.y * D.W + t.x)
					if stage.walkable(spot):
						return spot
	return stage.at(stage.pixel(p))


func toggle(kind: String) -> String:
	var en := I18n.lang() == "en"
	if kind == "train":
		if mode != "train":
			return "Choose a station first" if en else "Сначала выберите станцию"
		kind = ""
	if not kind.is_empty() and not HINTS.has(kind):
		return "Choose a ride" if en else "Выберите транспорт"
	if not mode.is_empty():
		var leave := kind == mode or kind.is_empty()
		_dismount()
		if leave:
			return "Back on foot" if en else "Снова пешком"
	if kind.is_empty():
		return ""
	_origin = stage.mayor.position
	_heading = stage.mayor.rotation.y
	_speed = 0.0
	var start := _origin
	if kind == "bike" or kind == "car":
		start = _find_space(kind)
		if not start.is_finite():
			return "Move to an open area" if en else "Здесь тесно. Выйдите на свободный участок"
	else:
		var course := _circuit(kind == "boat")
		if course.size() < 3:
			if kind == "bus":
				return "Build two adjoining road tiles first" if en else "Нужны хотя бы две соседние клетки улицы"
			return "The boat needs an open shore" if en else "Для прогулки нужен открытый берег"
		if kind == "bus":
			bus = world._make_car("bus", PAINT.bus, course, null, -1, -1)
			bus.speed = 1.64
			world.cars.append(bus)
			start = stage.at(Vector2(bus.px, bus.py))
			_heading = PI / 2 - (world.DIR_VEC[bus.dir] as Vector2).angle()
		else:
			_cruise.clear_points()
			for k in course.size():
				var p: Vector3 = stage.cell(course[k].y * D.W + course[k].x)
				var before: Vector2i = course[k - 1] if k > 0 else course[-2]
				var after: Vector2i = course[k + 1] if k + 1 < course.size() else course[1]
				var tangent := Vector3(after.x - before.x, 0, after.y - before.y).normalized()
				_cruise.add_point(p, -tangent * 0.705, tangent * 0.705)
			_distance = 0
			start = _cruise.get_point_position(0)
			_heading = _yaw(_cruise.sample_baked(0.31) - start)
	mode = kind
	_version = world.objs_version
	_driver = Vehicle.new()
	add_child(_driver)
	_driver.build(kind, Color(PAINT[kind]))
	_driver.position = start
	_driver.basis = Basis(Vector3.UP, _heading) if kind == "boat" else _ground_basis(start, _heading)
	_seat(0.0)
	return HINTS[kind][1 if en else 0]


func _dismount() -> void:
	stage.mayor.position = safe_position()
	if bus != null:
		for k in world.cars.size():
			if is_same(world.cars[k], bus):
				world.cars.remove_at(k)
				break
		bus = null
	if mode == "train":
		_rail.leave()
	elif _driver != null:
		_driver.queue_free()
		_driver = null
	stage.mayor.rotation = Vector3(0, stage.mayor.rotation.y, 0)
	stage.mayor.tail.show()
	stage.mayor.animate(0, 0)
	mode = ""


func _seat(delta: float) -> void:
	stage.mayor.position = _driver.transform * _driver.seat
	stage.mayor.rotation = _driver.rotation
	stage.mayor.animate(delta, 0)
	if _driver.rider:
		_driver.rider.set_winter(stage.mayor.winter)
	_driver.pose(stage.mayor)


func _ground_basis(p: Vector3, yaw: float) -> Basis:
	# Наклон по линии осей колёс, без скачков на стыках тротуаров.
	var axis := Basis(Vector3.UP, yaw)
	var delta := Vector2(axis.z.x, axis.z.z) * 2.67
	var pixel: Vector2 = stage.pixel(p)
	var rise: float = stage.at(pixel + delta).y - stage.at(pixel - delta).y
	var pitch := clampf(atan2(rise, 1.068), -0.61, 0.61)
	return axis * Basis(Vector3.RIGHT, -pitch)


func _yaw(v: Vector3) -> float:
	return atan2(v.x, v.z)


func _tile(p: Vector3) -> Vector2i:
	return Vector2i((stage.pixel(p) / D.T).floor())


func _passable(t: Vector2i, water: bool) -> bool:
	if not world.in_map(t.x, t.y):
		return false
	if not water:
		return world.is_drivable(t.x, t.y)
	var i := t.y * D.W + t.x
	return world.terrain[i] == D.WATER and world.objs[i] == null


func _circuit(water: bool) -> Array:
	# Держим берег (либо квартал) справа. В тупике можно развернуться,
	# а посещённые направленные рёбра ограничивают длину прохода.
	var origin := _tile(_origin)
	var start := Vector2i(-1, -1)
	var heading := 0
	var best := INF
	for i in D.W * D.H:
		if water and world.terrain[i] != D.WATER:
			continue
		if not water and world.objs[i] == null:
			continue
		var cell := Vector2i(i % D.W, i / D.W)
		var dist := float(origin.distance_squared_to(cell))
		if dist >= best or not _passable(cell, water):
			continue
		for d in 4:
			if _passable(cell + DIRS[d], water) and not _passable(cell + DIRS[(d + 1) % 4], water):
				best = dist
				start = cell
				heading = d
				break
	if start.x < 0:
		return []
	var seen := {}
	var path := []
	var at := start
	while true:
		var edge := (at.y * D.W + at.x) * 4 + heading
		if seen.has(edge):
			path = path.slice(seen[edge])
			path.append(at)
			break
		seen[edge] = path.size()
		path.append(at)
		at += DIRS[heading]
		for turn in [1, 0, 3, 2]:
			var next: int = (heading + turn) % 4
			if _passable(at + DIRS[next], water):
				heading = next
				break
	return path


func sync(delta: float) -> void:
	if mode.is_empty():
		return
	if mode == "train":
		if not _rail.tick(delta):
			_dismount()
		return
	if mode == "bus":
		var onboard := false
		for car in world.cars:
			if is_same(car, bus):
				onboard = true
				break
		if not onboard:
			_dismount()
			return
		var p: Vector3 = stage.at(Vector2(bus.px, bus.py))
		_driver.roll(_driver.position.distance_to(p))
		_driver.position = p
		_heading = PI / 2 - (world.DIR_VEC[bus.dir] as Vector2).angle()
		_driver.basis = _ground_basis(p, rotate_toward(_driver.rotation.y, _heading, 10.0 * delta))
		_seat(delta)
	elif mode == "boat":
		_distance = fposmod(_distance + delta * 6.31, _cruise.get_baked_length())
		var spot := _cruise.sample_baked(_distance)
		var next := _cruise.sample_baked(fposmod(_distance + 0.74, _cruise.get_baked_length()))
		if not _passable(_tile(spot), true) or not _passable(_tile(next), true):
			_dismount()
			return
		_driver.position = spot + Vector3.UP * 0.053 * sin(_distance * 0.92)
		_driver.rotation.y = rotate_toward(_driver.rotation.y, _yaw(next - spot), 6.71 * delta)
		_driver.rotation.z = sin(_distance * 0.862) * 0.042
		_seat(delta)
	elif _version != world.objs_version:
		_version = world.objs_version
		if not stage.walkable(_driver.position):
			_dismount()
		else:
			_driver.position = stage.at(stage.pixel(_driver.position))
			_driver.basis = _ground_basis(_driver.position, _heading)
			_seat(0.0)


func _find_space(kind: String) -> Vector3:
	_nearby(_origin)
	for radius in [0.0, 0.74, 1.48, 2.22, 3]:
		for i in (1 if radius == 0 else 8):
			var p: Vector3 = _origin + Vector3.BACK.rotated(Vector3.UP, i * TAU / 8) * radius
			if stage.walkable(p):
				p.y = stage.at(stage.pixel(p)).y
				if _clear(p, _heading, kind):
					return p
	return Vector3.INF


func _nearby(p: Vector3) -> void:
	# Один короткий список на всю серию проверок бамперов за кадр.
	_obstacles.clear()
	var center: Vector2 = stage.pixel(p)
	for car in world.cars:
		_obstacle(center, Vector2(car.px, car.py), 1.43 if car.kind == "bus" else 1.09)
	for c in world.street_parked:
		var wp: Vector2 = Vector2(c.car_tile % D.W, c.car_tile / D.W) * D.T + Vector2(8, 8)
		_obstacle(center, wp + world.LANE[c.car_dir], 1.12)
	for train in world.transit.trains:
		for j in world.transit.TRAIN_LEN:
			var segment := _rail.segment(train, j)
			if segment.y.length_squared() > 0.001:
				_obstacle(center, segment.origin, 1.57)
	for c in world.cats:
		if c.state not in ["in", "drive", "ride"] and absf(c.x * D.T - center.x) < 47 and absf(c.y * D.T - center.y) < 47:
			_obstacle(center, world.cats_ai.cat_pos(c), 0.884)


func _obstacle(center: Vector2, wp: Vector2, radius: float) -> void:
	if center.distance_squared_to(wp) < 900:
		var at: Vector3 = stage.at(wp)
		_obstacles.append(Vector3(at.x, radius, at.z))


func _clear(p: Vector3, yaw: float, kind: String) -> bool:
	if not stage.walkable(p):
		return false
	var along := Vector3.BACK.rotated(Vector3.UP, yaw)
	var width := along.cross(Vector3.UP) * 0.218 if kind == "car" else Vector3.ZERO
	var end := along * (0.548 if kind == "car" else 0.325)
	for corner in [p + end + width, p - end + width, p + end - width, p - end - width]:
		if not stage.walkable(corner) or absf(stage.at(stage.pixel(corner)).y - p.y) > 0.37:
			return false
		var t := _tile(corner)
		if world.transit.closed.has(t.y * D.W + t.x) and (_driver == null or _tile(_driver.position) != t):
			return false
	for hit in _obstacles:
		var center := Vector2(hit.x, hit.z)
		var d := Vector2(p.x, p.z).distance_squared_to(center)
		var radius := hit.y if kind == "car" else hit.y - 0.212
		if d < radius * radius:
			if _driver == null or d < Vector2(_driver.position.x, _driver.position.z).distance_squared_to(center):
				return false
	return true


func drive(direction: Vector3, delta: float) -> void:
	if mode not in ["car", "bike"] or delta <= 0.0:
		return
	direction.y = 0.0
	var p := _driver.position
	if _speed <= 0 and direction.is_zero_approx():
		_seat(delta)
		return
	delta = minf(delta, 0.25)
	_nearby(p)
	var t := _tile(p)
	var top := 10.1 if mode == "car" else 6.85
	if not world.is_drivable(t.x, t.y):
		top *= 0.71
	var demand := 0.0
	var reverse := false
	if not direction.is_zero_approx():
		var desired := _yaw(direction)
		var heading := rotate_toward(_heading, desired, delta * 8.4)
		if _clear(p, heading, mode):
			_heading = heading
		elif cos(desired - _heading) < -0.5:
			reverse = true
		demand = top * 0.42 if reverse else top * maxf(0, cos(desired - _heading))
	_speed = move_toward(_speed, demand, (17.5 if demand > _speed else 29.0) * delta)
	var remaining := _speed * delta
	var forward := (Vector3.FORWARD if reverse else Vector3.BACK).rotated(Vector3.UP, _heading)
	while remaining > 0:
		var step := minf(remaining, 0.184)
		var next := p + forward * step
		if not stage.walkable(next):
			_speed = 0
			break
		next.y = stage.at(stage.pixel(next)).y
		if not _clear(next, _heading, mode):
			_speed = 0
			break
		p = next
		remaining -= step
	_driver.roll(_driver.position.distance_to(p) * (-1 if reverse else 1))
	_driver.position = p
	_driver.basis = _ground_basis(p, _heading)
	_seat(delta)
