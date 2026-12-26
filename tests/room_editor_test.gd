extends SceneTree
## Real Harbor scene and controls. All file I/O is inside a fresh test slot.
const Game = preload("res://scenes/harbor.tscn")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const Plan = preload("res://scripts/harbor/room_plan.gd")
var errors := Monitor.new()
var checks := 0
var folder := ""
var g
var r
var edit
var home: int
var next: int


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func _start() -> void:
	root.size = Vector2i(1280,800)
	g = Game.instantiate()
	g.storage = folder
	g.music._web = true
	g.music.waiting_for_input = true
	g.music.ready.connect(func(): g.music._sfx.clear())
	root.add_child(g)
	g.music.set_process(false)
	await process_frame
	g.set_process(false)
	r = g.rooms
	edit = r.editor


func _screen(at: Vector3) -> Vector2:
	return g.camera.unproject_position(r.ORIGIN+at)


func _advance(count: int) -> void:
	for step in count:
		g.move(0.05)
		g.position_camera(0.05)


func _click(action: String) -> void:
	var hud = g.ui.hud
	var index: int = hud.hits.find_custom(func(hit):return hit[1] == action)
	check(index >= 0,"HUD action "+action)
	if index < 0:
		return
	var at: Vector2 = hud.get_global_transform_with_canvas()*hud.hits[index][0].get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = at
		event.global_position = at
		root.push_input(event,true)


func _drag(id: String, delta: Vector2, finger := false) -> void:
	var piece = edit.plan().pieces[id]
	var center: Vector3 = piece.pose()*piece.box.get_center()
	var start := _screen(center)
	var floor_point: Vector2 = edit._floor_point(start)+delta
	var end := _screen(Vector3(floor_point.x,0.03,floor_point.y))
	check(edit.pick(start)==id,"Pick "+id)
	if finger:
		var press := InputEventScreenTouch.new()
		press.pressed = true
		press.position = start
		g.controls.handle(press)
		var drag := InputEventScreenDrag.new()
		drag.position = end
		drag.relative = end-start
		g.controls.handle(drag)
		press.pressed = false
		press.position = end
		g.controls.handle(press)
		check(g.controls.stick < 0 and g.controls.fingers.is_empty(),"No leftover walk stick")
	else:
		g.controls.press(start,true)
		g.controls.motion(end,end-start)
		g.controls.press(end,false)
	check(not edit.dragging and not g.controls.pressed,"Released "+id)


