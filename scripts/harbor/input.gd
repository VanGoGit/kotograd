extends RefCounted

const D = preload("res://scripts/defs.gd")
const QUICK := ["house","palm","bench","flowers","shop","cafe","road","t_hill","t_sand","townhall"]
var g
var plan
var ui
var pressed := false
var primary := false
var start := Vector2.ZERO
var dragged := false
var held := 0.0
var stick := -1
var moved_stick := false
var base := Vector2.ZERO
var pad := Vector2.ZERO
var fingers := {}
var last_motion := -1


func setup(stage) -> void:
	g = stage
	plan = g.planner
	ui = g.ui


func release() -> void:
	pressed = false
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
		plan.finish()


func direction() -> Vector3:
	if plan.active():
		return Vector3.ZERO
	var v := keys()+pad
	return Vector3(v.x,0,v.y).limit_length()


func keys() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	return v


func tick(dt: float) -> void:
	if ui.busy():
		release()
		return
	if plan.active() and not plan.status.get("ok",false) and plan.checked_coins != int(g.world.coins):
		plan.point(plan.site)
	if plan.active() and not keys().is_zero_approx():
		held -= dt
		if held <= 0:
			step(keys())
			held = 0.135


func step(v: Vector2) -> void:
	plan.nudge(Vector2i(v.rotated(-roundf(g.yaw/(PI/2))*PI/2).round()))
	if plan.site >= 0:
		var screen: Vector2 = g.camera.unproject_position(plan.position)
		var size: Vector2 = g.get_viewport().get_visible_rect().size
		if g.camera.is_position_behind(plan.position) or not Rect2(Vector2(32,60),size-Vector2(64,185)).has_point(screen):
			g.show_at(g.pixel(plan.position))


func scale_camera(f: float) -> void:
	if g.overview:
		g.altitude = clampf(g.altitude*f,10,470)
	else:
		g.zoom = clampf(g.zoom*f,3.8,27)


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


func tap(p: Vector2) -> void:
	if g.rooms.active:
		g.rooms.target_at(p)
		return
	var i := plot(p)
	if plan.active():
		if i >= 0:
			if plan.confirmed and plan.site == i:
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


func press(p: Vector2, down: bool, left := true) -> void:
	if down:
		start = p
		primary = left
		pressed = true
		dragged = false
	elif pressed:
		pressed = false
		if not dragged and primary:
			tap(p)
		plan.finish()


func motion(p: Vector2, delta: Vector2) -> void:
	if not pressed:
		if plan.active() and not plan.confirmed:
			var i := plot(p)
			if i != last_motion:
				plan.point(i)
				last_motion = i
		return
	if g.rooms.active or (not dragged and p.distance_to(start)<6):
		return
	if primary and plan.active() and plan.brush():
		if not dragged:
			plan.draw_to(plot(start))
		plan.draw_to(plot(p))
	elif primary and g.overview:
		g.world.follow_cat = null
		g.focus -= Vector3(delta.x,0,delta.y).rotated(Vector3.UP,g.yaw)*g.altitude/g.get_viewport().get_visible_rect().size.y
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
		return
	match code:
		KEY_W,KEY_UP,KEY_A,KEY_LEFT,KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT:
			if plan.active():
				step(keys())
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
		KEY_MINUS,KEY_KP_SUBTRACT: scale_camera(1.2)
		KEY_EQUAL,KEY_KP_ADD: scale_camera(0.83)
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
	if e is InputEventKey and e.pressed and not e.echo and not e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
		key(e.physical_keycode if e.physical_keycode else e.keycode)
		return
	if ui.busy() or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMagnifyGesture and e.factor > 0:
		scale_camera(1.0/e.factor)
	elif e is InputEventPanGesture:
		if g.overview:
			g.focus += Vector3(e.delta.x,0,e.delta.y).rotated(Vector3.UP,g.yaw)*g.altitude*0.012
		else:
			g.activity.manual_camera()
			g.yaw -= e.delta.x*0.018
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				scale_camera(0.88 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14)
		else:
			press(e.position,e.pressed,e.button_index==MOUSE_BUTTON_LEFT)
	elif e is InputEventMouseMotion:
		motion(e.position,e.relative)
	elif e is InputEventScreenTouch:
		var size: Vector2 = g.get_viewport().get_visible_rect().size
		if e.index == stick:
			if not e.pressed:
				stick = -1
				pad = Vector2.ZERO
				if not moved_stick and fingers.is_empty() and base.distance_to(e.position)<7:
					tap(e.position)
		elif e.pressed:
			if stick < 0 and not plan.active() and e.position.x < size.x*0.32 and e.position.y > size.y*0.52:
				stick = e.index
				moved_stick = false
				base = e.position
			else:
				fingers[e.index] = e.position
				if fingers.size() == 1:
					press(e.position,true)
				else:
					pressed = false
					plan.finish()
		else:
			fingers.erase(e.index)
			if fingers.is_empty():
				press(e.position,false)
	elif e is InputEventScreenDrag:
		if e.index == stick:
			moved_stick = moved_stick or base.distance_to(e.position) >= 7
			if moved_stick:
				pad = ((e.position-base)/48).limit_length()
		elif fingers.has(e.index):
			if fingers.size() == 2:
				var other: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
				scale_camera(other.distance_to(fingers[e.index])/maxf(2,other.distance_to(e.position)))
			else:
				motion(e.position,e.relative)
			fingers[e.index] = e.position
