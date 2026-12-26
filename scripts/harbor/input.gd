extends RefCounted

const D = preload("res://scripts/defs.gd")
const QUICK := ["house","palm","bench","flowers","shop","cafe","road","t_hill","t_sand","townhall"]
var g
var plan
var ui
var pressed := false
var primary := false
var button := MOUSE_BUTTON_LEFT
var touch := false
var cursor := Vector2(-1,-1)
var last_view := Transform3D()
var last_size := Vector2.ZERO
var start := Vector2.ZERO
var dragged := false
var held := 0.0
var stick := -1
var moved_stick := false
var base := Vector2.ZERO
var pad := Vector2.ZERO
var fingers := {}


func setup(stage) -> void:
	g = stage
	plan = g.planner
	ui = g.ui


func release() -> void:
	if g.rooms.editor.active:
		g.rooms.editor.abort_drag()
	pressed = false
	cursor = Vector2(-1,-1)
	plan.finish()
	stick = -1
	pad = Vector2.ZERO
	fingers.clear()


func end_capture(id: int) -> void:
	if id >= 0:
		if id == stick:
			stick = -1
			pad = Vector2.ZERO
			return
		if not fingers.has(id):
			return
		fingers.erase(id)
	if pressed:
		pressed = false
		if g.rooms.editor.active:
			g.rooms.editor.abort_drag()
		plan.finish()


func direction() -> Vector3:
	if g.rooms.editor.active or (plan.active() and not g.overview):
		return Vector3.ZERO
	var v := keys(false,plan.active())+pad
	return Vector3(v.x,0,v.y).limit_length()


func keys(arrows_only := false, letters_only := false) -> Vector2:
	var v := Vector2.ZERO
	if (not arrows_only and Input.is_physical_key_pressed(KEY_W)) or (not letters_only and Input.is_physical_key_pressed(KEY_UP)):
		v.y -= 1
	if (not arrows_only and Input.is_physical_key_pressed(KEY_S)) or (not letters_only and Input.is_physical_key_pressed(KEY_DOWN)):
		v.y += 1
	if (not arrows_only and Input.is_physical_key_pressed(KEY_A)) or (not letters_only and Input.is_physical_key_pressed(KEY_LEFT)):
		v.x -= 1
	if (not arrows_only and Input.is_physical_key_pressed(KEY_D)) or (not letters_only and Input.is_physical_key_pressed(KEY_RIGHT)):
		v.x += 1
	return v


func tick(dt: float) -> void:
	if ui.busy():
		release()
		return
	if plan.active() and not plan.status.get("ok",false) and plan.checked_coins != int(g.world.coins):
		plan.point(plan.site)
	if not plan.active():
		return
	var shift := keys(g.overview)
	if not shift.is_zero_approx():
		held -= dt
		if held <= 0:
			step(shift)
			held = 0.135
	elif g.overview and not plan.confirmed and cursor.x >= 0 and not pressed and (
		last_view != g.camera.transform or last_size != g.get_viewport().get_visible_rect().size
	) and g.get_viewport().gui_get_hovered_control() == null:
		_hover(cursor)


func _hover(p: Vector2) -> void:
	last_view = g.camera.transform
	last_size = g.get_viewport().get_visible_rect().size
	var i := plot(p)
	if i != plan.site:
		plan.point(i)


func step(v: Vector2) -> void:
	plan.nudge(Vector2i(v.rotated(-roundf(g.view.heading/(PI/2))*PI/2).round()))
	if plan.site >= 0:
		var screen: Vector2 = g.camera.unproject_position(plan.position)
		var size: Vector2 = g.get_viewport().get_visible_rect().size
		var covered: bool = ui.hud._has_point(screen/ui.scale.x)
		if covered or g.camera.is_position_behind(plan.position) or not Rect2(Vector2(32,60),size-Vector2(64,185)).has_point(screen):
			g.show_at(g.pixel(plan.position))


func scale_camera(f: float, p := Vector2(-1,-1)) -> void:
	if not (plan.active() and pressed):
		g.view.scroll(f,p)


func wheel(e: InputEventMouseButton, p: Vector2) -> void:
	var ticks := clampf(e.factor if e.factor > 0 else 1.0,0.01,4.0)
	scale_camera(pow(1.22,-ticks if e.button_index == MOUSE_BUTTON_WHEEL_UP else ticks),p)


