extends RefCounted
## Одна группа на каждый силуэт. В матрице хранится направление движения,
## в данных экземпляра — окрас и фаза движения крыльев или ленты.
const Studio = preload("res://scripts/harbor/studio.gd")
const WINGS = preload("res://scripts/harbor/flight.gdshader")
const MODELS := {"gull":"out_gull","bfly":"out_butterfly","balloon":"out_balloon"}

class Flock:
	var mesh := MultiMesh.new()
	var poses: Array[Transform3D] = []
	var swatches := PackedColorArray()
	var used := 0

	func flush() -> void:
		if mesh.instance_count < used:
			mesh.instance_count = nearest_po2(maxi(4,used))
			# В Compatibility нужен белый множитель и для нетонированных перьев.
			for i in mesh.instance_count:
				mesh.set_instance_color(i,Color.WHITE)
		for i in used:
			mesh.set_instance_transform(i,poses[i])
			mesh.set_instance_custom_data(i,swatches[i])
		mesh.visible_instance_count = used
		used = 0


var groups := {}


func prepare(parent: Node3D, sample: Transform3D) -> void:
	# Чайки, бабочки и шарики используют один и тот же шейдер.
	var flock := _create(parent,"gull")
	flock.poses.append(sample)
	flock.swatches.append(Color.WHITE)
	flock.used = 1


func _create(parent: Node3D, key: String) -> Flock:
	var flock := Flock.new()
	var mesh := flock.mesh
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = Studio.mesh(MODELS[key])
	var mat := ShaderMaterial.new()
	mat.shader = WINGS
	mat.set_shader_parameter("balloon",key == "balloon")
	var view := MultiMeshInstance3D.new()
	view.name = MODELS[key]
	view.multimesh = mesh
	view.material_override = mat
	view.extra_cull_margin = .5
	parent.add_child(view)
	groups[key] = flock
	return flock


func draw(parent: Node3D, p: Dictionary, point: Vector3, color: Color) -> void:
	var kind: String = p.type
	var flock: Flock = groups.get(kind)
	if not flock:
		flock = _create(parent,kind)
	var age: float = p.mx-p.life
	var seed_angle: float = p.get("ph",0.)
	var phase: float
	var yaw := 0.
	var roll := 0.
	var pitch := 0.
	if kind == "balloon":
		phase = age*2.7 + seed_angle
		yaw = .25*sin(phase)
		roll = .12*sin(phase-1.)
	else:
		var vx: float = p.get("vx",0.)
		var vy: float = p.get("vy",0.)
		yaw = atan2(vx,vy)
		if kind == "gull":
			# Скользим на расправленных крыльях между короткими сериями взмахов.
			var cycle := fposmod(age+seed_angle,3.8)
			phase = minf(cycle/1.53,1.)*TAU*3.
			roll = .14*sin(2.1*age+seed_angle)
			pitch = -.07*cos(age*2.3+seed_angle)
		else:
			phase = age*19.5 + seed_angle
			pitch = -.23+.19*sin(phase*.37)
			roll = .23*sin(phase*.48)
			point.y += .038*sin(phase)
	var pose := Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),point)
	var data := Color(color,fposmod(phase/TAU,1.))
	if flock.used == flock.poses.size():
		flock.poses.append(pose)
		flock.swatches.append(data)
	else:
		flock.poses[flock.used] = pose
		flock.swatches[flock.used] = data
	flock.used += 1


func flush() -> void:
	for flock in groups.values():
		flock.flush()
