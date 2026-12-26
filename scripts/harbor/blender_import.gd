@tool
extends EditorScenePostImport
## glTF stores linear RGB. Match the sRGB vertex paints used by the rest of
## the Compatibility renderer once at import, before packing the Web build.
func _post_import(scene: Node) -> Object:
	for part in scene.find_children("*", "MeshInstance3D", true, false):
		var data: Array = part.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		for i in colors.size():
			colors[i] = colors[i].linear_to_srgb()
		data[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.resource_name = part.name
		part.mesh = mesh
	return scene
