extends SceneTree
## Exercise the 3D catalogue against the same sprites and filters as the city.
const Atlas = preload("res://scripts/harbor/catalog.gd")
const D = preload("res://scripts/defs.gd")
const Town = preload("res://scenes/harbor.tscn")

var failures := 0


func _initialize() -> void:
	_test.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _test() -> void:
	OS.set_environment("KOTO_TEST","1")
	var game = Town.instantiate()
	game.music.ready.connect(func(): game.music._sfx.clear())
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var ui = game.ui
	var atlas: Atlas = ui.book
	check(not game.world.saves.enabled, "Test must not write slots")
	game.world.unlimited = false
	game.world.max_cats = 0
	for width in [1060, 680, 410]:
		ui.root.size = Vector2(width,710)
		ui.show_locked = false
		atlas.open(2)
		await process_frame
		await process_frame
		print("Catalogue ",width," minimum ",atlas.page.get_combined_minimum_size())
		check(atlas.page.size.x <= width - 72, "Catalogue overflows at %d" % width)
		check(not atlas.buttons.has("mansion"), "Hidden objects")
		ui.show_locked = true
		atlas.locked.set_pressed_no_signal(true)
		atlas._render()
		check(atlas.buttons.has("mansion"), "Show locked")
		atlas._select("mansion")
		check(atlas._unavailable("mansion"), "Insufficient residents")
		atlas._submit("")
		check(ui.busy(), "No locked selection")
		atlas.query.text = "аэропорт"
		atlas._search("аэропорт")
		check(atlas.buttons.size() == 1 and atlas.selected == "airport", "Global search")
		atlas._section(1)
		atlas._select("rail")
		atlas._section(0)
		atlas._section(1)
		check(atlas.selected == "rail", "Selection retained")
		atlas._section(10)
		await process_frame
		await process_frame
		atlas.scroller.scroll_vertical = 124
		var saved_y := atlas.scroller.scroll_vertical
		atlas._section(0)
		await process_frame
		atlas._section(10)
		await process_frame
		await process_frame
		check(saved_y > 0 and atlas.scroller.scroll_vertical == saved_y, "Scroll retained at %d" % width)
		atlas._section(1)
		atlas._select("road")
		atlas._submit("")
		check(game.world.tool == "road" and not ui.busy(), "Selection")
		ui.choose("hand")
		await process_frame
	atlas.open(0)
	var total := 0
	for k in D.TABS.size():
		atlas._section(k)
		for kind in D.TABS[k].tools:
			check(atlas.buttons.has(kind), "Missing " + kind)
			total += 1
		await process_frame
	ui.close_modals()
	_decor(game)
	game.free()
	print("Catalogue: ", total, " items, failures ", failures)
	quit(1 if failures else 0)


func _decor(game) -> void:
	var world = game.world
	var planner = game.planner
	world.unlimited = true
	var tile := 0
	while world.objs[tile] != null or world.terrain[tile] != D.GRASS:
		tile += 1
	planner.select("road")
	check(planner.apply(tile), "Prepare street")
	planner.finish()
	planner.select("bench")
	planner.style = 732
	planner.turn = 1
	planner.point(tile)
	var preview: Transform3D = planner.preview.global_transform
	check(planner.apply(tile), "Bench on sidewalk")
	planner.finish()
	var placed := Transform3D(Basis(Vector3.UP,game.terrain.rotation_at(tile)),game.terrain.position_of(tile))
	check(placed.basis.is_equal_approx(preview.basis), "Preview orientation")
	check(placed.origin.distance_to(preview.origin) < 0.11, "Preview location")
	var save: Dictionary = JSON.parse_string(world.saves.serialize())
	check(world.saves._check_save(save), "Decoration archive")
	planner.select("bulldoze")
	check(planner.apply(tile), "Remove street furniture")
	planner.finish()
	check(not world.objs[tile].has("decor_turn"), "Remove rotation")
	planner.undo()
	check(world.objs[tile].get("decor_v") == 732, "Recover style")
	planner.undo()
	check(not world.objs[tile].has("decor"), "Undo styling")
	world.saves._apply_save(save)
	check(world.objs[tile].get("decor_turn") == 1, "Read rotation")
	check(world.objs[tile].get("decor_v") == 732, "Read style")
