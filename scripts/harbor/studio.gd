extends RefCounted
## The Blender workbench places models on shelves. Only the local geometry
## belongs in town. Instances, construction previews and citizens share it.
const LIBRARIES := {
	"promenade":"res://assets/promenade.glb",
	"outdoors":"res://assets/outdoors.glb",
	"districts":"res://assets/districts.glb",
	"wardrobe":"res://assets/wardrobe.glb",
	"furnish":"res://assets/furnish.glb",
	"winter":"res://assets/winter.glb",
}
const MATTE = preload("res://scripts/harbor/cel.gdshader")
const PRINTS = preload("res://assets/gouache.png")
static var shared: ShaderMaterial
static var cartoon: ShaderMaterial
static var originals := {}
static var variations := {}
static var loaded := {}


## Also used with orthographic cameras on transparent portrait sheets.
static func outline(camera: Camera3D, width := 0.0) -> void:
	var lines := MeshInstance3D.new()
	var frame := QuadMesh.new()
	frame.size = Vector2(2, 2)
	lines.mesh = frame
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines.ignore_occlusion_culling = true
	lines.extra_cull_margin = 2.0
	lines.position.z = -1.0
	var pen := ShaderMaterial.new()
	pen.shader = preload("res://scripts/harbor/outlines.gdshader")
	pen.render_priority = -100
	pen.set_shader_parameter("stroke_width",width)
	lines.material_override = pen
	camera.add_child(lines)


static func ink() -> ShaderMaterial:
	if cartoon == null:
		cartoon = painted(preload("res://scripts/harbor/ink.gdshader"))
	return cartoon


static func painted(shader: Shader = MATTE) -> ShaderMaterial:
	if shader == MATTE and shared != null:
		return shared
	var mat := ShaderMaterial.new()
	mat.shader = shader
	if shader != preload("res://scripts/harbor/terrain_windows.gdshader"):
		mat.set_shader_parameter("gouache", PRINTS)
	if shader == MATTE:
		shared = mat
	return mat


## Сохраняем только сетки. Комнаты загружаются при первом входе.
static func library(name: String) -> void:
	if loaded.has(name):
		return
	var scene: PackedScene = load(LIBRARIES[name])
	var studio := scene.instantiate()
	var keys := PackedStringArray()
	for part in studio.find_children("*", "MeshInstance3D", true, false):
		var key := String(part.name)
		assert(not originals.has(key), "Duplicate Blender model: " + key)
		originals[key] = part.mesh
		keys.append(key)
	studio.free()
	loaded[name] = keys


static func mesh(key: String) -> Mesh:
	if originals.has(key):
		return originals[key]
	if key.begins_with("winter_"):
		library("winter")
	elif key.begins_with("room_"):
		library("furnish")
	elif key.begins_with("wear_") or key.begins_with("hat_") or key.begins_with("prop_"):
		library("wardrobe")
	elif key.begins_with("out_"):
		library("outdoors")
	else:
		library("promenade")
		if not originals.has(key.trim_suffix("_glass")) and not key.begins_with("t_"):
			library("districts")
	return originals.get(key)


static func place(parent: Node3D, key: String, palette := {}) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = recolor(key, palette)
	assert(part.mesh != null, "Unknown Blender model: " + key)
	part.material_override = painted()
	parent.add_child(part)
	return part


static func recolor(key: String, palette: Dictionary) -> Mesh:
	var source := mesh(key)
	if palette.is_empty() or source == null:
		return source
	var id := key + str(palette)
	if variations.has(id):
		return variations[id]
	var data := source.surface_get_arrays(0)
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var swatches := {}
	for i in colors.size():
		var c := colors[i]
		if not swatches.has(c):
			swatches[c] = c
			# Allow for the glTF importer's 8-bit linear quantisation.
			for hex in palette:
				var diff := c - Color(hex)
				if Vector3(diff.r, diff.g, diff.b).length_squared() < 0.00055:
					# В альфа-канале хранятся группы вершин для анимации.
					swatches[c] = Color(palette[hex], c.a)
					break
		colors[i] = swatches[c]
	data[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	if variations.size() >= 256:
		variations.erase(variations.keys()[0])
	variations[id] = result
	return result
