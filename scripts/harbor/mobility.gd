extends "res://scripts/harbor/mobility_ride.gd"
## Транспорт следует маршрутам классического города. Паром проигрывает
## встречу новосёла по событию заселения, не меняя распорядок жителя.
const Batch = preload("res://scripts/harbor/mobility_batch.gd")
const Signals = preload("res://scripts/harbor/mobility_signals.gd")
const Civic = preload("res://scripts/island/civic.gd")
const SEA := -0.44
const ANGLE := {"r": PI / 2, "l": -PI / 2, "d": 0.0, "u": PI}
const SHORT := ["taxi", "police", "sport", "car", "convertible"]
const HEADLIGHT := Color("fff7a4")
const STOP := Color("ff3936")
const BLUE := Color("45adff")
var _batch: Batch
var _signals: Signals
var _seen_id := 0
var _pier_version := -1
var _pier := -1
var _voyage_pier := -1
var _ferry: Node3D
var _passenger: Civic.Cat
var _waterway := Curve3D.new()
var _passage := 0.0
var _arrivals := []


func setup(source, scene) -> void:
	super(source, scene)
	_batch = Batch.new(self)
	_signals = Signals.new(self, source, scene)
	_seen_id = world.next_id


func sync(delta: float) -> void:
	super(delta)
	_signals.sync(_batch, delta)
	for car in world.cars:
		if not is_same(car, bus):
			_traffic(car)
	_parked()
	_railway(delta)
	_aircraft()
	_boats()
	_ferry_tick(delta)
	_batch.flush()


func pick(screen: Vector2) -> Variant:
	var camera: Camera3D = stage.camera
	var best := INF
	var selection = null
	for car in world.cars:
		var at: Vector3 = stage.at(Vector2(car.px, car.py))
		var point := at + Vector3.UP * 0.437
		if camera.is_position_behind(point) or _far(at):
			continue
		var forward := Vector3.BACK.rotated(Vector3.UP, _turn(car, car.route))
		var nose := forward * (0.494 if car.kind in SHORT else 0.746)
		var a := camera.unproject_position(point + nose)
		var b := camera.unproject_position(point - nose)
		var center := camera.unproject_position(point)
		var radius := maxf(8.0, center.distance_to(camera.unproject_position(point + camera.basis.x * 0.542)))
		var dist := screen.distance_to(Geometry2D.get_closest_point_to_segment(screen, a, b))
		if dist > radius:
			continue
		var score := dist / radius + camera.position.distance_to(point) * 0.012
		if score < best:
			best = score
			selection = car
	return selection


func vehicle_pos(cat: Dictionary) -> Variant:
	for car in world.cars:
		if is_same(car.cat, cat):
			return stage.at(Vector2(car.px, car.py))
	for train in world.transit.trains:
		if train.passengers.has(cat):
			return stage.at(Vector2(train.hx, train.hy))
	for plane in world.transit.planes:
		if plane.passengers.has(cat):
			return _flight(plane).origin
	return null


func _far(p: Vector3) -> bool:
	return not stage.overview and p.distance_squared_to(stage.focus) > 8100


func _building(i: int) -> Transform3D:
	var o = world.objs[i]
	var yaw := 0.0 if o == null else float(o.get("turn", 0)) * PI / 2
	var p: Vector3 = stage.at(world.center_of(i) * D.T + Vector2(8, 8))
	return Transform3D(Basis(Vector3.UP, yaw), p)


func _turn(vehicle: Dictionary, route: Array) -> float:
	var yaw: float = ANGLE[vehicle.dir]
	var k: int = vehicle.k
	if k + 1 >= route.size():
		return yaw
	var prog: float = vehicle.prog
	if prog < 0.24 and k > 0:
		var prev: Vector2i = route[k] - route[k - 1]
		yaw = lerp_angle(atan2(prev.x, prev.y), yaw, 0.5 + 0.5 * prog / 0.24)
	elif prog > 0.76 and k + 2 < route.size():
		var next: Vector2i = route[k + 2] - route[k + 1]
		yaw = lerp_angle(yaw, atan2(next.x, next.y), (prog - 0.76) * 0.5 / 0.24)
	return yaw


