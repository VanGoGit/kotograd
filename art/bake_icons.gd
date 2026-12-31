extends SceneTree
## Run once with a graphics driver after importing Blender assets.
## One orthographic exposure, no live city, saves, audio, or per-icon viewports.
const D = preload("res://scripts/defs.gd")
const Models = preload("res://scripts/harbor/terrain_models.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const SIDE := 96
const COLS := 16
const SUPERSAMPLE := 2
const OUTPUT := "res://assets/harbor_icons.webp"
const INDEX := "res://scripts/harbor/baked_icons.gd"
var workshop := Models.new()


func _initialize() -> void:
	_bake.call_deferred()


func _names() -> PackedStringArray:
	var names := PackedStringArray()
	for tab in D.TABS:
		names.append_array(PackedStringArray(tab.tools))
	for key in ["crossing","wildpalm","agave","rock","out_scaffold","vehicle_car"]:
		names.append(key)
	for key in ["chair","stool","sofa","bed","rug","shelves","plant","globe","mayor_seat",
			"computer","report","speaker","nightstand","garment","cinema_seat","game","mat","disco"]:
		names.append("room_"+key)
	Studio.library("wardrobe")
	var props := PackedStringArray()
	for key in Studio.loaded.wardrobe:
		if key.begins_with("prop_"):
			props.append(key)
	props.sort()
	names.append_array(props)
	names.append_array(PackedStringArray(["winter_tree","winter_snowcat"]))
	return names


func _layout(view: SubViewport, key: String, center: Vector3) -> bool:
	var obj: Node3D
	var hand := key.begins_with("prop_")
	if hand or key.begins_with("room_") or key in ["out_scaffold","vehicle_car","winter_tree","winter_snowcat"]:
		obj = Node3D.new()
		Studio.place(obj,key)
	else:
		obj = workshop.model(key,0)
	# Tilt towards the lens. Project actual vertices to keep narrow towers
	# and asymmetrical objects centred independently of their pivot.
	var flat := key in Models.Roads.PAVING or key.begins_with("t_") or key in ["room_rug","room_mat"]
	obj.rotation = Vector3(0.0,-.48 if not flat else -.59,0.0)
	obj.basis = Basis(Vector3.RIGHT,.78 if flat else (.30 if hand else .41)) * obj.basis
	view.add_child(obj)
	var bounds := Rect2()
	var seen := false
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		# The atlas is framed from the rest pose. Wind and fountain jets
		# must not move through a neighbouring cell during the exposure.
		if mesh.material_override in [workshop.palm, workshop.square]:
			mesh.material_override = workshop.paint
		var pose: Transform3D = mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			var points: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in points:
				var p := pose * vertex
				var xy := Vector2(p.x,p.y)
				bounds = bounds.expand(xy) if seen else Rect2(xy,Vector2.ZERO)
				seen = true
	if not seen:
		push_error("Missing mesh for " + key)
		return false
	var factor := .908 / maxf(bounds.size.x,bounds.size.y)
	var origin := bounds.get_center() * factor
	obj.scale *= factor
	obj.position = center - Vector3(origin.x,origin.y,0)
	return true


func _index(keys: PackedStringArray) -> void:
	var file := FileAccess.open(INDEX,FileAccess.WRITE)
	file.store_line("extends RefCounted")
	file.store_line("## Generated with harbor_icons.webp by art/bake_icons.gd.")
	file.store_line("const SIDE := %d" % SIDE)
	file.store_line("const COLUMNS := %d" % COLS)
	file.store_line("const KEYS := [")
	for i in range(0,keys.size(),8):
		file.store_line("\t\"" + "\", \"".join(keys.slice(i,i+8)) + "\",")
	file.store_line("]")
	file.close()


## Thin plum rim at the final sampling density. Keeps cream roofs legible
## against an ivory card without drawing strokes across facade details.
func _silhouette(sheet: Image) -> void:
	var outline := Image.create_empty(sheet.get_width(),sheet.get_height(),false,Image.FORMAT_RGBA8)
	for y in range(1,sheet.get_height()-1):
		for x in range(1,sheet.get_width()-1):
			if sheet.get_pixel(x,y).a > .99:
				continue
			var a := maxf(sheet.get_pixel(x-1,y).a,sheet.get_pixel(x+1,y).a)
			a = maxf(a,maxf(sheet.get_pixel(x,y-1).a,sheet.get_pixel(x,y+1).a))
			if a > .01:
				outline.set_pixel(x,y,Color(.23,.15,.27,.87*a))
	outline.blend_rect(sheet,Rect2i(Vector2i.ZERO,sheet.get_size()),Vector2i.ZERO)
	sheet.copy_from(outline)


func _bake() -> void:
	var keys := _names()
	var rows := ceili(float(keys.size()) / COLS)
	var view := SubViewport.new()
	view.size = Vector2i(COLS,rows)*SIDE*SUPERSAMPLE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows
	camera.position = Vector3(0,0,10)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff4f5")
	camera.environment.ambient_light_energy = .7
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.TRANSPARENT
	view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-29,0)
	sun.light_energy = .85
	sun.light_color = Color("fff9ed")
	view.add_child(sun)
	for i in keys.size():
		var p := Vector3((i%COLS)+.5-.5*COLS,.5*rows-.5-(i/COLS),0)
		if not _layout(view,keys[i],p):
			quit(1)
			return
	for i in 3:
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	var sheet := view.get_texture().get_image()
	if sheet == null or sheet.is_empty():
		push_error("Icon baking needs a real rendering driver")
		quit(1)
		return
	sheet.fix_alpha_edges()
	sheet.resize(COLS*SIDE,rows*SIDE,Image.INTERPOLATE_LANCZOS)
	_silhouette(sheet)
	sheet.fix_alpha_edges()
	for i in keys.size():
		var cell := Rect2i(Vector2i(i%COLS,i/COLS)*SIDE,Vector2i.ONE*SIDE)
		var bounds := sheet.get_region(cell).get_used_rect()
		if not bounds.has_area() or not Rect2i(Vector2i.ZERO,cell.size).grow(-1).encloses(bounds):
			push_error("Empty or clipped thumbnail %s: %s" % [keys[i],bounds])
			quit(1)
			return
	if sheet.save_webp(OUTPUT,false) != OK:
		quit(1)
		return
	_index(keys)
	print("Baked ",keys.size()," thumbnails in ",sheet.get_size())
	quit()
