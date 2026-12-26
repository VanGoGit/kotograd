extends "res://scripts/harbor/interiors.gd"
## Помещения набережной. Сетка и выход на остров общие с исходной версией.
const Venues = preload("res://scripts/harbor/room_suites.gd")
const Gesture = preload("res://scripts/harbor/room_gesture.gd")
var decor: Venues
var editor := preload("res://scripts/harbor/room_editor.gd").new()
var room_ids := []
var room_index := 0
var _address := {}
var _purchase := ""
var _lit := false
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
	editor.rooms = self


func layout(building: String) -> String:
	return Venues.layout(building)


func visit(place: Dictionary) -> void:
	var building := Catalog.kind(place.t)
	if active or layout(building).is_empty():
		return
	_address = place
	enter(building)


func room_title(index: int) -> String:
	var names := Venues.title(room_ids[index],room_ids[0])
	return _game.ui.l(names[0],names[1])


func change_room(index: int) -> void:
	if not active or editor.active or index == room_index or index < 0 or index >= room_ids.size():
		return
	cancel(false)
	room_index = index
	_mayor.stand()
	_mayor.position = ORIGIN+ENTRY
	_mayor.rotation.y = 0
	_mayor.animate(0,0)
	_build()
	if decor.room_id == "wc" and _walkable(_mayor.position+Vector3.RIGHT*0.49):
		_mayor.position.x += 0.49
	position_camera()
	_game.ui.refresh_tools()


func _remember() -> void:
	var custom: Dictionary = _address.get("interior",{})
	var data := decor.plan.snapshot()
	var id: String = room_ids[room_index]
	if data.is_empty():
		custom.erase(id)
	else:
		custom[id] = data
	if custom.is_empty():
		_address.erase("interior")
	else:
		_address.interior = custom


func furnish(index: int) -> void:
	if kind == "hall" and index >= 0 and index < FURNITURE.size() and index not in furniture:
		_purchase = preload("res://scripts/harbor/icons.gd").FURNITURE[index]
	super(index)
	if _purchase != "":
		var placed := decor.plan.pieces.has(_purchase)
		_purchase = ""
		if placed:
			_remember()
		else:
			furniture.erase(index)
			_build()


func _create_room() -> Room:
	if room_ids.is_empty():
		room_ids = Venues.suite(layout(kind))
	decor = Venues.new()
	decor.building = kind
	decor.room_id = room_ids[room_index]
	decor.purchase = _purchase
	decor.plan.editing = editor.active
	decor.plan.load_layout(editor.draft if editor.active else _address.get("interior",{}).get(decor.room_id,{}))
	return decor


func _build() -> void:
	cancel()
	if decor and decor.lamp:
		_lit = decor.lamp.visible
	_close = 0
	_side = 0
	_spin = 0
	super()
	if decor.lamp:
		decor.lamp.visible = _lit


func _navigate(_room: Room) -> void:
	_grid = decor.plan.grid
	# Furniture can fence off a walkable tile without touching the mayor.
	if not editor.active and _walkable(_mayor.position) and _grid.get_id_path(_cell(ORIGIN+ENTRY),_cell(_mayor.position)).is_empty():
		_mayor.position = ORIGIN+ENTRY


func leave() -> void:
	if not active:
		return
	editor.finish(false,false)
	cancel(false)
	_mayor.stand()
	decor = null
	room_ids = []
	room_index = 0
	_address = {}
	_lit = false
	_close = 0
	super()


func position_camera() -> void:
	# Fit the front corners and the top of the back wall between the toolbars.
	# A more vertical view in the editor makes the floor easy to point at.
	var size := get_viewport().get_visible_rect().size
	var view: Vector2 = size/_game.ui.scale.x
	var short := view.y < 480
	var top := 64.0 if short or view.x < 740 else 77.0
	if editor.active and view.x < 790 and not short:
		top += 45.0
	var bottom := 68.0 if short else (115.0 if view.x < 740 else 131.0)
	var tilt := 0.836 if editor.active else 0.57
	var axis := Vector3(0,sin(tilt),cos(tilt))
	var up := Vector3(0,axis.z,-axis.y)
	var radius := 3.4*decor.plan.scale.y
	var lens := view.y/(2.0*tan(deg_to_rad(_camera.fov/2)))
	var front := Vector3(0,1.05,radius)
	var back := Vector3(0,3.47,-radius)
	var base := Vector3(0,-0.51,radius)
	var span := axis.dot(front)+lens*4.82*decor.plan.scale.x/(view.x/2-5)
	var above := (view.y/2-top)/lens
	var below := (view.y/2-bottom)/lens
	var height_fit := (up.dot(back-base)+above*axis.dot(back)+below*axis.dot(base))/(above+below)
	var focus := up*(up.dot(back)-above*(height_fit-axis.dot(back)))
	span = maxf(span,height_fit)
	_camera.position = ORIGIN+focus+axis*span
	_camera.look_at(ORIGIN+focus)
	if _close <= 0.001:
		return
	# Приближаем только после посадки, сохраняя исходное направление управления.
	var center := _mayor.position+Vector3.UP*0.65
	var distance := clampf(4.0*maxf(1,0.83*size.y/maxf(1,size.x)),4.0,9.0)
	var angle := 0.34
	if selected >= 0 and decor.spots[selected].get("model","") == "cinema_seat" and _mayor.resting != "":
		center = center.lerp(ORIGIN+Vector3(0,2.1,-2.75),0.54)
		distance += 1.7
		angle = 0.22
	var offset := Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,_side)*distance
	var target := (ORIGIN+focus).lerp(center,_close)
	_camera.position = _camera.position.lerp(center+offset,_close)
	_camera.look_at(target)


func caption(i: int) -> String:
	var s: Dictionary = decor.spots[i]
	if s.action == "light" and decor.lamp.visible:
		return _game.ui.l("Выключить лампу","Switch off the lamp")
	return _game.ui.l(s.ru,s.en)


func nearby() -> int:
	if not active or editor.active or not _path.is_empty():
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
	if editor.active:
		return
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
	if editor.active:
		editor.tap(screen)
		return
	var i := pick(screen)
	if i >= 0:
		choose(i)
		return
	cancel()
	super(screen)


func choose(i: int) -> void:
	if not active or editor.active or i < 0 or i >= decor.spots.size():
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
	if editor.active:
		return
	_time += delta
	decor.animate_room(_time,decor.spots[selected].action if _reached else "")
	if _spin > 0.0:
		decor.globe.rotate_y(delta*_spin)
		_spin = maxf(0,_spin-delta*1.93)
	if not direction.is_zero_approx() and selected >= 0:
		cancel()
	_close = lerpf(_close,1.0 if _reached else 0.0,1.0-exp(-4.3*delta))
	# При повороте кресла к стене показываем котика сбоку, со стороны центра.
	var turn := 0.0
	if _reached:
		var current: Dictionary = decor.spots[selected]
		if current.has("seat") and current.get("model","") != "cinema_seat":
			if cos(current.yaw) < -0.5:
				turn = -1.3 if current.seat.x > 0 else 1.3
			elif absf(sin(current.yaw)) > 0.8:
				turn = signf(sin(current.yaw))*0.66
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
	_gesture.play(_mayor,action,_elapsed)
	if (action == "globe" and _elapsed >= 1.2) or (action == "water_plant" and _elapsed >= 3.2):
		cancel()
		_mayor.celebrate()