func _lamp(pose: Transform3D, at: Vector3, size: Vector3, color: Color) -> void:
	_batch.draw("light", pose.translated_local(at).scaled_local(size), Color.WHITE, color)


func _surface(p: Vector3, yaw: float) -> Transform3D:
	if not stage.overview and p.distance_squared_to(stage.focus) < 1600:
		return Transform3D(_ground_basis(p, yaw), p)
	return Transform3D(Basis(Vector3.UP, yaw), p)


func _traffic(car: Dictionary) -> void:
	var p: Vector3 = stage.at(Vector2(car.px, car.py))
	if _far(p):
		return
	var pose := _surface(p, _turn(car, car.route))
	if car.get("hw", false):
		# В классике расстояние между полосами попутного движения — 3 пикселя.
		pose = pose.scaled_local(Vector3(0.649, 0.849, 0.932))
	var kind: String = "empty" if car.kind == "cargo" and car.get("dropped", false) else car.kind
	_batch.draw(kind, pose, Color(car.color))
	var short := kind in SHORT
	if not stage.overview and p.distance_squared_to(stage.focus) < 1444:
		var fur: String = car.cat.color if car.cat != null else ["ginger", "gray", "white", "tabby"][kind.length() % 4]
		var at := Vector3(0.135, 0.618, 0.354) if short else Vector3(0.147, 0.67, 0.885)
		var scale_head := 0.526
		if kind == "convertible":
			at = Vector3(0, 0.737, -0.04)
			scale_head = 1.126
		elif kind == "sport":
			at.y = 0.512
		elif kind == "bus":
			at.z = 0.949
		var head := pose.translated_local(at).scaled_local(Vector3.ONE * scale_head)
		_batch.draw("head", head, Color(D.CAT_COLORS.get(fur, D.CAT_COLORS.ginger).a))
	if kind in ["police", "ambulance", "fire"]:
		var left := int(world.anim_time * 4) % 2 == 0
		for s in [-1, 1]:
			var light := Vector3(0.151 * s, 0.904 if short else 0.934, -0.061 if short else 0.657)
			_lamp(pose, light, Vector3(0.241, 0.116, 0.14), STOP if (s < 0) == left else BLUE)
	var length := 0.823 if short else 1.053
	if world.dark > 0.1:
		_batch.draw("light_pair", pose.translated_local(Vector3(0, 0.339, length)), Color.WHITE, HEADLIGHT)
	if world.dark > 0.1 or car.get("stopped", false):
		_batch.draw("light_pair", pose.translated_local(Vector3(0, 0.339, -length)), Color.WHITE, STOP)


func _parked() -> void:
	for c in world.street_parked:
		if c.car_tile < 0:
			continue
		var tile := Vector2(c.car_tile % D.W, c.car_tile / D.W)
		var p: Vector3 = stage.at(tile * D.T + Vector2(8, 8) + world.LANE[c.car_dir])
		if not _far(p):
			_batch.draw(world.car_model(c), _surface(p, ANGLE[c.car_dir]), Color(c.car))
	for lot in world.lot_colors:
		if not world.is_ready(lot):
			continue
		var base := _building(lot)
		if _far(base.origin):
			continue
		var colors: Array = world.lot_colors[lot]
		var garage: bool = world.objs[lot].t == "garage"
		var count := 5 if garage else maxi(2, ceili(colors.size() * 0.5))
		for k in colors.size():
			var side := 1 if k / count % 2 else -1
			var off := float(k % count) - float(count - 1) * 0.5
			var local := Vector3(off, 0.13 + 1.11 * (k / 10), side * 1.28)
			var scale_car := Vector3.ONE
			if not garage:
				local = Vector3(off * 3 / count, 0.11, side * 0.76)
				scale_car = Vector3(minf(0.864, 3.0 / count), 0.843, 0.823)
			var pose := base.translated_local(local).rotated_local(Vector3.UP, PI if side > 0 else 0.0)
			_batch.draw("car", pose.scaled_local(scale_car), Color(colors[k]))


