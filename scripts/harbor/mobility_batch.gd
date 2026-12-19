extends RefCounted
## Один вызов отрисовки на модель. Число мест растёт только при пополнении парка.
const Models = preload("res://scripts/harbor/mobility_models.gd")

class Group:
	var mesh := MultiMesh.new()
	var poses: Array[Transform3D] = []
	var colors := PackedColorArray()
	var count := 0

	func add(pose: Transform3D, tint: Color) -> void:
		if count == poses.size():
			poses.append(pose)
			colors.append(tint)
		else:
			poses[count] = pose
			colors[count] = tint
		count += 1

	func flush() -> void:
		if mesh.instance_count < count:
			mesh.instance_count = nearest_po2(maxi(4, count))
		for i in count:
			mesh.set_instance_transform(i, poses[i])
			mesh.set_instance_color(i, colors[i])
		if mesh.visible_instance_count != count:
			mesh.visible_instance_count = count
		count = 0


var _parent: Node3D
var _groups := {}
var _paint := StandardMaterial3D.new()
var _light := StandardMaterial3D.new()


func _init(parent: Node3D) -> void:
	_parent = parent
	for material in [_paint, _light]:
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.87
		material.metallic_specular = 0.12
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func draw(kind: String, pose: Transform3D, paint := Color.WHITE, tint := Color.WHITE) -> void:
	var key := kind if paint == Color.WHITE else kind + paint.to_html(false)
	var group: Group = _groups.get(key)
	if group == null:
		group = Group.new()
		group.mesh.transform_format = MultiMesh.TRANSFORM_3D
		group.mesh.use_colors = true
		group.mesh.mesh = Models.make(kind, paint)
		var view := MultiMeshInstance3D.new()
		view.name = key
		view.multimesh = group.mesh
		var glow := kind.begins_with("light")
		view.material_override = _light if glow else _paint
		if glow or kind == "foam":
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parent.add_child(view)
		_groups[key] = group
	group.add(pose, tint)


func flush() -> void:
	for group in _groups.values():
		group.flush()
