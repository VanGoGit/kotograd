extends RefCounted
## Стойки и въезды обновляются только при перепланировке. Цвета и шлагбаумы
## следуют сигналам той же симуляции, на которых останавливаются машины.
const Batch = preload("res://scripts/harbor/mobility_batch.gd")
const D = preload("res://scripts/defs.gd")
const COLORS := [Color("ff3936"), Color("ffe13c"), Color("3bff9a")]
const APPROACHES := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
var _static: Batch
var _version := -1
var _signals := []
var _gates := []
var world
var stage


func _init(parent: Node3D, source, scene) -> void:
	_static = Batch.new(parent)
	world = source
	stage = scene


func sync(batch: Batch, delta: float) -> void:
	if _version != world.objs_version:
		_rebuild()
	for signal_head in _signals:
		var pose: Transform3D = signal_head[0]
		if not stage.overview and pose.origin.distance_squared_to(stage.focus) > 8100:
			continue
		var state: int = world.light_state(signal_head[1], signal_head[2])
		var lit := pose.translated_local(Vector3(0, 1.599 - 0.164 * state, 0.123))
		batch.draw("light_signal", lit.scaled_local(Vector3(0.134, 0.13, 0.035)), Color.WHITE, COLORS[state])
	for gate in _gates:
		var pose: Transform3D = gate[0]
		var closed: bool = world.transit.closed.has(gate[1])
		gate[2] = move_toward(gate[2], 0.0 if closed else 1.411, delta * 5.2)
		var beam := pose.translated_local(Vector3(0, 0.638, 0.174)).rotated_local(Vector3.BACK, gate[2])
		batch.draw("boom", beam)
		if closed:
			var x := 0.119 if int(world.anim_time * 4) % 2 else -0.119
			var flash := pose.translated_local(Vector3(x, 0.982, 0.114))
			batch.draw("light_signal", flash.scaled_local(Vector3(0.142, 0.142, 0.027)), Color.WHITE, COLORS[0])


# Одна расстановка для отрисовки и пешеходов. Смещения от центра клетки.
static func each_post(w, place: Callable) -> void:
	for i in w.junctions:
		for side in 4:
			var t: Vector2i = Vector2i(i % D.W, i / D.W) + APPROACHES[side]
			if not w.is_drivable(t.x, t.y):
				continue
			place.call("traffic", i, side * PI / 2, Vector3(1.34, 0, 1.34), side % 2 == 1)
	for i in w.crossings:
		var x: int = i % D.W
		var y: int = i / D.W
		var horizontal: bool = w.is_rail(x - 1, y) or w.is_rail(x + 1, y)
		for k in 2:
			place.call("gate", i, k * PI + (0.0 if horizontal else PI / 2), Vector3(-1.245, 0, 1.11), false)
	for ramp in w.ramps:
		var d: Vector2i = ramp[1]
		place.call("ramp", ramp[0], atan2(d.x, d.y), Vector3(-1.407, 0, 0.77), false)


func _post(kind: String, i: int, yaw: float, offset: Vector3, horizontal: bool) -> void:
	var pose := Transform3D(Basis(Vector3.UP, yaw), stage.cell(i)).translated_local(offset)
	_static.draw(kind, pose)
	if kind == "traffic":
		_signals.append([pose, i, horizontal])
	elif kind == "gate":
		_gates.append([pose, i, 0.0 if world.transit.closed.has(i) else 1.411])


func _rebuild() -> void:
	_version = world.objs_version
	_signals.clear()
	_gates.clear()
	each_post(world, _post)
	for home in world.stats.get("houses", []):
		var roads: Array = world.paths.driveways(home)
		if roads.is_empty():
			continue
		var entry: Array = roads[0]
		for road in roads:
			if road[2] == Vector2i.DOWN:
				entry = road
				break
		_apron(entry[0], entry[2], entry[1], false)
	for lot in world.stats.get("lots", []):
		var obj = world.objs[lot]
		if obj == null:
			continue
		var remaining := 2 if obj.w > 1 else 1
		for road in world.paths.driveways(lot):
			if road[1] >= 0:
				continue
			_apron(road[0], road[2], -1, true)
			remaining -= 1
			if remaining == 0:
				break
	_static.flush()


func _apron(i: int, d: Vector2i, path: int, lot: bool) -> void:
	var pose := Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), stage.cell(i))
	pose = pose.translated_local(Vector3(0, 0.075, 1.359))
	_static.draw("entrance" if lot else "driveway", pose.scaled_local(Vector3(1 if lot else 0.73, 1, 0.862)))
	if path >= 0:
		pose.origin = stage.cell(path) + Vector3.UP * 0.044
		_static.draw("driveway", pose.scaled_local(Vector3(0.73, 1, 3.2)))
