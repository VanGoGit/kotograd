extends SceneTree
## Проверяем назначения для всего каталога и реальные взаимодействия в каждом типе комнаты.
const Game = preload("res://scenes/harbor.tscn")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const Catalog = preload("res://scripts/island/catalog.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
var errors := Monitor.new()
var checks := 0
var g
var r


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
			r.leave()
			check(g.mayor.transform.is_equal_approx(home),"Return "+kind)
			await process_frame
	check(plans.size()>=19 and places>=110,"Coverage")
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
	print("Indoor layouts=",plans.size()," buildings=",places," actions=",actions.size()," seats checked=",seats," checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