func _decorate() -> void:
	var houses: Array = g.world.objs.filter(func(o): return o!=null and o.t=="house")
	home = houses[0].i
	next = houses[1].i
	g.mayor.position = g.cell(g.world.paths.goals_around(home).keys()[0])
	var street: Transform3D = g.mayor.transform
	g.enter_at(home)
	check(r.active and is_same(r._address,houses[0]),"Door carries the exact address")
	var original: Dictionary = r.decor.plan.snapshot()
	var seat: Dictionary = r.decor.spots.filter(func(s):return s.piece=="sofa")[0]
	var table: Dictionary = r.decor.spots.filter(func(s):return s.piece=="coffee_table")[0]
	r.choose(r.decor.spots.find(seat))
	_advance(62)
	g.controls.key(KEY_I)
	check(edit.active and not g.mayor.visible and g.mayor.resting=="" and r.selected<0,"Stop sitting for editing")
	g.controls.key(KEY_2)
	check(r.room_index==0,"Room locked during edit")
	_drag("sofa",Vector2(-0.8,0))
	check(edit.item().at.is_equal_approx(edit.item().origin+Vector2(-0.8,0)),"Drag sofa")
	g.controls.key(KEY_R)
	check(edit.item().turn==1,"Rotate sofa")
	g.ui.action("room/paint/5")
	check(edit.item().color==5,"Sofa upholstery")
	_drag("plant2",Vector2(1.0,0.0),true)
	check(edit.item().at.is_equal_approx(edit.item().origin+Vector2.RIGHT),"Touch drag in walk-stick corner")
	g.ui.action("room/items")
	check(g.ui.busy(),"Furniture list")
	g.ui._select_piece("coffee_table")
	check(not g.ui.busy() and edit.selected=="coffee_table","Select from list")
	var before: Vector2 = edit.item().at
	g.controls.tap(_screen(Vector3(2.6,0.03,1.4)))
	check(edit.item().at.is_equal_approx(Vector2(2.6,1.4)),"Place by floor tap")
	g.controls.key(KEY_LEFT)
	check(edit.item().at.is_equal_approx(Vector2(2.4,1.4)),"Nudge a single grid cell")
	_drag("coffee_table",Vector2(-2.4,0))
	check(edit.status()=="door" and edit.item().at.is_equal_approx(Vector2(2.4,1.4)),"Protect entrance")
	_drag("coffee_table",Vector2(0,6))
	check(edit.status()=="wall","Protect room bounds")
	_drag("coffee_table",Vector2(-1.2,-3))
	check(edit.status()=="occupied","Protect other furniture")
	g.controls.key(KEY_Z)
	check(edit.item().at.is_equal_approx(Vector2(2.6,1.4)),"Undo skips failed moves")
	g.ui.action("room/wall")
	g.ui.action("room/paint/3")
	g.ui.action("room/floor")
	g.ui.action("room/paint/7")
	var sofa: Plan.Piece = edit.plan().pieces.sofa
	var desk: Plan.Piece = edit.plan().pieces.coffee_table
	var draft: Dictionary = edit.plan().snapshot()
	check(not JSON.parse_string(g.world.saves.serialize()).has("interiors"),"Auto-save ignores draft")
	g.ui.action("room/reset")
	check(edit.plan().snapshot()==original,"Reset one room")
	g.ui.action("room/undo")
	check(edit.plan().snapshot()==draft,"Undo reset keeps all materials and poses")
	g.ui.action("room/done")
	check(not edit.active and g.mayor.visible and r._walkable(g.mayor.position),"Return to walk")
	check(r.decor.plan.snapshot()==draft and houses[0].interior.house==draft,"Saved design")
	var colors: PackedColorArray = r._scene.get_node("Interior").mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var patch: Color = Plan.PAINT[5]
	patch.a8 = r.decor.Finish.QUILT
	check(colors.has(patch),"Applied colour with upholstery pattern")
	var moved: Dictionary = r.decor.spots.filter(func(s):return s.piece=="sofa")[0]
	check(moved.seat.is_equal_approx(sofa.pose()*seat.seat) and is_equal_approx(moved.yaw,seat.yaw+PI/2),"Transform sitting pose")
	check(moved.box.is_equal_approx(sofa.pose()*seat.box),"Transform pick volume")
	var tea: Dictionary = r.decor.spots.filter(func(s):return s.piece=="coffee_table")[0]
	check(tea.box.is_equal_approx(desk.pose()*table.box) and tea.front.is_equal_approx(table.front+desk.at-before),"Tea moved with table")
	check(not r._walkable(r.ORIGIN+tea.box.get_center()) and r._walkable(r.ORIGIN+table.box.get_center()),"Move floor obstruction")
	g.controls.tap(_screen(moved.seat))
	_advance(74)
	check(g.mayor.resting=="bench" and g.mayor.position.distance_to(r.ORIGIN+moved.seat)<0.02,"Use moved sofa")
	g.controls.key(KEY_2)
	check(r.decor.room_id=="kitchen" and g.mayor.resting=="" and r.selected<0,"Change room while seated")
	edit.start()
	edit.focus("wall")
	edit.paint(4)
	g.ui.room_items()
	g.ui._room_catalog()
	g.ui._add_piece("chair")
	check(edit.selected=="+chair1" and edit.item().extra(),"Add an extra chair")
	edit.paint(1)
	var with_chair: Dictionary = edit.plan().snapshot()
	edit.add("chair")
	check(edit.selected=="+chair2","Add a duplicate chair")
	g.ui._remove_piece("+chair1")
	check(not edit.plan().pieces.has("+chair1") and edit.selected=="+chair2","Remove only the first copy")
	edit.undo()
	edit.undo()
	check(edit.plan().snapshot()==with_chair,"Undo furniture removal and addition")
	edit.finish(true)
	g.ui.action("room/0")
	check(r.decor.plan.snapshot()==draft and houses[0].interior.kitchen.wall==4,"Independent rooms")
	edit.start()
	edit.reset()
	g.controls.key(KEY_ESCAPE)
	check(not edit.active and r.active and r.decor.plan.snapshot()==draft,"Cancel edit without leaving")
	r.leave()
	check(g.mayor.transform.is_equal_approx(street),"Return to original door")
	r.visit(houses[1])
	check(r.decor.plan.snapshot().is_empty(),"No leaking to an identical neighbour")
	r.leave()