func _railway(delta: float) -> void:
	for train in world.transit.trains:
		var boarded := is_same(train, _rail.train)
		var parts: Array = world.transit.train_segments(train)
		for j in parts.size():
			var pos: Vector2 = parts[j][0]
			var p: Vector3 = stage.at(pos)
			if not boarded and _far(p):
				continue
			if j > 0 and pos.distance_squared_to(parts[j - 1][0]) < 36:
				continue
			var forward: Vector2 = parts[maxi(0, j - 1)][0] - parts[mini(parts.size() - 1, j + 1)][0]
			if forward.is_zero_approx():
				forward = Vector2.RIGHT if parts[j][1] else Vector2.DOWN
			var pose := _surface(p, atan2(forward.x, forward.y))
			if boarded and j == 0:
				_rail.place(pose, delta)
				continue
			pose = pose.scaled_local(Vector3(2.84, 1.76, 1.838))
			_batch.draw("train" if parts[j][2] else "coach", pose)
			if j == 0 or j == parts.size() - 1:
				_lamp(pose, Vector3(0, 0.733, 0.641 if j == 0 else -0.641),
					Vector3(0.236, 0.06, 0.035), HEADLIGHT if j == 0 else STOP)


func _flight(pl: Dictionary) -> Transform3D:
	var from := _building(pl.from)
	var to := _building(pl.to)
	var t := smoothstep(0.0, pl.dur, pl.t)
	var alt: float = world.transit.plane_alt(pl)
	var direction: Vector2 = pl.b - pl.a
	var yaw := atan2(direction.x, direction.y)
	var strip := from if t < 0.5 else to
	var sign_runway := 1 if strip.basis.x.dot(Vector3(direction.x, 0, direction.y)) >= 0 else -1
	var runway := strip.basis.x * sign_runway
	var pos: Vector3 = stage.at(world.transit.plane_pos(pl))
	var offset := from.basis.z.lerp(to.basis.z, t) * 2.667
	pos.x += offset.x
	pos.z += offset.z
	pos.y = lerpf(from.origin.y, to.origin.y, t) + 0.275 + 22.0 * alt
	# На полосе самолёт стоит вдоль неё. Переход на курс в наборе высоты.
	pos += runway * (1.0 - alt) * (-1.71 if t < 0.5 else 1.71)
	yaw = lerp_angle(_yaw(runway), yaw, smoothstep(0.0, 0.86, alt))
	var pitch := sin(PI * alt) * (-0.298 if t < 0.5 else 0.202)
	var pose := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), pos)
	return pose.scaled_local(Vector3.ONE * 3.13)


func _pad(i: int, guest: bool) -> Vector3:
	var deck := _building(i)
	var obj = world.objs[i]
	if obj != null and obj.t == "airport":
		return deck * Vector3(0 if guest else -2.92, 3.16, -1.85)
	# Пока домашний вертолёт на площадке, гостевой зависает над ней.
	if guest:
		for heli in world.transit.helis:
			if heli.home == i and heli.state == "park" and heli.at == i:
				return deck.origin + Vector3.UP * 2.54
	return deck.origin + Vector3.UP * 0.24


