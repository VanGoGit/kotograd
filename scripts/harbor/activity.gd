extends RefCounted
## Место общее у симуляции и мэра. Путь идёт по сетке, последний шаг —
## до настоящей модели, включая поворот и смещение на тротуаре.
const D = preload("res://scripts/defs.gd")
var g
var ai
var kind := ""
var _framed := -1
var _turn := 0.0
var _close := 0.0
var _zoom := 0.0
var _at_front := false


func setup(stage) -> void:
	g = stage
	ai = g.world.cats_ai


static func anchor(terrain, i: int, item: String, side: int) -> Vector3:
	var offset: Vector3
	match item:
		"bench": offset = Vector3(0.474*side,0.438,0.117)
		"cattree": offset = Vector3(0,0,0.664)
		"cushion": offset = Vector3(0,0.354,0.067)
	return terrain.position_of(i) + offset.rotated(Vector3.UP,terrain.rotation_at(i))


static func facing(terrain, i: int, item: String, side: int) -> float:
	return terrain.rotation_at(i) + (PI if item == "cattree" else -0.21*side)


func nearest() -> int:
	if g.overview or g.mobility.mode != "" or g.rooms.active or g.world.follow_cat != null:
		return -1
	var current: int = g.index(g.mayor.position)
	var best := -1
	var limit := 3.65*3.65
	for y in range(current/D.W-2,current/D.W+3):
		for x in range(current%D.W-2,current%D.W+3):
			var i: int = y*D.W+x
			if not g.world.in_map(x,y) or ai.spot_kind(i) == "":
				continue
			var distance: float = g.terrain.position_of(i).distance_squared_to(g.mayor.position)
			if distance < limit and ai.available(i):
				best = i
				limit = distance
	return best


func toggle(i := -1) -> bool:
	if kind != "" and (i < 0 or i == ai.mayor_spot):
		stop()
		return true
	if i < 0:
		i = nearest()
	if i < 0 or ai.spot_kind(i) == "":
		return false
	if not ai.available(i):
		g.ui.toast(g.ui.l("Место уже занято","Already taken"))
		return true
	if not g.travel(i):
		return true
	kind = ai.spot_kind(i)
	_at_front = false
	ai.mayor_spot = i
	# Не заводим кота внутрь стойки при обходе с тыла.
	if not g.route.is_empty():
		g.route.pop_back()
	g.jump = 0
	g.jump_speed = 0
	g.ui._render_info()
	return true


func stop() -> void:
	if kind == "":
		return
	var i: int = ai.mayor_spot
	g.route.clear()
	ai.mayor_spot = -1
	kind = ""
	if g.mayor.resting != "":
		var before: Vector3 = g.mayor.position
		if i >= 0:
			var front: Vector3 = g.mayor.position+Vector3.BACK.rotated(Vector3.UP,g.terrain.rotation_at(i))*0.72
			if g.walkable(front):
				g.mayor.position = front
		g.mayor.stand()
		g.mayor.animate(0,0)
		g.mayor.position.y = g.terrain.height_at(g.pixel(g.mayor.position))
		g.mayor.step_off(before)


func update(dt: float) -> bool:
	if kind == "":
		return false
	var i: int = ai.mayor_spot
	if ai.spot_kind(i) != kind or g.planner.active() or g.mobility.mode != "":
		stop()
		return false
	if not g.route.is_empty():
		return false
	var side: int = ai.seat_side({}) if kind == "bench" else 0
	var target := anchor(g.terrain,i,kind,side)
	var actor = g.mayor
	var base: Vector3 = g.terrain.position_of(i)
	var yaw: float = g.terrain.rotation_at(i)
	var local: Vector3 = (actor.position-base).rotated(Vector3.UP,-yaw)
	if not _at_front and kind != "cushion" and local.z < 0.52:
		# Проходим сбоку от спинки или стойки, затем поворачиваем к месту.
		var x := 1.13 if local.x >= 0 else -1.13
		var corner := Vector3(x,0,0.82 if absf(local.x) > 0.9 else minf(local.z,-0.46))
		var point := base+corner.rotated(Vector3.UP,yaw)
		if g.walkable(point):
			var direction: Vector3 = point-actor.position
			actor.position = actor.position.move_toward(point,dt*4.4)
			actor.position.y = g.terrain.height_at(g.pixel(actor.position))
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(direction.x,direction.z),1-exp(-16*dt))
			actor.animate(dt,4.4)
			return true
	_at_front = true
	actor.use_furniture(kind,target,facing(g.terrain,i,kind,side),dt)
	if actor.resting == "":
		actor.position.y = g.terrain.height_at(g.pixel(actor.position))
	return true


func camera_spot() -> int:
	if g.world.follow_cat != null:
		return ai.spot(g.world.follow_cat)
	return ai.mayor_spot if kind != "" and g.route.is_empty() else -1


func frame(dt: float) -> float:
	# Подъезжаем к мордочке один раз. После этого игрок свободно меняет ракурс.
	var i := -1 if g.overview or not g.started or g.planner.active() else camera_spot()
	if i != _framed:
		_framed = i
		_turn = 0
		if i >= 0:
			_zoom = g.zoom
			var angle := 1.78 if ai.spot_kind(i) == "cattree" else 0.22
			_turn = angle_difference(g.yaw,g.terrain.rotation_at(i)+angle)
	if i >= 0 and absf(_turn) > 0.0005:
		var step := _turn*(1.0-exp(-4.2*dt))
		g.yaw += step
		_turn -= step
	_close = lerpf(_close,1.0 if i >= 0 else 0.0,1.0-exp(-5.4*dt))
	return _close


func manual_camera() -> void:
	_turn = 0


func distance() -> float:
	if _close < 0.0001:
		return g.zoom
	# В портретном режиме оставляем в кадре оба места на лавочке.
	var screen: Vector2 = g.get_viewport().get_visible_rect().size
	var framing := clampf(0.82*screen.y/maxf(1,screen.x),1.0,2.4)
	return lerpf(g.zoom,clampf(3.35*framing+g.zoom-_zoom,2.4,27.0),_close)
