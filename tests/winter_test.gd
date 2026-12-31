extends SceneTree
## godot --headless --path . -s res://tests/winter_test.gd
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const SETTINGS := "user://settings.cfg"
var errors := preload("res://tests/harbor_life_test.gd").Monitor.new()
var checks := 0
var original: PackedByteArray
var had_settings := false


func _initialize() -> void:
	OS.set_environment("KOTO_TEST","1")
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func _run() -> void:
	OS.add_logger(errors)
	had_settings = FileAccess.file_exists(SETTINGS)
	if had_settings:
		original = FileAccess.get_file_as_bytes(SETTINGS)
	var cfg := ConfigFile.new()
	cfg.set_value("game","lang","ru")
	cfg.set_value("game","fixed_hour",30.0)
	cfg.save(SETTINGS)
	var game = _start()
	check(game.started and not game.world.saves.enabled,"Test scene without autosaves")
	check(game.winter and game.world.fixed_hour == -1.0,"Default season and invalid time")
	_season(game)
	_clock(game)
	game.ui.chk_winter.button_pressed = false
	game.free()
	await process_frame
	game = _start()
	check(not game.winter and not game.ui.chk_winter.button_pressed,"Season survives restart")
	check(game.ui.time_controls.visible and game.ui.time_value.text == "18:45"
		and game.world.fixed_hour == 18.75,"Lock survives restart")
	game.ui.night_view()
	for button in game.ui.transient.find_children("*","Button",true,false):
		if button.text in ["Ночь","Night"]:
			button.pressed.emit()
	check(game.world.fixed_hour == 0.0 and game.ui.time_value.text == "00:00","Shortcut updates settings")
	game.ui.chk_time.button_pressed = false
	check(game.world.light_hour() == game.world.hour() and not game.ui.time_controls.visible,"City clock restored")
	cfg.load(SETTINGS)
	check(cfg.get_value("game","lang") == "ru" and cfg.get_value("game","fixed_hour") == -1.0,"Other settings retained")
	game.ui.night_view()
	game.world.time += .02
	for button in game.ui.transient.find_children("*","Button",true,false):
		if button.text in ["Зафиксировать сейчас","Lock current time"]:
			button.pressed.emit()
	check(game.world.fixed_hour == game.world.hour(),"Quick lock captures the instant of the click")
	game.set_winter(true)
	_models(game.terrain)
	_map(game)
	game.free()
	OS.remove_logger(errors)
	print("winter_test checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)


func _start():
	var game = Game.instantiate()
	game.music.ready.connect(func(): game.music._sfx.clear())
	root.add_child(game)
	game.set_process(false)
	return game


func _finalize() -> void:
	if had_settings:
		FileAccess.open(SETTINGS,FileAccess.WRITE).store_buffer(original)
	elif FileAccess.file_exists(SETTINGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


func _season(g) -> void:
	var w = g.world
	var scene = g.terrain
	var tree: int = w.objs.find_custom(func(o): return o != null and o.t == "fountain")
	var building: Node3D = scene.blocks[tree].node.get_child(0)
	var version: int = w.objs_version
	check(g.snow.visible and g.mayor.winter and g.people.winter,"Winter street")
	check(building.has_node("NewYear") and not building.get_child(0).visible,"Tree on existing fountain")
	var locked: bool = g.ui.show_locked
	g.ui.show_locked = true
	for spec in [["fountain","елка","фонтан"],["flowers","снеговик","клумба"]]:
		check(spec[0] in g.ui.book._matching(spec[1]) and spec[0] in g.ui.book._matching(spec[2]),
			"Catalogue accepts original and seasonal names for " + spec[0])
		var icon := Icons.tool(spec[0],true)
		check(icon != null and icon.region != Icons.tool(spec[0]).region,"Seasonal thumbnail for " + spec[0])
	g.ui.show_locked = locked
	g.ui.inspect(tree)
	check(g.ui.info_name.text == "Новогодняя ёлка" and g.ui.info_img.texture == Icons.tool("fountain",true),"Tree card")
	w.info_target = null
	var start: Vector3 = g.mayor.position
	for step in 7:
		g.mayor.position = g.at(g.pixel(start+Vector3.RIGHT*.33*step))
		g.lighting(.08)
	check(g.snow.tracks.multimesh.visible_instance_count >= 2,"Paw prints follow the mayor")
	g.mayor.position = start
	var before := JSON.stringify(w.saves._save_data())
	g.ui.chk_winter.button_pressed = false
	check(not g.snow.visible and not g.mayor.winter and not g.people.winter,"Street thaw")
	check(g.snow.tracks.multimesh.visible_instance_count == 0,"No old tracks after a thaw")
	check(not building.has_node("NewYear") and building.get_child(0).visible,"Fountain restored in place")
	check(g.ui.tool_name("fountain") == "Фонтан" and g.ui.tool_name("flowers") == "Клумба","Original names restored")
	check(before == JSON.stringify(w.saves._save_data()) and w.objs_version == version,"Save data unchanged")
	g.planner.select("house")
	g.ui.chk_winter.button_pressed = true
	check(g.planner.preview.has_node("NewYear"),"Live building preview")
	g.planner.select("hand")
	g.rooms.visit(w.objs[w.objs.find_custom(func(o): return o != null and o.t == "townhall")])
	g.lighting()
	check(g.rooms.active and not g.snow.visible and not g.mayor.winter,"No indoor snow or outerwear")
	g.rooms.leave()
	g.position_camera(0)
	g.lighting()
	check(g.snow.visible and g.mayor.winter,"Winter street on return")
	g.overview = true
	g.altitude = 54.0
	g.position_camera(0)
	g.lighting()
	check(not g.snow.visible and scene.winter.enabled,"Clear aerial view above the snow")
	g.overview = false
	g.position_camera(0)


func _clock(g) -> void:
	var w = g.world
	g.ui.chk_time.button_pressed = true
	check(w.fixed_hour == w.hour() and g.ui.time_controls.visible,"Lock captures current time")
	g.ui.time_slider.drag_started.emit()
	g.ui.time_slider.value = 6 * 60
	g.ui.time_slider.value = 18 * 60 + 45
	g.ui.time_slider.drag_ended.emit(true)
	w.speed = 10
	g._process(.1)
	var direction: Basis = g.sun.basis
	var start: int = w.day
	var states := {}
	var consistent := true
	for step in int(D.DAY_LEN):
		g._process(.1)
		for cat in w.cats:
			states[cat.state] = true
		consistent = consistent and direction.is_equal_approx(g.sun.basis) and w.light_hour() == 18.75
		consistent = consistent and is_equal_approx(w.dark,w.darkness(w.hour()))
		consistent = consistent and is_equal_approx(g.terrain.water.get_shader_parameter("dusk"),0.3)
	check(consistent,"Sky, shadows and water stay at sunset, simulation keeps its own cycle")
	check(w.day == start+1 and "walk" in states and "in" in states,"Residents move and enter buildings over a full day")


func _models(scene) -> void:
	for kind in D.DEFS:
		var model: Node3D = scene.model(kind,0)
		var decor: MeshInstance3D = model.get_node_or_null("NewYear")
		if decor:
			var bounds := decor.get_aabb()
			var half: float = D.size_of(kind) * scene.Land.STEP * .5
			check(bounds.is_finite() and bounds.position.x >= -half and bounds.end.x <= half
				and bounds.position.z >= -half and bounds.end.z <= half,
				"Decoration fits plot for " + kind)
		model.free()


func _map(g) -> void:
	var w = g.world
	var scene = g.terrain
	w.objs.fill(null)
	w.terrain.fill(D.GRASS)
	w.recalc()
	scene.rebuild()
	check(scene.blocks.is_empty() and scene.land.lawn.get_shader_parameter("winter"),"Snow on an empty map")
	var i := 12 * D.W + 23
	for x in 16:
		for z in 8:
			var j := i + x + z * D.W
			w.place_obj(j,"house",x,0.0).turn = z%4
	var hall := i + 12 * D.W
	w.terrain[hall] = D.HILL
	var site: Dictionary = w.place_obj(hall,"townhall",0,3.0)
	site.turn = 1
	site.lvl = 2
	scene.sync(.1)
	check(scene.works.has(hall) and not scene.works[hall].building.has_node("NewYear"),"No floating garlands during construction")
	site.build = 0.0
	scene.sync(.1)
	var complete := true
	for key in scene.blocks:
		var model: Node3D = scene.blocks[key].node.get_child(0)
		complete = complete and model.has_node("NewYear") and model.get_node("NewYear").global_transform.is_finite()
	check(complete and scene.blocks.size() == 129,"Dense layout, all orientations, upgraded multi-tile building on a slope")
	var first = scene.blocks[i].node.get_child(0).get_node("NewYear")
	var second = scene.blocks[i+2].node.get_child(0).get_node("NewYear")
	check(first.mesh == second.mesh and first.mesh.get_surface_count() <= 2,"Reused decoration geometry")
	w.remove_obj(site)
	g.set_winter(false)
	scene.sync(.1)
	check(not scene.blocks.has(hall),"Demolition with a simultaneous season change")