func inspect_near(cat_only: bool) -> void:
	var nearest = null
	var distance := 6.5
	if cat_only:
		for c in g.world.cats:
			var actor = g.people.actor(c)
			if actor != null and actor.visible and actor.position.distance_to(g.mayor.position) < distance:
				distance = actor.position.distance_to(g.mayor.position)
				nearest = c
		if nearest != null:
			ui.pet(nearest)
		else:
			ui.directory(true)
		return
	var current: int = g.index(g.mayor.position)
	for y in range(current/D.W-2,current/D.W+3):
		for x in range(current%D.W-2,current%D.W+3):
			var o = g.world.obj_at(x,y)
			if o != null and not g.world.walkable_idx(o.i):
				var d: float = g.cell(y*D.W+x).distance_to(g.mayor.position)
				if d < distance:
					distance = d
					nearest = o.i
	if nearest != null:
		ui.inspect(nearest)
	else:
		ui.directory(false)


func plot(p: Vector2) -> int:
	if g.world.tool == "bulldoze":
		var target: int = g.terrain.pick(p)
		if target >= 0:
			return target
	return g.project(p)


func tap(p: Vector2, finger := false) -> void:
	if g.rooms.active:
		g.rooms.target_at(p)
		return
	var i := plot(p)
	if plan.active():
		if i >= 0:
			if g.overview and not finger:
				plan.point(i)
				plan.commit()
			elif plan.confirmed and plan.site == i:
				plan.commit()
			else:
				plan.point(i)
				plan.confirmed = true
		return
	g.world.follow_cat = null
	var cat = g.people.pick(p)
	if cat != null:
		ui.pet(cat)
		return
	var vehicle = g.mobility.pick(p)
	if vehicle != null:
		ui.vehicle(vehicle)
		return
	var hit: int = g.terrain.pick(p)
	if hit >= 0 and g.world.objs[hit] != null:
		ui.inspect(hit)
		return
	g.world.info_target = null
	if i >= 0 and not g.overview:
		g.travel(i)


func press(p: Vector2, down: bool, which := MOUSE_BUTTON_LEFT, finger := false) -> void:
	if down:
		if pressed:
			return
		start = p
		button = which
		primary = which == MOUSE_BUTTON_LEFT
		touch = finger
		pressed = true
		dragged = false
		if primary and g.rooms.editor.active:
			g.rooms.editor.press(p)
	elif pressed and button == which and touch == finger:
		pressed = false
		if g.rooms.editor.active:
			if primary:
				g.rooms.editor.release(p,dragged or p.distance_to(start)>=6)
			return
		if not dragged and primary:
			tap(p,touch)
		elif not dragged and which == MOUSE_BUTTON_RIGHT and g.overview and plan.active():
			plan.select("hand")
		plan.finish()


func motion(p: Vector2, delta: Vector2) -> void:
	if not pressed:
		cursor = p
		if plan.active() and (not plan.confirmed or (g.overview and not delta.is_zero_approx())):
			plan.confirmed = false
			_hover(p)
		return
	if not dragged and p.distance_to(start)<6:
		return
	if g.rooms.active:
		if g.rooms.editor.active and primary:
			dragged = true
			g.rooms.editor.drag(p)
		return
	if primary and plan.active() and plan.brush():
		if not dragged:
			plan.draw_to(plot(start))
		plan.draw_to(plot(p))
	elif g.overview:
		g.view.drag(p,delta if dragged else p-start)
		if not touch:
			cursor = p
	else:
		g.activity.manual_camera()
		g.yaw -= delta.x*0.006
		g.pitch = clampf(g.pitch+delta.y*0.004,0.12,1.27)
	dragged = true


