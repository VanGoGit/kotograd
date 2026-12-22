extends RefCounted
## The Blender workbench places models on shelves. Only the local geometry
## belongs in town. Instances, construction previews and citizens share it.
const SCENE = preload("res://assets/promenade.glb")
const MATTE = preload("res://scripts/harbor/cel.gdshader")
const PRINTS = preload("res://assets/gouache.png")
static var shared: ShaderMaterial
static var cartoon: ShaderMaterial
static var originals := {}
static var variations := {}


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


static func mesh(key: String) -> Mesh:
	if originals.is_empty():
		var studio := SCENE.instantiate()
		for part in studio.find_children("*", "MeshInstance3D", true, false):
			originals[String(part.name)] = part.mesh
		studio.free()
	return originals.get(key)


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
