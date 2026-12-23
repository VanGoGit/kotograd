extends RefCounted
## Местные оси: нос +Z, колёса на Y=0, у лодок здесь ватерлиния.
const Shapes = preload("res://scripts/island/shapes.gd")
const Studio = preload("res://scripts/harbor/studio.gd")


static func painted(kind: String, paint: Color) -> ArrayMesh:
	# Эти две краски в vehicles.py отвечают за кузов и его нижнюю кромку.
	return Studio.recolor("vehicle_" + kind, {"ef6352": paint, "b83c45": paint.darkened(0.18)}) as ArrayMesh


## Подвижные детали поездок мэра и отдельные пассажирские суда.
static func attach(parent: Node3D, kind: String, paint := Color.WHITE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = make(kind, paint)
	part.material_override = Studio.painted()
	parent.add_child(part)
	return part


static func make(kind: String, paint: Color) -> ArrayMesh:
	var m := Shapes.new()
	match kind:
		"light":
			m.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		"light_pair":
			for x in [-0.29, 0.29]:
				m.box(Vector3(x, 0, 0), Vector3(0.135, 0.076, 0.024), Color.WHITE)
		"taxi", "police", "sport", "car", "convertible", "bus", "mail", "ambulance", "fire", \
				"van", "truck", "cargo", "empty", "heli", "boat", "yacht", "ride_bus", "ride_bike", "ride_car":
			return painted(kind, paint)
		"train", "coach", "plane", "rotor", "driver", "crank", "wheel", "rim", "observation", "ferry", \
				"glass_car", "glass_sport", "glass_truck", "glass_bus":
			return Studio.mesh("vehicle_" + kind) as ArrayMesh
		"foam":
			for i in 4:
				for s in [-1, 1]:
					m.box(Vector3(s * (0.25 + 0.134 * i), 0, -0.97 - i * 0.38),
						Vector3(0.162 - 0.032 * i, 0.03, 0.28), Color("dffffa"), Basis(Vector3.UP, -s * 0.34))
		"traffic", "gate", "boom", "ramp", "driveway", "entrance":
			return Studio.mesh("out_" + kind) as ArrayMesh
		"light_signal":
			return Studio.mesh("out_lens") as ArrayMesh
		_:
			push_error("Unknown vehicle part: " + kind)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.vertices
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
