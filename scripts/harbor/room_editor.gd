extends RefCounted
## An edit session is a draft for one room. Neither auto-save nor closing a
## window can persist an invalid preview or an unfinished drag.
const Plan = preload("res://scripts/harbor/room_plan.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
var rooms
var active := false
var surface := "items"
var selected := ""
var draft := {}
var history: Array[Dictionary] = []
var dragging := false
var blocked := ""
var notice := ""
var _until := 0
var _offset := Vector2.ZERO
var _before := Vector2.ZERO
var _turn := 0


func plan() -> Plan:
	return rooms.decor.plan


func item() -> Plan.Piece:
	return plan().pieces.get(selected)


func title(id: String) -> String:
	var piece: Plan.Piece = plan().pieces[id]
	var titles: Array = Plan.NAMES[piece.kind]
	var name: String = rooms._game.ui.l(titles[0],titles[1])
	var group := plan().pieces.values().filter(func(other):return other.kind==piece.kind)
	if group.size()>1:
		name += " "+str(group.find(piece)+1)
	return name


func _redraw() -> void:
	rooms._game.ui.refresh_tools()


func start() -> void:
	if not rooms.active or active:
		return
	rooms.cancel(false)
	rooms._mayor.stand()
	rooms._game.controls.release()
	active = true
	surface = "items"
	selected = ""
	notice = ""
	draft = plan().snapshot()
	rooms._mayor.hide()
	_rebuild()


func finish(accept: bool, rebuild := true) -> void:
	if not active:
		return
	abort_drag()
	if accept:
		rooms._remember()
	active = false
	history.clear()
	draft = {}
	selected = ""
	rooms._mayor.show()
	rooms._game.controls.release()
	if rebuild:
		_rebuild()
	if accept and rooms._game.world.saves.enabled:
		if not rooms._game.world.saves.save_game():
			var ui = rooms._game.ui
			var box = ui.sheet(ui.l("Сохранение","Saving"))
			box.add_child(ui._label(ui.l("Не удалось записать город. Сохраните его в файл через «Карты».",
				"Unable to save. Export a file from Islands.")))


func _rebuild() -> void:
	rooms._build()
	rooms.position_camera()
	_redraw()


func _change(after: Dictionary, rebuild := false) -> void:
	if draft == after:
		return
	history.append({"data":draft,"selected":selected,"surface":surface})
	if history.size() > 64:
		history.pop_front()
	draft = after
	if rebuild:
		_rebuild()
	_redraw()


func undo() -> void:
	abort_drag()
	if history.is_empty():
		_message("empty")
		return
	var last: Dictionary = history.pop_back()
	draft = last.data
	selected = last.selected
	surface = last.surface
	notice = ""
	_rebuild()


func reset() -> void:
	abort_drag()
	_change({},true)
	selected = ""
	_message("reset")


func available(kind: String) -> bool:
	var index := Icons.FURNITURE.find(kind)
	return kind in Plan.EXTRAS and (rooms.decor.room_id != "hall" or index < 0 or index in rooms.furniture)


func add(kind: String) -> void:
	if not active or not available(kind):
		return
	abort_drag()
	if plan().pieces.size() >= Plan.MAX_ITEMS:
		_message("full")
		return
	var n := 1
	while plan().pieces.has("+"+kind+str(n)):
		n += 1
	var id := "+"+kind+str(n)
	var previous := draft
	draft = draft.duplicate(true)
	if not draft.has("items"):
		draft.items = {}
	draft.items[id] = [0,0,0,0]
	rooms._purchase = id
	_rebuild()
	rooms._purchase = ""
	draft = previous
	if not plan().pieces.has(id):
		_message("full")
		return
	_change(plan().snapshot())
	select(id)


func remove(id: String) -> void:
	if not active or not plan().pieces.has(id) or not plan().pieces[id].extra():
		return
	abort_drag()
	var after := draft.duplicate(true)
	after.items.erase(id)
	if after.items.is_empty():
		after.erase("items")
	_change(after,true)
	if selected == id:
		selected = ""
	notice = ""


func select(id: String) -> void:
	abort_drag()
	surface = "items"
	selected = id if plan().pieces.has(id) else ""
	notice = ""
	_redraw()


func focus(target: String) -> void:
	abort_drag()
	surface = target
	notice = ""
	_redraw()


func shade() -> int:
	match surface:
		"wall": return plan().wall
		"floor": return plan().floor_id
	return item().color if item() else -1


func paint(color: int) -> void:
	abort_drag()
	if color < 0 or color >= Plan.PAINT.size() or shade() == color:
		return
	match surface:
		"wall": plan().wall = color
		"floor": plan().floor_id = color
		_:
			if not item():
				return
			item().color = color
	notice = ""
	_change(plan().snapshot(),true)


func _message(text: String) -> void:
	notice = text
	_until = Time.get_ticks_msec()+1900
	_redraw()


func status() -> String:
	if blocked != "":
		return blocked
	return notice if Time.get_ticks_msec() < _until else ""


func _floor_point(screen: Vector2) -> Vector2:
	var camera: Camera3D = rooms._camera
	var hit = Plane(Vector3.UP,0.03).intersects_ray(
		camera.project_ray_origin(screen)-rooms.ORIGIN,camera.project_ray_normal(screen))
	return Vector2(hit.x,hit.z) if hit != null else Vector2.INF


func pick(screen: Vector2) -> String:
	var camera: Camera3D = rooms._camera
	var origin: Vector3 = camera.project_ray_origin(screen)-rooms.ORIGIN
	return plan().pick(origin,origin+camera.project_ray_normal(screen)*camera.far)


func _begin(offset: Vector2) -> void:
	dragging = true
	_before = item().at
	_turn = item().turn
	_offset = offset
	notice = ""


func _preview(pos: Vector2, angle: int) -> void:
	var piece := item()
	piece.at = pos
	piece.turn = posmod(angle,4)
	piece.node.transform = piece.pose()
	blocked = plan().problem()
	_redraw()


func abort_drag() -> void:
	if not dragging:
		return
	var piece := item()
	piece.at = _before
	piece.turn = _turn
	piece.node.transform = piece.pose()
	dragging = false
	blocked = ""
	_redraw()


func _drop() -> void:
	if blocked != "":
		_message(blocked)
		abort_drag()
		return
	dragging = false
	_change(plan().snapshot())


func press(screen: Vector2) -> void:
	var id := pick(screen)
	if id != "":
		select(id)
		_begin(item().at-_floor_point(screen))


func drag(screen: Vector2) -> void:
	if not dragging:
		return
	var pos := _floor_point(screen)+_offset
	if not pos.is_finite():
		return
	var step := Vector2.ONE*Plan.STEP
	pos = _before+(pos-_before).snapped(step)
	pos = pos.clamp(plan().limits().position,plan().limits().end)
	if not pos.is_equal_approx(item().at):
		_preview(pos,item().turn)


func release(screen: Vector2, moved: bool) -> void:
	if not dragging:
		if not moved:
			tap(screen)
		return
	if moved:
		drag(screen)
	_drop()


func tap(screen: Vector2) -> void:
	var id := pick(screen)
	if id != "":
		select(id)
		return
	if surface == "items" and item():
		var pos := _floor_point(screen)
		if plan().limits().has_point(pos):
			_begin(Vector2.ZERO)
			_preview(pos.snapped(Vector2.ONE*Plan.STEP),item().turn)
			_drop()
			return
	select("")


func adjust(step: Vector2, rotate := false) -> void:
	if not item() or surface != "items":
		_message("select")
		return
	var single := not dragging
	if single:
		_begin(Vector2.ZERO)
	_preview(item().at+step*Plan.STEP,item().turn+int(rotate))
	if single:
		_drop()