func _round_trip() -> void:
	var w = g.world
	var house = w.objs[home]
	r.visit(house)
	check(r.decor.plan.wall==3 and r.decor.plan.floor_id==7 and r.decor.plan.pieces.sofa.turn==1,"Reopen game")
	check(not w.objs[next].has("interior"),"Second address unchanged on disk")
	r.change_room(1)
	check(r.decor.plan.pieces.has("+chair1") and r.decor.plan.pieces["+chair1"].color==1,"Reopen added furniture")
	r.choose(r.decor.spots.find_custom(func(s):return s.piece=="+chair1"))
	_advance(72)
	check(g.mayor.resting=="bench","Sit in an added chair")
	var saved: Dictionary = JSON.parse_string(w.saves.serialize())
	check(saved.interiors.size()==1 and saved.interiors[str(home)].kitchen.wall==4,"Sparse export")
	r.leave()
	g.planner.select("bulldoze")
	check(g.planner.apply(home),"Demolish a decorated home")
	g.planner.finish()
	check(not JSON.parse_string(w.saves.serialize()).has("interiors"),"No orphaned furniture")
	g.planner.undo()
	g.planner.select("hand")
	check(w.objs[home].get("interior")==house.interior,"Undo demolition restores all rooms")
	var clean := Plan.clean({"wall":"mint","floor":-4,"items":{"bed":[0,0,9,1],"rug":[0.25,-0.5,2,2],"plant":[0,null],"table":{},"sofa":[1,1,1,84]}})
	check(clean=={"items":{"rug":[0.25,-0.5,2,2]}},"Ignore malformed styles")
	saved.interiors[str(home)].house.items.sofa = [0,1.4,0,1]
	saved.interiors[str(next)] = {"house":{"wall":400,"items":false},"club":{"wall":5}}
	check(w.saves.deserialize(JSON.stringify(saved)),"Read damaged decor without losing island")
	check(not w.objs[next].has("interior"),"Ignore invalid colours and rooms from other buildings")
	r.visit(w.objs[home])
	check(r._walkable(r.ORIGIN+r.ENTRY) and r.decor.plan.problem().is_empty(),"Untrusted placement cannot block the entry")
	r.leave()
	saved.erase("interiors")
	check(w.saves.deserialize(JSON.stringify(saved)) and not w.objs[home].has("interior"),"Pre-editor saves")


func _catalog() -> void:
	r.enter("hall")
	edit.start()
	check(not edit.available("sofa"),"Respect city hall purchases")
	edit.add("sofa")
	check(not edit.plan().pieces.has("+sofa1"),"No free unlock")
	for i in Plan.MAX_ITEMS:
		edit.add("chair")
		if edit.status()=="full":
			break
	edit.finish(true)
	var full: Dictionary = r.decor.plan.snapshot()
	var coins: float = g.world.coins
	g.shop(1,true)
	check(g.ui.busy() and 1 not in r.furniture and g.world.coins==coins,"No charge when office is full")
	check(r.decor.plan.snapshot()==full and r.decor.plan.problem().is_empty(),"Keep every chair on failed purchase")
	g.ui.close_modals()
	edit.start()
	edit.reset()
	edit.add("chair")
	g.ui._select_piece("+chair1")
	g.controls.tap(_screen(Vector3(-3.0,0.03,1.2)))
	check(edit.item().at.is_equal_approx(Vector2(-3,1.2)),"Use future purchase spot")
	edit.finish(true)
	g.shop(1,true)
	check(1 in r.furniture and g.world.coins == coins-g.rooms.FURNITURE_PRICES[1],"Pay once after making space")
	check(r.decor.plan.pieces.has("+chair1") and r.decor.plan.pieces.sofa.moved() and r.decor.plan.problem()=="","Find free space for purchase")
	r.leave()
	var place := {"t":"cafe"}
	r.visit(place)
	edit.start()
	for kind in Plan.EXTRAS:
		edit.add(kind)
		check(edit.selected=="+"+kind+"1","Add "+kind+" to a public venue")
		edit.paint(2)
		check(edit.plan().problem().is_empty(),"Keep every seat reachable "+kind)
		edit.remove(edit.selected)
		check(edit.plan().snapshot().is_empty(),"Clear "+kind)
	edit.select("cafe_table")
	var original: Dictionary = r.decor.spots.filter(func(s):return s.piece=="cafe_table" and s.action=="cup")[0]
	_drag("cafe_table",Vector2(0.6,0))
	edit.finish(true)
	var drink: Dictionary = r.decor.spots.filter(func(s):return s.piece=="cafe_table" and s.action=="cup")[0]
	check(drink.seat.is_equal_approx(original.seat+Vector3.RIGHT*0.6),"Table, coffee and matching stools move together")
	r.choose(r.decor.spots.find(drink))
	_advance(68)
	check(g.mayor.position.distance_to(r.ORIGIN+drink.seat)<0.02,"Coffee at the new location")
	r.leave()
	r.visit(place)
	r.change_room(3)
	edit.start()
	for i in 7:
		var before: Dictionary = edit.plan().snapshot()
		edit.add("sofa")
		if edit.status()=="full":
			check(edit.plan().snapshot()==before,"A failed addition preserves other furniture")
			break
	check(edit.status()=="full" and edit.plan().problem().is_empty(),"No room for another sofa")
	edit.finish(false)
	r.leave()