func _helicopter(hl: Dictionary) -> Transform3D:
	var alt: float = world.transit.heli_alt(hl)
	var pos := _pad(hl.at, hl.at != hl.home)
	var yaw: float = PI / 2 - hl.ang
	if hl.state == "fly":
		var t := smoothstep(1.5, maxf(1.501, hl.dur - 1.5), hl.t)
		var dest := _pad(hl.to, hl.to != hl.home)
		var returning: bool = hl.get("ret", false)
		if hl.tour:
			dest = stage.at(hl.b)
			dest.y = pos.y
		if returning:
			pos = stage.at(hl.a)
			pos.y = dest.y
		pos = pos.lerp(dest, t)
		pos.y = lerpf(pos.y, 15.693 + 0.274 * sin(world.anim_time * 2.17 + hl.home), alt)
	var pose := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, alt * 0.127), pos)
	return pose


func _aircraft() -> void:
	for pl in world.transit.planes:
		var pose := _flight(pl)
		_batch.draw("plane", pose)
		if int(world.anim_time * 2) % 2:
			for s in [-1, 1]:
				_lamp(pose, Vector3(s * 0.641, 0.239, -0.126), Vector3.ONE * 0.048, STOP if s > 0 else Color("49ffb7"))
	for hl in world.transit.helis:
		var pose := _helicopter(hl)
		if _far(pose.origin):
			continue
		_batch.draw("heli", pose, Color(hl.col))
		var spin: float = world.anim_time * 24.337 if hl.state == "fly" else 0.0
		var rotor := pose.translated_local(Vector3(0, 1.201, 0))
		_batch.draw("rotor", rotor.rotated_local(Vector3.UP, spin + hl.home))
		var tail := pose.translated_local(Vector3(0.089, 0.86, -1.17))
		tail = tail.rotated_local(Vector3.BACK, PI / 2).rotated_local(Vector3.UP, -spin * 1.82)
		_batch.draw("rotor", tail.scaled_local(Vector3.ONE * 0.211))
		if int(world.anim_time * 3) % 2:
			_lamp(pose, Vector3(0, 1.094, -1.264), Vector3.ONE * 0.084, STOP)


func _boats() -> void:
	for bt in world.boats.boats:
		var wp: Vector2 = world.boats.boat_pos(bt)
		var p: Vector3 = stage.at(wp)
		if _far(p):
			continue
		# Вода продолжается под пролётами. Не поднимать яхту на проезжую часть.
		var cell := Vector2i((wp / D.T).floor())
		if world.obj_at(cell.x, cell.y) != null:
			continue
		var moving: bool = bt.state in ["out", "back"]
		var wave: float = world.anim_time * 1.863 + bt.home
		var yaw: float = _turn(bt, bt.path) if moving else ANGLE[bt.dir]
		p.y = SEA + 0.044 * sin(wave)
		var axes := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.071 * cos(wave))
		var pose := Transform3D(axes, p)
		_batch.draw(bt.kind, pose, Color(bt.col))
		if bt.cat:
			var seat := pose.translated_local(Vector3(0, 0.606, -0.368))
			_batch.draw("head", seat.scaled_local(Vector3.ONE * 1.381), world.boats._fur(bt))
		if moving:
			var wake := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, SEA + 0.049, p.z))
			_batch.draw("foam", wake.scaled_local(Vector3(1, 1, 1 + sin(wave * 3) * 0.099)))


func ferry_pier() -> int:
	if _pier_version == world.objs_version:
		return _pier
	_pier_version = world.objs_version
	_pier = -1
	for i in world.objs.size():
		var obj = world.objs[i]
		if obj == null or obj.i != i or obj.t not in ["pier", "boatdock", "marina"] or obj.build > 0:
			continue
		if not world.boats._docks(i).is_empty():
			_pier = i
			if obj.t == "pier":
				break
	return _pier


func ferry_pos() -> Variant:
	return _ferry.position if _ferry != null and _ferry.visible else null


func ferry_name() -> String:
	return I18n.cat(_arrivals[0].name) if ferry_pos() != null and not _arrivals.is_empty() else ""