func key(code: Key) -> void:
	if code == KEY_ESCAPE:
		ui.back()
		return
	if ui.busy():
		return
	var edit = g.rooms.editor
	if edit.active:
		match code:
			KEY_LEFT,KEY_A: edit.adjust(Vector2.LEFT)
			KEY_RIGHT,KEY_D: edit.adjust(Vector2.RIGHT)
			KEY_UP,KEY_W: edit.adjust(Vector2.UP)
			KEY_DOWN,KEY_S: edit.adjust(Vector2.DOWN)
			KEY_R: edit.adjust(Vector2.ZERO,true)
			KEY_Z: edit.undo()
			KEY_E,KEY_ENTER,KEY_KP_ENTER: edit.finish(true)
			KEY_I,KEY_G: ui.room_items()
			KEY_H: ui.help()
		return
	if code == KEY_H:
		ui.help()
		return
	if code == KEY_P:
		ui.music_panel()
		return
	if g.rooms.active:
		if code in [KEY_E,KEY_ENTER]:
			g.rooms.interact()
		elif code == KEY_G:
			ui.room_menu()
		elif code == KEY_I:
			edit.start()
		elif code == KEY_TAB:
			g.rooms.change_room((g.rooms.room_index+1)%g.rooms.room_ids.size())
		elif code >= KEY_1 and code <= KEY_4:
			g.rooms.change_room(code-KEY_1)
		return
	match code:
		KEY_W,KEY_UP,KEY_A,KEY_LEFT,KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT:
			if plan.active() and (not g.overview or code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]):
				step(keys(g.overview))
				held = 0.32
		KEY_B: ui.catalog()
		KEY_M: g.toggle_map()
		KEY_K: ui.maps()
		KEY_T: ui.rides()
		KEY_G: ui.directory(false)
		KEY_F:
			if plan.active():
				plan.fit_site()
			else:
				inspect_near(true)
		KEY_J: ui._open_goals()
		KEY_U: inspect_near(false)
		KEY_Z:
			if plan.active():
				plan.undo()
			else:
				ui.set_zen(not ui.zen)
		KEY_V: ui.set_build_hidden(not ui.build_hidden)
		KEY_PERIOD: g.world.cycle_speed()
		KEY_R: plan.rotate_site()
		KEY_DELETE,KEY_X: ui.choose("bulldoze")
		KEY_N: ui.night_view()
		KEY_TAB: ui.catalog(posmod(ui.tab+1,D.TABS.size()))
		KEY_MINUS,KEY_KP_SUBTRACT: scale_camera(1.25)
		KEY_EQUAL,KEY_KP_ADD: scale_camera(0.8)
		KEY_SPACE:
			if g.jump <= 0 and g.mobility.mode == "" and not g.overview:
				g.activity.stop()
				g.jump_speed = 7
		KEY_E,KEY_ENTER:
			if plan.active():
				plan.commit()
			elif g.mobility.mode != "":
				ui.ride(g.mobility.mode)
			elif g.world.info_target != null and g.world.info_target.has("tile") and g.world.cats_ai.spot_kind(g.world.info_target.tile) != "":
				ui.use_selected()
			elif not g.activity.toggle():
				inspect_near(false)
		KEY_0: ui.choose(QUICK[9])
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
			ui.choose(QUICK[code-KEY_1])


func handle(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
		var code: Key = e.physical_keycode if e.physical_keycode else e.keycode
		if not e.echo or (g.rooms.editor.active and code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]):
			key(code)
		return
	if ui.busy() or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMagnifyGesture and e.factor > 0:
		scale_camera(1.0/e.factor,e.position)
	elif e is InputEventPanGesture:
		if g.rooms.active:
			return
		if g.overview:
			g.view.drag(e.position,-e.delta*9.0)
		else:
			g.activity.manual_camera()
			g.yaw -= e.delta.x*0.018
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				wheel(e,e.position)
		elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			press(e.position,e.pressed,e.button_index)
	elif e is InputEventMouseMotion:
		motion(e.position,e.relative)
	elif e is InputEventScreenTouch:
		cursor = Vector2(-1,-1)
		var size: Vector2 = g.get_viewport().get_visible_rect().size
		if e.index == stick:
			if not e.pressed:
				stick = -1
				pad = Vector2.ZERO
				if not moved_stick and fingers.is_empty() and base.distance_to(e.position)<7:
					tap(e.position,true)
		elif e.pressed:
			if stick >= 0 and not moved_stick:
				fingers[stick] = base
				stick = -1
			if not g.overview and not g.rooms.editor.active and fingers.is_empty() and stick < 0 and not plan.active() and e.position.x < size.x*0.32 and e.position.y > size.y*0.52:
				stick = e.index
				moved_stick = false
				base = e.position
			else:
				fingers[e.index] = e.position
				if fingers.size() == 1:
					press(e.position,true,MOUSE_BUTTON_LEFT,true)
				else:
					pressed = false
					if g.rooms.editor.active:
						g.rooms.editor.abort_drag()
					plan.finish()
		else:
			fingers.erase(e.index)
			if fingers.is_empty():
				press(e.position,false,MOUSE_BUTTON_LEFT,true)
	elif e is InputEventScreenDrag:
		if e.index == stick:
			moved_stick = moved_stick or base.distance_to(e.position) >= 7
			if moved_stick:
				pad = ((e.position-base)/48).limit_length()
		elif fingers.has(e.index):
			if fingers.size() == 2:
				var other: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
				var old: Vector2 = fingers[e.index]
				var mid: Vector2 = (other+e.position)*0.5
				if g.overview:
					g.view.drag(mid,(e.position-old)*0.5)
				scale_camera(maxf(2,other.distance_to(old))/maxf(2,other.distance_to(e.position)),mid)
			elif fingers.size() == 1 and pressed:
				motion(e.position,e.relative)
			fingers[e.index] = e.position
