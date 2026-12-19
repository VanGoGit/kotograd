extends "res://scripts/island/interiors.gd"
## Помещения набережной. Сетка и выход на остров общие с исходной версией.
const Venues = preload("res://scripts/harbor/venues.gd")
const Gesture = preload("res://scripts/harbor/room_gesture.gd")
var decor: Venues
var selected := -1
var _game
var _reached := false
var _elapsed := 0.0
var _close := 0.0
var _side := 0.0
var _gesture := Gesture.new()
var _spin := 0.0
var _time := 0.0


func setup(game) -> void:
	super(game)
	_game = game


func layout(building: String) -> String:
	var classic := super(building)
	return classic if classic != "" else Venues.layout(building)


func _create_room() -> Room:
	decor = Venues.new()
	decor.building = kind
	return decor


func _build() -> void:
	cancel()
	_close = 0
	_side = 0
	_spin = 0
	super()
	# Маршрут идёт к краю предмета. В точке посадки сетка обычно занята.
	var entry := _cell(ORIGIN+ENTRY)
	for spot in decor.spots:
		var goal := Vector2i((spot.front/STEP).round())
		goal = goal.clamp(_grid.region.position,_grid.region.end-Vector2i.ONE)
		var path := _grid.get_id_path(entry,goal,true)
		spot.approach = path.back() if not path.is_empty() else entry


func leave() -> void:
	if not active:
		return
	cancel(false)
	_mayor.stand()
	decor = null
	_close = 0
	super()


func position_camera() -> void:
	super()
	if _close <= 0.001:
		return
	# Приближаем только после посадки, сохраняя исходное направление управления.
	var size := get_viewport().get_visible_rect().size
	var center := _mayor.position+Vector3.UP*0.65
	var distance := clampf(4.0*maxf(1,0.83*size.y/maxf(1,size.x)),4.0,9.0)
	var angle := 0.34
	if kind in ["cinema","theater","chinese"] and _mayor.resting != "":
		center = center.lerp(ORIGIN+Vector3(0,2.1,-2.75),0.54)
		distance += 1.7
		angle = 0.22
	var offset := Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,_side)*distance
	var target := (ORIGIN+Vector3(0,1.0,0.19)).lerp(center,_close)
	_camera.position = _camera.position.lerp(center+offset,_close)
	_camera.look_at(target)


func caption(i: int) -> String:
	var s: Dictionary = decor.spots[i]
	if s.action == "light" and decor.lamp.visible:
		return _game.ui.l("Выключить лампу","Switch off the lamp")
	return _game.ui.l(s.ru,s.en)


func nearby() -> int:
	if not active or not _path.is_empty():
		return -1
	var p := _mayor.position-ORIGIN
	var best := -1
	var dist := 1.27
	for i in decor.spots.size():
		var s: Dictionary = decor.spots[i]
		var diff: Vector2 = Vector2(p.x,p.z)-Vector2(s.approach)*STEP
		if diff.length() < dist:
			dist = diff.length()
			best = i
	return best


func prompt() -> String:
	if selected != -1:
		if not _reached:
			return _game.ui.l("Остановиться","Stop walking")
		var s: Dictionary = decor.spots[selected]
		if s.action == "sleep":
			return _game.ui.l("Проснуться","Wake up")
		return _game.ui.l("Встать","Stand up") if s.has("seat") else _game.ui.l("Закончить","Finish")
	var i := nearby()
	return caption(i) if i >= 0 else _game.ui.l("Занятия","Things to do")


func interact() -> void:
	if selected != -1:
		cancel()
		return
	var i := nearby()
	if i == -1:
		_game.ui.room_menu()
	else:
		choose(i)


func pick(screen: Vector2) -> int:
	var origin := _camera.project_ray_origin(screen)-ORIGIN
	var end := origin+_camera.project_ray_normal(screen)*_camera.far
	var best := -1
	var distance := INF
	for i in decor.spots.size():
		var box: AABB = decor.spots[i].box
		var point = box.intersects_segment(origin,end)
		if point != null and origin.distance_squared_to(point) < distance:
			distance = origin.distance_squared_to(point)
			best = i
	return best


func target_at(screen: Vector2) -> void:
	var i := pick(screen)
	if i >= 0:
		choose(i)
		return
	cancel()
	super(screen)


func choose(i: int) -> void:
	if not active or i < 0 or i >= decor.spots.size():
		return
	var same := selected == i
	cancel()
	if same:
		return
	var spot: Dictionary = decor.spots[i]
	_path = _grid.get_id_path(_cell(_mayor.position),spot.approach)
	if _path.is_empty():
		return
	selected = i
	_elapsed = 0


func cancel(animate := true) -> void:
	_path.clear()
	if selected < 0:
		return
	var s: Dictionary = decor.spots[selected]
	selected = -1
	_reached = false
	var last := _mayor.position
	_gesture.clear(_mayor)
	_mayor.stand()
	_mayor.animate(0,0)
	if s.has("seat") and not _walkable(last):
		_mayor.position = ORIGIN+Vector3(s.approach.x*STEP,ENTRY.y,s.approach.y*STEP)
	elif last.y > ENTRY.y:
		_mayor.position.y = ENTRY.y
	if animate and last.distance_to(_mayor.position) > 0.05:
		_mayor.step_off(last)


func _arrive(s: Dictionary) -> void:
	_reached = true
	match s.action:
		"light":
			decor.lamp.visible = not decor.lamp.visible
			cancel()
			_mayor.celebrate()
		"radio","city","outfits":
			cancel()
			_game.ui.action({"radio":"music","city":"stats","outfits":"outfit"}[s.action])
		"globe": _spin = 7.3
		"water_plant": _gesture.water(_scene,s.box.get_center())


func move(direction: Vector3, delta: float) -> void:
	_time += delta
	decor.animate_room(_time,decor.spots[selected].action if _reached else "")
	if _spin > 0.0:
		decor.globe.rotate_y(delta*_spin)
		_spin = maxf(0,_spin-delta*1.93)
	if not direction.is_zero_approx() and selected >= 0:
		cancel()
	_close = lerpf(_close,1.0 if _reached else 0.0,1.0-exp(-4.3*delta))
	# С ближнего табурета в кадре должны быть и котик, и стол.
	var turn := 0.0
	if _reached:
		var current: Dictionary = decor.spots[selected]
		if current.has("seat") and current.seat.z > 1 and cos(current.yaw) < -0.5:
			turn = -signf(current.seat.x)*1.3
		elif current.action in ["camera","work","binoculars"] and not current.has("seat"):
			turn = -0.66 if _mayor.position.x > ORIGIN.x else 0.66
	_side = lerpf(_side,turn,1.0-exp(-4.3*delta))
	if selected < 0 or not _path.is_empty():
		super(direction,delta)
		return
	var spot: Dictionary = decor.spots[selected]
	if not _reached:
		_arrive(spot)
		if selected < 0:
			return
	var action: String = spot.action
	if spot.has("seat"):
		_mayor.use_furniture("cushion" if action=="sleep" else "bench",ORIGIN+spot.seat,spot.yaw,delta)
		if _mayor.settle < 1:
			return
	else:
		_mayor.rotation.y = lerp_angle(_mayor.rotation.y,spot.yaw,1-exp(-11*delta))
		_mayor.pose(_mayor.clock+delta,false,false,false,action=="dance")
	_elapsed += delta
	_gesture.play(_mayor,action,_elapsed,_game.world.spr.hand_props)
	if (action == "globe" and _elapsed >= 1.2) or (action == "water_plant" and _elapsed >= 3.2):
		cancel()
		_mayor.celebrate()