func _ferry_route(pier: int) -> void:
	# Из нескольких причальных клеток ищем выход в залив. Не используем
	# _set_sail, чтобы анимация не влияла на случайные события симуляции.
	_waterway.clear_points()
	var queue: Array = world.boats._docks(pier)
	var prev := {}
	var distance := {}
	for p in queue:
		prev[p] = null
		distance[p] = 0
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		if distance[at] >= 7:
			break
		head += 1
		for d in DIRS:
			var next: Vector2i = at + d
			if prev.has(next) or not _passable(next, true):
				continue
			prev[next] = at
			distance[next] = distance[at] + 1
			queue.append(next)
	var point = queue.back()
	while point != null:
		_waterway.add_point(stage.cell(point.y * D.W + point.x))
		point = prev[point]


func _welcome() -> void:
	if _ferry == null:
		var builder := Civic.new()
		_ferry = builder.make_ferry()
		builder.remove_child(_ferry)
		builder.free()
		add_child(_ferry)
	var newcomer: Dictionary = _arrivals.front()
	_passenger = Civic.Cat.new()
	_ferry.add_child(_passenger)
	_passenger.setup(newcomer.color, Color(D.CAR_COLORS[newcomer.id % D.CAR_COLORS.size()]))
	_passenger.position = Vector3(0.61, 0.48, 0)
	_passenger.rotation.y = PI / 2
	_passage = 0
	_ferry.show()


func _finish_ferry() -> void:
	if _ferry != null:
		_ferry.hide()
	if _passenger != null:
		_passenger.queue_free()
		_passenger = null
	if not _arrivals.is_empty():
		_arrivals.pop_front()


func _ferry_tick(delta: float) -> void:
	if world.next_id < _seen_id:
		_finish_ferry()
		_arrivals.clear()
		_seen_id = world.next_id
	if world.next_id > _seen_id:
		if ferry_pier() >= 0:
			for resident in world.cats:
				if resident.id >= _seen_id:
					_arrivals.append({"id": resident.id, "color": resident.color, "name": resident.name})
		_seen_id = world.next_id
	if _arrivals.is_empty():
		return
	var dock := ferry_pier()
	if dock < 0:
		_finish_ferry()
		_arrivals.clear()
		return
	if _passenger != null and dock != _voyage_pier:
		_finish_ferry()
		return
	if _passenger == null:
		_voyage_pier = dock
		_ferry_route(dock)
		_welcome()
	_passage += delta * world.speed
	if _passage >= 7.6:
		_finish_ferry()
		return
	var inbound := smoothstep(0, 3.8, _passage)
	var outbound := smoothstep(5.2, 7.6, _passage)
	var length := _waterway.get_baked_length()
	var offset := (inbound - outbound) * length
	var p := _waterway.sample_baked(offset)
	if not _passable(_tile(p), true):
		_finish_ferry()
		return
	var target: Vector3 = stage.cell(dock)
	var aim := _waterway.sample_baked(minf(offset + 0.75, length)) if offset < length - 0.2 else target
	var yaw := _yaw(aim - p) - PI / 2
	_ferry.position = p + Vector3.UP * sin(_passage * 2.45) * 0.043
	_ferry.rotation.y = yaw if _passage <= delta * world.speed else rotate_toward(_ferry.rotation.y, yaw, delta * world.speed * 7.1)
	_ferry.rotation.z = 0.036 * cos(_passage * 2.9)
	_passenger.animate(delta, 0)
	var jump := smoothstep(3.8, 4.65, _passage)
	if jump > 0:
		var berth := p.lerp(target, 0.436) + Vector3.UP * 0.359
		_passenger.position = Vector3(0.61, 0.48, 0).lerp(_ferry.to_local(berth), jump)
		_passenger.position.y += sin(PI * jump) * 0.635
		_passenger.visible = jump < 1
	if _passage < 3.64 or _passage > 5.34:
		var wake := Transform3D(Basis(Vector3.UP, yaw + PI / 2 + (PI if outbound > 0 else 0)), p + Vector3.UP * 0.056)
		_batch.draw("foam", wake.scaled_local(Vector3(1.33, 1, 1.33)))
