extends RefCounted
## Местные оси: нос +Z, колёса на Y=0, у лодок здесь ватерлиния.
const Shapes = preload("res://scripts/island/shapes.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const INK := Color("29334a")
const IVORY := Color("fff3db")
const STEEL := Color("879fb5")
const CHERRY := Color("eb474c")
const GOLD := Color("ffc44c")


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
			_roadside(m, kind)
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


static func _roadside(m: Shapes, kind: String) -> void:
	match kind:
		"traffic":
			m.disk(0, 0, 0, 0.086, 0.211, INK, -1, 6)
			m.disk(0, 0.2, 0, 0.039, 1.14, STEEL, -1, 6)
			m.box(Vector3(0, 1.434, 0), Vector3(0.245, 0.58, 0.19), INK)
			for i in 3:
				m.box(Vector3(0, 1.68 - 0.164 * i, 0.125), Vector3(0.195, 0.028, 0.116), INK)
				m.box(Vector3(0, 1.599 - 0.164 * i, 0.096), Vector3(0.126, 0.122, 0.034), Color("466177"))
		"gate":
			m.box(Vector3(0, 0.37, 0), Vector3(0.183, 0.74, 0.238), GOLD)
			m.box(Vector3(0, 0.632, 0), Vector3(0.211, 0.23, 0.269), INK)
			m.box(Vector3(0, 1.047, 0), Vector3(0.049, 0.811, 0.058), STEEL)
			for s in [-1, 1]:
				m.box(Vector3(0, 1.322, 0), Vector3(0.534, 0.077, 0.075), IVORY, Basis(Vector3.BACK, s * PI / 4))
				m.box(Vector3(0.119 * s, 0.982, 0), Vector3(0.208, 0.211, 0.213), INK)
		"boom":
			for i in 6:
				m.box(Vector3(0.189 + 0.378 * i, 0, 0), Vector3(0.378, 0.082, 0.075), IVORY if i % 2 else CHERRY)
		"ramp":
			m.box(Vector3(0, 0.672, 0), Vector3(0.044, 1.344, 0.044), STEEL)
			m.box(Vector3(0, 1.28, 0), Vector3(0.729, 0.487, 0.068), IVORY)
			m.box(Vector3(0, 1.28, 0), Vector3(0.676, 0.439, 0.072), Color("158878"))
			for s in [-1, 1]:
				m.box(Vector3(0.084 * s, 1.348, 0), Vector3(0.235, 0.06, 0.095), IVORY, Basis(Vector3.BACK, -s * PI / 4))
			m.box(Vector3(0, 1.26, 0), Vector3(0.058, 0.251, 0.095), IVORY)
		"driveway", "entrance":
			m.box(Vector3.ZERO, Vector3(1.634, 0.054, 1), Color("afaab0"))
			for s in [-1, 1]:
				m.box(Vector3(0.834 * s, 0.022, 0), Vector3(0.096, 0.067, 1), IVORY)
			if kind == "entrance":
				for i in 5:
					m.box(Vector3(0.32 * (i - 2), 0.035, -0.36), Vector3(0.18, 0.012, 0.061), IVORY)
				for s in [-1, 1]:
					m.box(Vector3(0.162 * s, 0.035, 0.142), Vector3(0.443, 0.014, 0.081), GOLD, Basis(Vector3.UP, s * PI / 4))
