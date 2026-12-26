extends SceneTree
## godot --headless --path . -s res://tests/face_test.gd
const Cat = preload("res://scripts/harbor/people_actor.gd")
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _tags(mesh: Mesh) -> Dictionary:
	var found := {}
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		found[color.a8] = true
	return found


func _initialize() -> void:
	var mayor := Cat.new()
	mayor.setup("ginger",Cat.TUXEDO,true)
	var resident := Cat.new()
	var cache := {}
	for coat in Cat.Defs.CAT_COLORS:
		resident.wear(cache,coat,"casual0",true)
		var parts := _tags(resident.head.mesh)
		_check(parts.has_all([128,129,130,131,132,133,255]),"Head motion tags / "+coat)
		var lids := _tags(resident.eyes.mesh)
		_check(lids.has_all([31,95]) and not lids.has(255),"Eye strokes / "+coat)
	resident.wear(cache,"ginger","casual0")
	var ink := mayor.eyes.material_override as ShaderMaterial
	_check(not ink.shader.get_shader_uniform_list().is_empty(),"Face shader")
	_check(mayor.head.mesh == resident.head.mesh and resident.eyes.material_override != ink,"Independent faces on shared geometry")
	var blink := false
	var flick := false
	var mew := false
	for frame in 390:
		mayor.animate(1.0/30,0)
		var eyes: Vector4 = ink.get_shader_parameter("expression")
		var mouth: Vector4 = ink.get_shader_parameter("muzzle")
		blink = blink or (mayor.eyes.scale.y < 0.1 and eyes.x > 7.0)
		flick = flick or absf(eyes.y-eyes.z) > 0.9
		mew = mew or (mouth.x < 0.6 and mouth.y > 1.0)
	_check(blink and flick and mew,"Idle blink, ear flick and meow")
	mayor.use_furniture("cushion",Vector3.ZERO,0,0.5)
	var sleepy: Vector4 = ink.get_shader_parameter("muzzle")
	_check(mayor.eyes.scale.y < 0.1 and sleepy.z < 0,"Sleepy whiskers")
	mayor.use_furniture("cattree",Vector3.ZERO,0,0.5)
	var active: Vector4 = ink.get_shader_parameter("muzzle")
	_check(active.z > 0 and mayor.eyes.scale.y > 0.1,"Raised whiskers")
	resident.pose(1.0,false,false,false,false,true)
	var happy: Vector4 = resident.eyes.material_override.get_shader_parameter("muzzle")
	_check(happy.w > 0.9 and ink.get_shader_parameter("muzzle") == active,"Petting only changes the selected face")
	mayor.free()
	resident.free()
	print("face_test errors=",failures)
	quit(1 if failures else 0)
