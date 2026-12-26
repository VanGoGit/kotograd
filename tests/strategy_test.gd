extends SceneTree
## The actual browser scene and its input handlers, without a player's save.
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
var logbook := Monitor.new()
var checks := 0
var g
var w
var controls
var p
var hud


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func advance(count := 72) -> void:
	for frame in count:
		g.position_camera(1.0/60)
		controls.tick(1.0/60)


func mouse(button: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = down
	controls.handle(event)


func finger(id: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = at
	event.pressed = down
	controls.handle(event)


func touch_drag(id: int, at: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = at
	event.relative = delta
	controls.handle(event)


func screen(i: int) -> Vector2:
	return g.camera.unproject_position(g.cell(i))


func _zoom() -> void:
	var eye: Vector3 = g.camera.position
	var mayor: Vector3 = g.mayor.position
	var forward: Vector3 = g.camera.basis.z
	var center: Vector2 = root.get_visible_rect().size/2
	for tick in 10:
		mouse(MOUSE_BUTTON_WHEEL_DOWN,center,true)
		mouse(MOUSE_BUTTON_WHEEL_DOWN,center,false)
	expect(g.overview and g.camera.position == eye,"Wheel changes the target, never jumps the camera")
	advance(1)
	expect(g.view.span > 6.35 and g.view.span < 10 and g.camera.basis.z.angle_to(forward)<0.2,"Continuous start")
	advance()
	expect(g.camera.basis.z.y>0.9 and absf(g.camera.basis.x.z)<0.001,"Raised and aligned with plots")
	var point := center+Vector2(105,-52)
	var i: int = g.project(point)
	expect(i >= 0,"Project a plot")
	mouse(MOUSE_BUTTON_WHEEL_UP,point,true)
	advance()
	expect(g.project(point)==i,"Zoom about the pointer")
	controls.scale_camera(100)
	advance(100)
	var size: Vector2 = root.get_visible_rect().size
	for j in [0,D.W-1,D.W*(D.H-1),D.W*D.H-1]:
		var pixel := screen(j)
		expect(Rect2(Vector2.ZERO,size).has_point(pixel) and g.project(pixel) == j,"All four coasts fit and pick correctly")
	expect(g.env.fog_density < 0.001,"Clear view at full island scale")
	var initial: Vector3 = g.camera.position
	controls.key(KEY_M)
	advance(1)
	expect(not g.overview and g.camera.position.distance_to(initial)<10,"Return lifts off gently")
	advance()
	expect(g.focus.distance_to(mayor)<0.01 and g.camera.position.distance_to(eye)<0.05,"Return to the same mayor")
	expect(g.mayor.position==mayor and is_equal_approx(g.env.fog_density,0.34),"Zoom did not move the mayor or change the weather")
	finger(0,Vector2(70,size.y-55),true)
	finger(1,Vector2(370,size.y-55),true)
	touch_drag(1,Vector2(150,size.y-55),Vector2(-220,0))
	finger(0,Vector2(70,size.y-55),false)
	finger(1,Vector2(150,size.y-55),false)
	expect(g.overview and controls.stick<0 and controls.fingers.is_empty() and not controls.pressed,"Pinch from the joystick corner")
	advance()
	controls.scale_camera(0.35)
	advance()
	expect(not g.overview and g.focus.distance_to(mayor)<0.01,"Pinch back into third person")


func _build() -> void:
	var mayor: Vector3 = g.mayor.position
	var tile: int = g.index(mayor)
	var i := -1
	for y in range(tile/D.W-8,tile/D.W+8):
		for x in range(tile%D.W-10,tile%D.W+10):
			if range(5).all(func(k): return w.can_place("house",x+k,y).ok and w.objs[y*D.W+x+k]==null):
				i = y*D.W+x
				break
		if i >= 0:
			break
	expect(i>=0,"Free street")
	if i < 0:
		return
	g.show_at(g.pixel(g.cell(i+2)),46)
	advance()
	g.ui.action("tool/house")
	var pos := screen(i)
	var budget: float = w.coins
	controls.motion(pos,Vector2.ONE)
	expect(p.site==i and p.status.ok,"Preview at the cursor")
	mouse(MOUSE_BUTTON_LEFT,pos,true)
	mouse(MOUSE_BUTTON_LEFT,pos,false)
	expect(w.objs[i]!=null and w.objs[i].t=="house" and p.active(),"One click builds, tool stays active")
	controls.key(KEY_Z)
	expect(w.objs[i]==null and w.coins==budget,"Undo restores the budget")
	finger(0,pos,true)
	finger(0,pos,false)
	expect(w.objs[i]==null and p.confirmed,"First touch only selects")
	finger(0,pos,true)
	finger(0,pos,false)
	expect(w.objs[i]!=null,"Second touch confirms")
	p.undo()
	g.ui.action("tool/road")
	var before: Vector3 = g.focus
	mouse(MOUSE_BUTTON_RIGHT,pos,true)
	controls.motion(pos+Vector2(50,40),Vector2(50,40))
	mouse(MOUSE_BUTTON_RIGHT,pos+Vector2(50,40),false)
	advance()
	expect(p.active() and p.history.is_empty() and g.focus.distance_to(before)>1,"Right drag pans even with the brush")
	expect(screen(i).distance_to(pos+Vector2(50,40))<2,"Map follows the pointer")
	before = g.focus
	controls.pad = Vector2.RIGHT
	g.move(0.1)
	controls.pad = Vector2.ZERO
	advance()
	expect(g.focus.x>before.x+2 and g.mayor.position.distance_to(mayor)<0.01,"Pan in build mode without moving the mayor")
	pos = screen(i)
	mouse(MOUSE_BUTTON_LEFT,pos,true)
	controls.motion(screen(i+4),screen(i+4)-pos)
	expect(p.stroke.size()==5 and p.stroke_cost==15 and p.trail.visible,"Visible five-tile road stroke")
	mouse(MOUSE_BUTTON_LEFT,screen(i+4),false)
	expect(p.history.size()==1 and w.coins==budget-15,"Connected road, one charge")
	g.ui.action("undo")
	expect(w.coins==budget and w.objs[i+3]==null,"One undo for the entire drag")
	finger(0,pos,true)
	finger(1,pos+Vector2(160,0),true)
	touch_drag(1,pos+Vector2(140,0),Vector2(-20,0))
	finger(0,pos,false)
	finger(1,pos+Vector2(140,0),false)
	expect(p.stroke.is_empty() and w.coins==budget and g.altitude>46,"Pinch does not lay road")
	advance()
	controls.key(KEY_ESCAPE)
	expect(g.overview and not p.active(),"Put the brush away before leaving the map")
	g.ui.action("map")
	advance()
	expect(not g.overview and g.mayor.position.distance_to(mayor)<0.01,"Return from a remote construction site")
	g.ui.action("tool/house")
	advance()
	controls.tap(screen(g.index(mayor)))
	expect(not g.overview and w.coins==budget and p.confirmed,"Street mode still asks for confirmation")
	g.ui.back()


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(logbook)
	root.size = Vector2i(1280,720)
	await process_frame
	g = Game.instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	w = g.world
	p = g.planner
	controls = g.controls
	hud = g.ui.hud
	expect(g.started and not w.saves.enabled,"Isolated session")
	_zoom()
	_build()
	g.ui.set_zen(false,false)
	g.ui.action("map")
	advance()
	hud.queue_redraw()
	await process_frame
	await process_frame
	for action in ["map","zoom_in","zoom_out","tool/house","tool/road","tool/bulldoze","chart"]:
		expect(hud.hits.any(func(r): return r[1]==action),"Available HUD action "+action)
	root.size = Vector2i(900,500)
	await process_frame
	await process_frame
	var track: Rect2 = hud.zoom_track
	g.toggle_map()
	advance()
	hud.queue_redraw()
	await process_frame
	await process_frame
	expect(hud.zoom_track == track,"The slider stays put when the mini-map opens or closes")
	root.size = Vector2i(390,844)
	await process_frame
	controls.scale_camera(1000)
	advance(90)
	for j in [0,D.W-1,D.W*(D.H-1),D.W*D.H-1]:
		expect(root.get_visible_rect().has_point(screen(j)) and g.project(screen(j)) == j,"Portrait island fit")
	g.free()
	# Let the audio server release asynchronous streams before exiting.
	await create_timer(0.18).timeout
	print("strategy_test checks=",checks," errors=",logbook.faults)
	OS.remove_logger(logbook)
	quit(1 if logbook.faults else 0)
