extends SceneTree
## Exercise the 3D catalogue against the same models and filters as the city.
const Atlas = preload("res://scripts/harbor/catalog.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const Coast = preload("res://scripts/harbor/theme.gd")
const D = preload("res://scripts/defs.gd")
const Town = preload("res://scenes/harbor.tscn")

var failures := 0


func _initialize() -> void:
	_test.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _interface() -> void:
	var sheet := Icons.UI_SHEET.get_image()
	var seen := {}
	check(sheet.has_mipmaps(),"Small HUD icons need mipmaps")
	for key in Icons.Interface.KEYS:
		var rect := Rect2i(Icons.badge(key).region)
		check(not seen.has(rect),"Duplicate HUD icon "+key)
		seen[rect] = true
		check(Rect2i(Vector2i.ZERO,sheet.get_size()).encloses(rect),"Outside HUD atlas "+key)
		var bounds := sheet.get_region(rect).get_used_rect()
		check(bounds.has_area() and Rect2i(Vector2i.ZERO,rect.size).grow(-2).encloses(bounds),"Empty or clipped HUD icon "+key)
	for id in ["night","plum","rose","lilac","peach","paper","sheet","mint"]:
		var crop := Rect2i(Icons.plate(id).region_rect)
		var face := sheet.get_region(crop)
		check(face.get_pixelv(crop.size/2).a > 0.99 and face.get_pixel(0,0).a < 0.01,"Panel crop "+id)
	for id in ["close","arrow","checked","unchecked","off","on","search","slider"]:
		for offset in ([-12,12] if id == "slider" else [0]):
			var crop := Rect2i(Coast.glyph(id,offset).region)
			check(sheet.get_region(crop).get_used_rect().has_area(),"Missing widget "+id)


func _art(ui) -> void:
	_interface()
	var sheet := Icons.SHEET.get_image()
	var seen := {}
	for key in Icons.Layout.KEYS:
		var icon := Icons.tool(key)
		var rect := Rect2i(icon.region)
		check(not seen.has(key),"Duplicate thumbnail "+key)
		seen[key] = true
		check(rect.end.x <= sheet.get_width() and rect.end.y <= sheet.get_height(),"Outside atlas "+key)
		var bounds := sheet.get_region(rect).get_used_rect()
		check(bounds.has_area() and Rect2i(Vector2i.ONE,rect.size-Vector2i(2,2)).encloses(bounds),"Empty or clipped thumbnail "+key)
	for kind in D.DEFS:
		check(seen.has(kind),"Missing thumbnail "+kind)
		if not D.pair_look(kind).is_empty():
			var d: Dictionary = D.DEFS[kind]
			check(D.size_of(kind)==1 and (d.has("cap") or d.has("jobs")),"Pair eligibility "+kind)
	check(not D.pair_look("house").is_empty() and D.pair_look("trailer").is_empty(),"Paired houses and detached trailers")
	for prop in D.VISIT_PROPS.values()+["camera"]:
		check(seen.has("prop_"+prop),"Missing hand prop "+prop)
	var view = ui.portraits
	var front: AtlasTexture = view.portrait("calico","casual0",true)
	var warm: AtlasTexture = view.portrait("calico","casual0",true,-1,false,true)
	check(warm != front and warm.atlas == front.atlas,"One atlas, separate street and fitting room portraits")
	var pack: AtlasTexture = view.portrait("calico","casual0+pack:298fff",true)
	var accessory: AtlasTexture = view.portrait("calico","casual0+pack:298fff",true,-1,true)
	check(pack != accessory,"The card must show the face even when previewing a backpack")
	check(view.portrait("calico","casual0",true) == front,"Duplicate portrait")
	await process_frame
	await process_frame
	check(front.atlas == pack.atlas and not front.region.intersects(pack.region),"Portrait regions")
	check(view.own_world_3d and view.transparent_bg,"Portrait lighting isolation")
	var count: int = view.entries.size()
	pack = null
	view.refresh()
	await process_frame
	await process_frame
	check(view.entries.size() == count-1,"Unused portrait held after closing a card")
	ui.directory(true)
	await process_frame
	await process_frame
	var last: Dictionary = ui.world.cats.back()
	ui.see_cat(last)
	await process_frame
	await process_frame
	var picture: AtlasTexture = ui.info_img.texture
	check(picture == view.portrait(last.color,ui.world.cats_ai.outfit_key(last),last.sex=="female",-1,false,ui.stage.winter),
		"Selected resident portrait in current season")
	check(Rect2(Vector2.ZERO,view.size).encloses(picture.region),"Card outside atlas after closing directory")
	ui._toggle_wardrobe()
	ui._show_wardrobe_tab(last,"acc")
	await process_frame
	await process_frame
	ui.close_modals()
	await process_frame
	await process_frame
	check(view.entries.size() <= count+1,"Wardrobe retained hidden portraits")
	ui.world.info_target = null
	ui._render_info()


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
	await _art(ui)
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
