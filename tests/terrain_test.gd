extends SceneTree
## Тест изолированной проекции. Нет запуска часов, автосохранения или сети.
const Game = preload("res://scripts/world.gd")
const D = preload("res://scripts/defs.gd")
const Terrain = preload("res://scripts/harbor/terrain.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const W := D.W
const LANDMARKS := ["school","hospital","hotel","cinema","library","station","lifeguard","post","police","fire"]
const BUDGETS := {"promenade":80000, "districts":65000, "furnish":24000, "wardrobe":24000, "outdoors":16000, "winter":6000}

class Stage extends Node3D:
	var camera := Camera3D.new()
	var mayor := Node3D.new()
	var overview := true
	var focus := Vector3.ZERO

var failures := 0


func _initialize() -> void:
	call_deferred("_test")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _print(key: String) -> void:
	var mesh := Studio.mesh(key)
	check(mesh != null, "Missing textured mesh / " + key)
	if not mesh:
		return
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_TEX_UV2] == null:
		check(false, "Missing brush coordinates / " + key)
		return
	var cells: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var printed := false
	for i in cells.size():
		if cells[i].x < 0.1:
			continue
		var center := (cells[i] * 4.0 - Vector2(0.5, 0.5))
		if not uv[i].is_finite() or center.distance_to(center.round()) > 0.01:
			check(false, "Invalid print coordinates / " + key)
			return
		printed = true
	check(printed, "No printed faces / " + key)


func _studio(library: Terrain.Models) -> void:
	var total := 0
	for kind in LANDMARKS + ["townhall","farm","house","house_1","cafe","bakery","shop","lantern"]:
		var glass := Studio.mesh(kind + "_glass")
		check(glass != null, "Missing windows / " + kind)
		if not glass:
			continue
		var colors: PackedColorArray = glass.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		check(not colors.is_empty() and colors[0].a < 0.99, "Pane tags / " + kind)
	for kind in LANDMARKS + ["cat_head","cat_jacket","townhall","farm","house","cafe","bakery","shop","pier","palm","bench","jacaranda"]:
		_print(kind)
	var kinds := ["wildpalm","agave","rock"]
	for tab in D.TABS:
		for tool in tab.tools:
			if tool not in Terrain.Roads.PAVING and not tool.begins_with("t_"):
				kinds.append(tool)
	for kind in kinds:
		for style in (4 if kind in Terrain.Models.VARIED else 1):
			var obj := library.model(kind, style)
			if not obj.get_child_count():
				check(false, "Missing model / " + kind)
				obj.free()
				continue
			var first := obj.get_child(0) as MeshInstance3D
			var copy := library.model(kind, style)
			check(first.mesh == copy.get_child(0).mesh, "Shared geometry / " + kind)
			check(first.mesh in Studio.originals.values() or first.mesh in Studio.variations.values(), "Blender model / " + kind)
			if kind not in ["palm","wildpalm","jacaranda"]:
				var box := Terrain.Models.extent(obj)
				var margin := D.size_of(kind) * 1.6 + 0.025
				check(box.position.x >= -margin and box.end.x <= margin and box.position.z >= -margin and box.end.z <= margin, "Bounds / " + kind + str(style))
			obj.free()
			copy.free()
	for pack in Studio.LIBRARIES:
		Studio.library(pack)
		var count := 0
		for key in Studio.loaded[pack]:
			var mesh: ArrayMesh = Studio.originals[key]
			check(mesh.get_surface_count() == 1, "Extra draw calls / " + key)
			check(mesh.get_aabb().is_finite(), "Invalid mesh / " + key)
			var triangles := mesh.surface_get_array_index_len(0) / 3
			check(triangles > 0 and triangles <= 3500, "Web mesh budget / " + key)
			count += triangles
		check(count > 0 and count < BUDGETS[pack], "Geometry budget / " + pack)
		print(pack, " triangles ", count)
		if pack != "winter":
			total += count
	check(total < 200000, "Combined geometry budget of the permanent libraries")
	print("Blender meshes ", Studio.originals.size(), " permanent triangles ", total)


