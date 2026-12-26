extends RefCounted
## Местные оси: нос +Z, колёса на Y=0, у лодок здесь ватерлиния.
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
	match kind:
		"light":
			return Studio.mesh("out_beacon") as ArrayMesh
		"light_pair":
			return Studio.mesh("out_headlights") as ArrayMesh
		"taxi", "police", "sport", "car", "convertible", "bus", "mail", "ambulance", "fire", \
				"van", "truck", "cargo", "empty", "heli", "boat", "yacht", "ride_bus", "ride_bike", "ride_car":
			return painted(kind, paint)
		"train", "coach", "plane", "rotor", "driver", "crank", "wheel", "rim", "observation", "ferry", \
				"glass_car", "glass_sport", "glass_truck", "glass_bus":
			return Studio.mesh("vehicle_" + kind) as ArrayMesh
		"foam":
			return Studio.mesh("out_wake") as ArrayMesh
		"traffic", "gate", "boom", "ramp", "driveway", "entrance":
			return Studio.mesh("out_" + kind) as ArrayMesh
		"light_signal":
			return Studio.mesh("out_lens") as ArrayMesh
		_:
			push_error("Unknown vehicle part: " + kind)
	return null
