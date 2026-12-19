extends RefCounted
## Мэр занимает место в настоящем составе. Его билет живёт только до выхода,
## в списки жителей, работников и в файл города пассажир не добавляется.
const D = preload("res://scripts/defs.gd")
const Shapes = preload("res://scripts/island/shapes.gd")
const I18n = preload("res://scripts/i18n.gd")
var world
var stage
var train = null
var _source := -1
var _target := -1
var _ticket = null
var _cab: MeshInstance3D
var _landing := Vector3.ZERO
var _parent: Node3D


func _init(parent: Node3D, source, scene) -> void:
	world = source
	stage = scene
	_parent = parent


func station(i: int) -> int:
	if i < 0 or i >= world.objs.size() or world.objs[i] == null:
		return -1
	var id: int = world.objs[i].i
	var hub: Dictionary = world.transit.hubs.get(id, {})
	if hub.get("kind") == "rail" and hub.net >= 0 and world.is_ready(id):
		return id
	return -1


func stations(i: int) -> Array:
	var result := []
	var origin := station(i)
	if origin >= 0:
		var here: int = world.transit.hubs[origin].stop
		for dest in world.transit.hubs:
			if world.transit.connected(origin, dest) and world.transit.hubs[dest].stop != here:
				result.append(dest)
	return result


func valid(i: int, to: int) -> bool:
	var origin := station(i)
	var dest := station(to)
	return world.transit.connected(origin, dest) and world.transit.hubs[origin].stop != world.transit.hubs[dest].stop


func start(i: int, to: int) -> String:
	_source = station(i)
	_target = station(to)
	_landing = _exit(_source, stage.mayor.position)
	stage.mayor.position = _landing
	var track: Vector3 = stage.cell(world.transit.hubs[_source].stop)
	stage.mayor.rotation.y = atan2(track.x - _landing.x, track.z - _landing.z)
	# Построенная только что ветка ещё могла не дождаться такта диспетчера.
	if not world.transit.trains.any(func(t): return t.stops.has(_source)):
		world.transit._spawn_trains()
	_wait()
	if world.speed == 0:
		return "Resume the clock to travel" if I18n.lang() == "en" else "Снимите паузу, чтобы поезд отправился"
	if train == null:
		return "Waiting for the train" if I18n.lang() == "en" else "Ждём поезд на платформе"
	return "On board" if I18n.lang() == "en" else "Мэр в поезде"


func _wait() -> void:
	var service = world.transit
	var available = null
	var coming := false
	for tr in service.trains:
		if not tr.stops.has(_source) or not tr.stops.has(_target):
			continue
		var stop: int = tr.stops[tr.si]
		if stop == _source:
			if tr.mode == "move":
				coming = true
				continue
			if tr.passengers.size() >= 24:
				continue
			train = tr
			_ticket = {"home": _source, "state": "in", "at": _source, "trip": {"to": _target, "goal": null}}
			service._board(_ticket)
			train.passengers.append(_ticket)
			return
		if tr.mode == "dwell" and tr.passengers.is_empty() and service._waiting_at(stop).is_empty():
			available = tr
	if coming or available == null:
		return
	# Подача свободного состава к мэру. Разгон, остановки, переезды
	# и выбор следующих станций остаются в Transit._update_train.
	var cur: Vector2i = available.route.back()
	var route = service.rail_route(cur.y * D.W + cur.x, service.hubs[_source].stop)
	if route == null or route.size() < 2:
		return
	available.si = available.stops.find(_source)
	available.route = route
	available.k = 0
	available.prog = 0.0
	available.mode = "move"
	available.arrived = false


func tick(delta: float) -> bool:
	if not valid(_source, _target):
		return false
	if train == null:
		_wait()
		stage.mayor.animate(delta, 0)
		return true
	if _ticket.state == "in":
		_landing = _exit(_ticket.at, _landing)
		return false
	if _ticket.state != "ride" or not world.transit.trains.any(func(t): return is_same(t, train)):
		return false
	if train.mode == "dwell":
		_landing = _exit(train.stops[train.si], _landing)
	return train.stops.has(_target)


func safe_position() -> Vector3:
	if stage.walkable(_landing):
		return stage.at(stage.pixel(_landing))
	return _exit(_source, stage.mayor.position)


func _exit(i: int, fallback: Vector3) -> Vector3:
	if station(i) >= 0:
		for p in world.around(i):
			var spot: Vector3 = stage.cell(p.y * D.W + p.x)
			if not world.is_rail(p.x, p.y) and not world.is_drivable(p.x, p.y) and stage.walkable(spot):
				return spot
		for p in world.around(i):
			var spot: Vector3 = stage.cell(p.y * D.W + p.x)
			if not world.is_rail(p.x, p.y) and stage.walkable(spot):
				return spot
	return fallback


func leave() -> void:
	if train != null:
		for i in train.passengers.size():
			if is_same(train.passengers[i], _ticket):
				train.passengers.remove_at(i)
				break
		train = null
	_ticket = null
	if _cab != null:
		_cab.hide()


func place(pose: Transform3D, delta: float) -> void:
	if _cab == null:
		_cab = _observation_car()
	_cab.transform = pose
	_cab.show()
	stage.mayor.position = pose * Vector3(0, 0.53, 0.125)
	stage.mayor.rotation = pose.basis.get_euler()
	stage.mayor.animate(delta, 0)
	for arm in stage.mayor.arms:
		arm.rotation.x = -0.721
	stage.mayor.tail.hide()


func _observation_car() -> MeshInstance3D:
	# Открытая передняя площадка, чтобы мэра можно было увидеть и сверху.
	var m := Shapes.new()
	var navy := Color("244a75")
	var trim := Color("fff3db")
	var dark := Color("29334a")
	m.box(Vector3(0, 0.309, 0), Vector3(1.981, 0.414, 2.339), navy)
	m.box(Vector3(0, 0.512, 0), Vector3(1.914, 0.041, 2.215), Color("c48c5c"))
	m.box(Vector3(0, 0.73, 1.073), Vector3(1.92, 0.53, 0.196), navy)
	m.box(Vector3(0, 0.931, 1.067), Vector3(1.971, 0.091, 0.242), trim)
	m.box(Vector3(0, 0.693, 1.179), Vector3(0.649, 0.248, 0.054), Color("ffbe37"))
	m.box(Vector3(0, 1.023, -0.849), Vector3(1.912, 1.07, 0.473), navy)
	m.box(Vector3(0, 1.178, -0.816), Vector3(1.928, 0.531, 0.459), Color("336884"))
	m.box(Vector3(0, 1.603, -0.788), Vector3(2.07, 0.116, 0.857), trim)
	for side in [-1, 1]:
		var x: float = side * 0.914
		m.box(Vector3(x, 0.907, 0.21), Vector3(0.079, 0.083, 1.646), trim)
		m.box(Vector3(x, 0.587, 0.21), Vector3(0.134, 0.223, 1.648), navy)
		m.box(Vector3(0.691 * side, 0.69, 1.196), Vector3(0.189, 0.185, 0.071), Color("fffbab"))
		for z in [-0.71, 0.71]:
			m.rod(Vector3(side * 0.768, 0.158, z), Vector3(x, 0.158, z), 0.16, dark, -1, 8)
		for j in 4:
			m.box(Vector3(x, 0.793, j * 0.438 - 0.47), Vector3(0.067, 0.267, 0.071), navy)
	return m.instance(_parent)
