extends RefCounted
## Один вызов отрисовки на модель. Число мест растёт только при пополнении парка.
const Models = preload("res://scripts/harbor/mobility_models.gd")
const Actor = preload("res://scripts/harbor/people_actor.gd")
const Studio = preload("res://scripts/harbor/studio.gd")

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
var _drivers := {}
var _paint := Studio.painted()
var _light := StandardMaterial3D.new()
var _lamps := ShaderMaterial.new()
var _wake := ShaderMaterial.new()


func _init(parent: Node3D) -> void:
	_parent = parent
	_light.vertex_color_use_as_albedo = true
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamps.shader = preload("res://scripts/harbor/lamps.gdshader")
	_wake.shader = preload("res://scripts/harbor/wake.gdshader")


func _register(key: String, mesh: Mesh, material: Material, shadow := true) -> Group:
	var group := Group.new()
	group.mesh.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh.use_colors = true
	group.mesh.mesh = mesh
	var view := MultiMeshInstance3D.new()
	view.name = key
	view.multimesh = group.mesh
	view.material_override = material
	if not shadow:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(view)
	_groups[key] = group
	return group


func draw(kind: String, pose: Transform3D, paint := Color.WHITE, tint := Color.WHITE) -> void:
	var key := kind if paint == Color.WHITE else kind + paint.to_html(false)
	var group: Group = _groups.get(key)
	if group == null:
		var material: Material = _paint
		match kind:
			"foam": material = _wake
			"light", "light_pair": material = _lamps
			"light_signal": material = _light
		group = _register(key, Models.make(kind, paint), material, material == _paint)
	group.add(pose, tint)


## Одна группа на окрас, глаза общие для всех водителей с тем же рисунком.
func driver(pose: Transform3D, coat: String, female := false, winter_hat := false) -> void:
	var key := coat + ("_lash" if female else "")
	if not _drivers.has(key):
		var look := Actor.portrait(coat, female)
		var head_key := "driver_head_" + coat
		var eye_key := "driver_eyes_" + str(look.eyes.get_instance_id())
		if not _groups.has(head_key):
			_register(head_key, look.head, Studio.ink())
		if not _groups.has(eye_key):
			_register(eye_key, look.eyes, Studio.ink(), false)
		_drivers[key] = [_groups[head_key], _groups[eye_key]]
	var parts: Array = _drivers[key]
	parts[0].add(pose, Color.WHITE)
	parts[1].add(pose.translated_local(Vector3.UP * 0.015), Color.WHITE)
	if winter_hat:
		var dye: Color = Actor.Clothes.wool(coat)[0]
		var hat_key := "driver_hat_" + dye.to_html(false)
		if not _groups.has(hat_key):
			_register(hat_key, Actor.Clothes.beanie(coat), Studio.ink())
		_groups[hat_key].add(pose, Color.WHITE)
	draw("driver", pose)


func flush() -> void:
	for group in _groups.values():
		group.flush()