func _passages() -> void:
	# A sofa and a bookcase fence off a corner. The floor tile remains free
	# but the mayor must find himself on the connected side after the edit.
	r.furnish(2)
	var hall := {"t":"hall"}
	r.visit(hall)
	var corner: Vector3 = r.ORIGIN+Vector3(3.8,r.ENTRY.y,2.4)
	g.mayor.position = corner
	hall.interior = {"hall":{"items":{"sofa":[2.92,1.4,2,3],"shelves":[1.3,1.9,3,7]}}}
	r._build()
	check(r._walkable(corner) and r._grid.get_id_path(r._cell(r.ORIGIN+r.ENTRY),r._cell(corner)).is_empty(),"Isolated corner")
	check(g.mayor.position.is_equal_approx(r.ORIGIN+r.ENTRY),"Return to the door")
	r.leave()
	for kind in ["nightclub","bowling"]:
		r.enter(kind)
		edit.start()
		edit.select("speaker")
		var before: Vector2 = edit.item().at
		var at := Vector2(1.0,0.2) if kind=="nightclub" else Vector2(2.8,-0.5)
		edit.adjust((at-before)/Plan.STEP)
		check(edit.status()=="activity" and edit.item().at==before,"Keep play area clear "+kind)
		edit.finish(false)
		r.leave()


func _hud() -> void:
	r.visit(g.world.objs[home])
	var hud = g.ui.hud
	for res in [Vector2i(1280,800),Vector2i(390,844),Vector2i(568,320),Vector2i(416,322)]:
		root.size = res
		await process_frame
		g.position_camera(0.01)
		hud.queue_redraw()
		await process_frame
		for i in 4:
			check(hud.hits.any(func(hit):return hit[1]=="room/"+str(i)),"Visible room tab "+str(res))
		_click("room/edit")
		edit.select("sofa")
		await process_frame
		if res.x in [390,568,1280]:
			_click("room/add")
			check(g.ui.busy(),"Add furniture shortcut "+str(res))
			g.ui.back()
			await process_frame
		if res.x in [390,568]:
			_click("room/step/0")
			check(edit.item().at.is_equal_approx(edit.item().origin+Vector2.LEFT*Plan.STEP),"Precise touch placement "+str(res))
		_click("room/wall")
		await process_frame
		_click("room/paint/4")
		check(edit.plan().wall==4,"Palette via HUD "+str(res))
		for hit in hud.hits:
			check(Rect2(Vector2.ZERO,hud.size).encloses(hit[0]) and hud.hit(hit[0].get_center())==hit[1],"Hit "+hit[1]+" "+str(res))
		_click("room/cancel")
		await process_frame
		check(not edit.active and r.decor.plan.wall==0,"Cancel via HUD")
	r.leave()


func _door() -> void:
	# The live card is periodically updated while the game is running.
	# A refresh between press and release should not eat the Enter click.
	root.size = Vector2i(1280,800)
	await process_frame
	g.ui.inspect(home)
	await process_frame
	await process_frame
	var enter: Button = g.ui.enter
	var at := enter.get_global_transform_with_canvas()*(enter.size/2)
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.pressed = true
	root.push_input(event,true)
	check(enter.button_pressed,"Press Enter on the building card")
	g.ui._render_info()
	event.button_mask = 0
	event.pressed = false
	root.push_input(event,true)
	check(g.destination==home and g.world.info_target==null,"Enter on first click across a refresh")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.set_environment("KOTO_LANG","ru")
	OS.add_logger(errors)
	folder = ProjectSettings.globalize_path("res://build/decor_test_"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(folder)
	await _start()
	_decorate()
	g.free()
	await _start()
	_round_trip()
	_catalog()
	_passages()
	await _hud()
	await _door()
	g.free()
	await process_frame
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	OS.remove_logger(errors)
	print("Room editor checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
