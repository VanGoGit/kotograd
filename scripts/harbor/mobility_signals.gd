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


func _rebuild() -> void:
	_version = world.objs_version
	_signals.clear()
	_gates.clear()
	for i in world.junctions:
		for side in 4:
			var t: Vector2i = Vector2i(i % D.W, i / D.W) + APPROACHES[side]
			if not world.is_drivable(t.x, t.y):
				continue
			var corner := Transform3D(Basis(Vector3.UP, side * PI / 2), stage.cell(i))
			var pose := corner.translated_local(Vector3(1.34, 0, 1.34))
			_static.draw("traffic", pose)
			_signals.append([pose, i, side % 2 == 1])
	for i in world.crossings:
		var x: int = i % D.W
		var y: int = i / D.W
		var horizontal: bool = world.is_rail(x - 1, y) or world.is_rail(x + 1, y)
		for k in 2:
			var pose := Transform3D(Basis(Vector3.UP, k * PI + (0.0 if horizontal else PI / 2)), stage.cell(i))
			pose = pose.translated_local(Vector3(-1.245, 0, 1.11))
			_static.draw("gate", pose)
			_gates.append([pose, i, 0.0 if world.transit.closed.has(i) else 1.411])
	for ramp in world.ramps:
		var d: Vector2i = ramp[1]
		var pose := Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), stage.cell(ramp[0]))
		_static.draw("ramp", pose.translated_local(Vector3(-1.407, 0, 0.77)))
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