func _test() -> void:
	var world := Game.new()
	world.mapgen._gen_map(17)
	var center := Vector2i(world.mapgen.start_spot())
	var i := center.x + W*center.y
	for x in range(-5, 6):
		for z in range(-4, 5):
			world.terrain[i+x+z*W] = D.GRASS
	var stage := Stage.new()
	root.add_child(stage)
	stage.add_child(stage.camera)
	stage.add_child(stage.mayor)
	var terrain := Terrain.new()
	stage.add_child(terrain)
	var start := Time.get_ticks_msec()
	terrain.setup(world, stage)
	print("Harbor map (ms) ", Time.get_ticks_msec() - start)
	_studio(terrain.library)
	var count := 0
	for kind in D.DEFS:
		var preview := terrain.model(kind, 317)
		var box := Terrain.Models.extent(preview)
		check(box.has_volume() and box.is_finite(), "Empty or invalid geometry / " + kind)
		preview.free()
		count += 1
	print("Harbor catalogue ", count)
	var wp := (Vector2(center) + Vector2(0.5, 0.5)) * D.T
	check(is_equal_approx(terrain.height_at(wp), 0.16), "Grass height")
	check(terrain.height_at(-wp) == Terrain.Land.SEA, "Outside island")
	start = Time.get_ticks_msec()
	var o := world.place_obj(i, "townhall", 0, 3.0)
	var far_id: int = terrain.chunks[0].get_instance_id()
	terrain.sync(0.1)
	print("Harbor place (ms) ", Time.get_ticks_msec() - start)
	check(terrain.works.has(i), "Construction")
	check(far_id == terrain.chunks[0].get_instance_id(), "Unrelated chunk changed")
	var at := terrain.position_of(i)
	check(is_equal_approx(at.x, (center.x + 1) * 3.2), "Multi tile center")
	check(terrain.bounds(i+W+1) == terrain.bounds(i), "Multi tile extent")
	o.build = 0.0
	terrain.sync(0.1)
	check(not terrain.works.has(i), "Construction finished")
	stage.camera.position = at + Vector3(0, 4, 7)
	stage.camera.look_at(at + Vector3.UP)
	var target := Vector3((center.x + 0.5) * 3.2, 0.16, (center.y + 0.5) * 3.2)
	check(terrain.project(stage.camera.unproject_position(target)) == i, "Projected dry ground")
	var screen := stage.camera.unproject_position(at + Vector3.UP)
	check(terrain.pick(screen) == i, "Picked facade")
	stage.overview = false
	stage.mayor.position = at - Vector3.BACK*3.0
	stage.focus = stage.mayor.position
	terrain.sync(0.1)
	check(terrain.blocks[i].node.visible, "Town hall stays visible in front of mayor")
	check(terrain.blocks[i].node.get_child(0).get_child(0).material_override == terrain.library.square,
		"Town hall keeps its painted facade")
	var behind := stage.camera.unproject_position(stage.mayor.position+Vector3.UP*0.68)
	check(terrain.pick(behind) == i, "Pick the visible facade even when the mayor is behind it")
	stage.overview = true
	terrain.sync(0.1)
	check(terrain.blocks[i].node.visible and terrain.pick(screen) == i, "Full facade in overview")
	o.lvl = 2
	o.turn = 1
	world.objs_version += 1
	terrain.sync(0.1)
	check(is_equal_approx(terrain.rotation_at(i), PI/2), "Rotation")
	world.remove_obj(o)
	world.terrain[i] = D.WATER
	world.objs_version += 1
	terrain.sync(0.1)
	check(terrain.height_at(wp) == Terrain.Land.SEA, "Open water")
	target.y = Terrain.Land.SEA
	check(terrain.project(stage.camera.unproject_position(target)) == i, "Projected water")
	check(not terrain.blocks.has(i), "Bulldoze")
	var house := i-3
	world.place_obj(house, "house", 1, 0.0)
	world.dark = 0.42
	terrain.sync(0.1)
	check(terrain.panes[house].material_override == terrain.library.light_off, "Empty house at night")
	world.inside_count[house] = 1
	terrain.sync(0.1)
	check(terrain.panes[house].material_override == terrain.library.light_on, "Resident arrived")
	world.place_obj(i, "road", 0, 0.0)
	world.place_obj(i+1, "crossing", 0, 0.0)
	world.place_obj(i+2, "road", 0, 0.0).decor = "bench"
	world.place_obj(i+1+W, "rail", 0, 0.0)
	world.place_obj(i+1-W, "rail", 0, 0.0)
	world.crosswalks[i+2] = true
	world.terrain[i+1-W] = D.MOUNTAIN
	terrain.sync(0.1)
	check(terrain.height_at(wp) > 0, "Bridge")
	check(terrain.height_at(wp + Vector2(16, -16)) > 1, "Rail on a hill")
	check(terrain.blocks.has(i+2), "Decoration on road")
	var rebuilt := Terrain.Land.new()
	rebuilt.update_soil(world.terrain)
	check(terrain.land.corners == rebuilt.corners, "Incremental elevation equals full rebuild")
	check(terrain.land.pigments == rebuilt.pigments, "Incremental colours equal full rebuild")
	terrain.rebuild()
	terrain.sync(0.1)
	check(terrain.blocks.has(i+2), "Rebuild")
	var site := i+4
	for kind in ["factory","clothing","powerplant"]:
		var plant := world.place_obj(site,kind,0,0.)
		plant.turn = 1
		plant.lvl = 2
		terrain.sync(.1)
		var stack := terrain.chimney(site,false)
		var box := terrain.bounds(site)
		check(stack.is_finite() and box.grow(.03).has_point(stack),"Rotated stack "+kind)
		check((stack != terrain.chimney(site,true)) == (kind == "powerplant"),"Second chimney "+kind)
		world.remove_obj(plant)
		terrain.sync(.1)
		check(not terrain.chimney(site,false).is_finite(),"Smoke after demolition "+kind)
	world.free()
	stage.free()
	print("Harbor terrain failures ", failures)
	quit(1 if failures else 0)
