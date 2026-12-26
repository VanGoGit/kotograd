extends SceneTree
## Проверяем назначения для всего каталога и реальные взаимодействия в каждом типе комнаты.
const Game = preload("res://scenes/harbor.tscn")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const Catalog = preload("res://scripts/harbor/building_types.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
var errors := Monitor.new()
var checks := 0
var g
var r
var visited := 0
var edited := {}
var pieces := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func advance(n: int) -> void:
	for step in n:
		g.move(0.05)
		g.position_camera(0.05)


func _colors(piece) -> PackedColorArray:
	var colors := PackedColorArray()
	for child in piece.node.get_children():
		if child is MeshInstance3D:
			colors.append_array(child.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	return colors


func _check_editor(id: String) -> void:
	if edited.has(id):
		return
	edited[id] = true
	var edit = r.editor
	edit.start()
	for key in edit.plan().pieces.keys():
		pieces += 1
		var title := id+" / "+str(key)
		edit.select(key)
		var original: Vector2 = edit.item().at
		for step in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			edit.adjust(step)
			if edit.item().at != original:
				break
		check(edit.item().at != original,"Movable "+title)
		if edit.item().at != original:
			edit.undo()
		var colors := _colors(edit.item())
		edit.paint(5)
		check(colors != _colors(edit.item()),"Visible colour change "+title)
	check(edit.plan().problem()=="","Valid recoloured room "+id)
	edit.finish(false)
	check(r.decor.plan.snapshot().is_empty(),"Discard all preview colours "+id)


func check_room(kind: String) -> void:
	visited += 1
	var d = r.decor
	var tag: String = kind+" / "+d.room_id
	check(d.room_id == r.room_ids[r.room_index] and not r.room_title(r.room_index).is_empty(),"Room tab "+tag)
	check(r._walkable(r.ORIGIN+r.ENTRY) and r._walkable(g.mayor.position),"Walkable door "+tag)
	check(d.plan.problem().is_empty(),"Valid initial plan "+tag)
	check(not d.plan.pieces.is_empty(),"Furniture to edit "+tag)
	for piece in d.plan.pieces.values():
		check(piece.box.has_surface() and d.plan.limits().encloses(piece.footprint()),"Piece bounds "+tag+" "+piece.id)
		check(not r.editor.title(piece.id).is_empty(),"Furniture title "+tag+" "+piece.id)
	for s in d.spots:
		check(Icons.activity(s) != null and (s.piece == "" or d.plan.pieces.has(s.piece)),"Linked activity "+tag+" "+s.ru)
		check(not r._grid.get_id_path(r._cell(g.mayor.position),s.approach).is_empty(),"Reachable "+tag+" "+s.ru)
	if d.room_id == "wc":
		var tray := Vector3(-0.9,0.36,-0.55)
		check(not r._walkable(r.ORIGIN+tray),"Solid litter tray "+tag)
		check(r.pick(g.camera.unproject_position(r.ORIGIN+tray)) < 0 and d.spots.all(func(s):return s.action=="water_plant"),"Decorative tray only "+tag)
	_check_editor(d.room_id)


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.set_environment("KOTO_LANG","ru")
	OS.add_logger(errors)
	g = Game.instantiate()
	g.music._web = true
	g.music.waiting_for_input = true
	g.music.ready.connect(func(): g.music._sfx.clear())
	root.add_child(g)
	g.music.set_process(false)
	await process_frame
	g.set_process(false)
	r = g.rooms
	var home: Transform3D = g.mayor.transform
	var plans := {}
	var places := 0
	var actions := {}
	var seats := 0
	for i in 5:
		r.furnish(i)
	for tab in Catalog.TABS:
		for id in tab.tools:
			var kind := Catalog.kind(id)
			var layout: String = r.layout(kind)
			if layout == "":
				continue
			places += 1
			plans[layout] = true
			r.enter(kind)
			check(r.room_ids.size() == 4 and r.room_ids.has("wc"),"Four rooms "+kind)
			if layout == "house":
				check(r.room_ids == ["house","kitchen","bath","wc"],"Home layout "+kind)
			check_room(kind)
			check(r.active and r._walkable(g.mayor.position),"Entrance "+kind)
			check(r.decor.spots.size() >= 2,"Choice of activities "+kind)
			check(r.decor.spots.any(func(s):return s.has("seat")),"Seat in "+kind)
			for i in r.decor.spots.size():
				var s: Dictionary = r.decor.spots[i]
				var title: String = kind+" "+s.ru
				check(Icons.activity(s) != null,"Missing activity icon "+title)
				if s.approach != Vector2i((s.front/r.STEP).round()):
					print("Adjusted approach ",title," ",s.front," -> ",Vector2(s.approach)*r.STEP)
				check(not r._grid.is_point_solid(s.approach),"Walkable "+title)
				check(Vector2(s.approach).distance_to(s.front/r.STEP) < 3.5,"Near prop "+title)
				actions[s.action] = true
				r.choose(i)
				check(r.selected == i,"Start "+title)
				for step in 105:
					advance(1)
					if r._reached or r.selected < 0:
						break
				if s.action in ["city","outfits","radio"]:
					check(g.ui.busy(),"Opens menu "+title)
					g.ui.close_modals()
				elif s.action=="light":
					check(r.decor.lamp.visible and r.selected < 0,"Light on "+title)
				else:
					advance(17)
					check(r._reached and r.selected == i,"Arrived "+title)
					if s.has("seat"):
						seats += 1
						check(g.mayor.position.distance_to(r.ORIGIN+s.seat) < 0.02 and g.mayor.settle == 1,"Seated "+title)
					if s.action in ["water_plant","globe"]:
						advance(64)
						check(r.selected == -1,"Finite "+title)
					else:
						g.controls.key(KEY_E)
				check(r.selected < 0 and g.mayor.resting == "" and g.mayor.prop == "" and r._walkable(g.mayor.position),"Finish "+title)
				advance(9)
			for index in range(1,4):
				g.controls.key(KEY_TAB)
				check(r.room_index == index and r.selected < 0,"Change room "+kind)
				advance(2)
				check_room(kind)
			r.leave()
			check(g.mayor.transform.is_equal_approx(home),"Return "+kind)
			await process_frame
	check(plans.size()>=19 and places>=110,"Coverage")
	check(edited.size()==r.Venues.TITLES.size(),"Every room type is editable")
	check(r.layout("road")=="" and r.layout("bench")=="" and r.layout("path")=="","No artificial doors")
	r.enter("cafe")
	var stool: int = r.decor.spots.find_custom(func(s): return s.action=="sit" and s.seat.z>0)
	var loc: Vector2 = g.camera.unproject_position(r.ORIGIN+r.decor.spots[stool].seat)
	g.controls.tap(loc)
	advance(61)
	check(r.selected==stool and g.mayor.resting=="bench","Tap a cafe stool")
	g.controls.pad = Vector2.RIGHT
	advance(1)
	g.controls.pad = Vector2.ZERO
	check(g.mayor.resting=="" and r.selected<0,"Stand up with movement")
	g.controls.key(KEY_G)
	check(g.ui.busy(),"Open activities")
	g.ui._room_choice(stool)
	advance(50)
	check(g.mayor.resting=="bench" and not g.ui.busy(),"Select a seat in the menu")
	g.ui.action("leave")
	check(not r.active and g.mayor.transform.is_equal_approx(home) and g.mayor.resting=="","Leave seated")
	g.free()
	await process_frame
	OS.remove_logger(errors)
	print("Indoor layouts=",plans.size()," buildings=",places," rooms=",visited," actions=",actions.size()," seats checked=",seats," edited pieces=",pieces," checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
