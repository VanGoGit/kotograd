extends RefCounted
## Местные оси: нос +Z, колёса на Y=0, у лодок здесь ватерлиния.
const Shapes = preload("res://scripts/island/shapes.gd")
const Vehicle = preload("res://scripts/island/vehicle_models.gd")
const INK := Color("29334a")
const GLASS := Color("527f96")
const EDGE := Color("accecf")
const IVORY := Color("fff3db")
const STEEL := Color("879fb5")
const CHERRY := Color("eb474c")
const GOLD := Color("ffc44c")
const BLUE := Color("30569b")
const SKY := Color("a4ddf2")


static func make(kind: String, paint: Color) -> ArrayMesh:
	var m := Shapes.new()
	match kind:
		"light":
			m.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		"light_pair":
			for x in [-0.29, 0.29]:
				m.box(Vector3(x, 0, 0), Vector3(0.135, 0.076, 0.024), Color.WHITE)
		"head":
			_head(m, paint)
		"taxi", "police", "sport", "car", "convertible":
			_sedan(m, kind, paint)
		"bus", "mail", "ambulance", "fire", "van", "truck", "cargo", "empty":
			_truck(m, kind, paint)
		"train", "coach", "plane":
			var v := Vehicle.new()
			if kind == "plane":
				v.plane(m, CHERRY)
			else:
				v.tram(m, BLUE if kind == "train" else Color("447fa9"))
				if kind == "train":
					m.box(Vector3(0, 0.345, 0.65), Vector3(0.31, 0.13, 0.034), GOLD)
			v.free()
		"heli":
			_heli(m, paint)
		"rotor":
			for i in 3:
				var turn := Basis(Vector3.UP, TAU * i / 3)
				m.box(turn * Vector3(0, 0, 0.57), Vector3(0.11, 0.03, 1.06), INK, turn)
				m.box(turn * Vector3(0, 0, 1.115), Vector3(0.11, 0.03, 0.095), GOLD, turn)
		"boat", "yacht":
			_hull(m, kind, paint)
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


## Скруглённые углы капота и разные наклоны стоек вместо прямоугольных кузовов.
## Каждый пояс задаётся полуосями X и Z, высотой и сдвигом к носу.
static func _band(m: Shapes, a: Vector4, b: Vector4, paint: Color) -> void:
	var start := Vector3(0, b.y, b.w)
	var prev := Vector3.ZERO
	var low := Vector3.ZERO
	for v in [Vector2(1, 0.8), Vector2(0.75, 1), Vector2(-0.75, 1), Vector2(-1, 0.8),
			Vector2(-1, -0.8), Vector2(-0.75, -1), Vector2(0.75, -1), Vector2(1, -0.8), Vector2(1, 0.8)]:
		var top := Vector3(v.x * b.x, b.y, v.y * b.z + b.w)
		var base := Vector3(v.x * a.x, a.y, v.y * a.z + a.w)
		if prev != Vector3.ZERO:
			m.face(low, prev, top, base, paint, top + prev - 2 * start)
			m.face(start, prev, top, start, paint, Vector3.UP)
		prev = top
		low = base


static func _head(m: Shapes, paint: Color) -> void:
	m.box(Vector3.ZERO, Vector3(0.36, 0.28, 0.29), paint)
	m.box(Vector3(0, -0.058, 0.147), Vector3(0.15, 0.106, 0.031), IVORY)
	m.box(Vector3(0, -0.014, 0.171), Vector3(0.045, 0.034, 0.025), Color("cd6361"))
	for s in [-1, 1]:
		m.rod(Vector3(s * 0.11, 0.115, 0), Vector3(s * 0.166, 0.242, 0.04), 0.096, paint, 0.012, 4)
		m.box(Vector3(0.092 * s, 0.032, 0.15), Vector3(0.04, 0.057, 0.021), INK)


static func _chassis(m: Shapes, length: float, axle: float) -> void:
	m.box(Vector3(0, 0.194, 0), Vector3(0.678, 0.119, length * 1.91), INK)
	for s in [-1, 1]:
		for z in [-axle, axle]:
			m.rod(Vector3(0.274 * s, 0.16, z), Vector3(0.434 * s, 0.16, z), 0.16, INK, -1, 8)
			m.rod(Vector3(0.434 * s, 0.16, z), Vector3(0.45 * s, 0.16, z), 0.084, EDGE, -1, 6)
		m.box(Vector3(0, 0.235, s * length), Vector3(0.683, 0.07, 0.057), STEEL)
		m.box(Vector3(0.29 * s, 0.339, length), Vector3(0.137, 0.08, 0.039), IVORY)
		m.box(Vector3(0.29 * s, 0.339, -length), Vector3(0.137, 0.08, 0.039), CHERRY)
	m.box(Vector3(0, 0.326, length), Vector3(0.245, 0.064, 0.023), INK)
	m.box(Vector3(0, 0.329, -length), Vector3(0.142, 0.064, 0.023), IVORY)


static func _sedan(m: Shapes, kind: String, paint: Color) -> void:
	_chassis(m, 0.795, 0.497)
	var sport := kind == "sport"
	var belt := 0.416 if sport else 0.465
	_band(m, Vector4(0.4, 0.182, 0.795, 0), Vector4(0.433, belt, 0.795, 0), paint)
	if kind == "convertible":
		m.box(Vector3(0, 0.473, -0.066), Vector3(0.722, 0.03, 0.825), INK)
		m.box(Vector3(0, 0.569, -0.35), Vector3(0.58, 0.206, 0.094), Color("ac6850"))
		m.box(Vector3(0, 0.56, 0.338), Vector3(0.673, 0.22, 0.042), SKY, Basis(Vector3.RIGHT, -0.5))
	else:
		var roof := 0.642 if sport else 0.765
		_band(m, Vector4(0.376, belt, 0.55, -0.036), Vector4(0.313, roof, 0.32, -0.09), GLASS)
		_band(m, Vector4(0.33, roof, 0.35, -0.09), Vector4(0.299, roof + 0.049, 0.3, -0.09), paint)
		for s in [-1, 1]:
			m.rod(Vector3(s * 0.38, belt, -0.147), Vector3(s * 0.314, roof, -0.13), 0.024, paint, -1, 4)
	match kind:
		"sport":
			m.box(Vector3(0, 0.538, -0.705), Vector3(0.859, 0.054, 0.119), INK)
			for s in [-1, 1]:
				m.box(Vector3(s * 0.27, 0.48, -0.697), Vector3(0.04, 0.131, 0.04), INK)
				m.box(Vector3(s * 0.074, belt, 0.672), Vector3(0.093, 0.018, 0.25), IVORY)
		"taxi":
			m.box(Vector3(0, 0.88, 0.011), Vector3(0.345, 0.14, 0.19), GOLD)
			for i in 3:
				m.box(Vector3(0.102 * (i - 1), 0.88, 0.011), Vector3(0.046, 0.065, 0.212), INK)
			for s in [-1, 1]:
				for i in 4:
					m.box(Vector3(s * 0.43, 0.395, (i - 1.5) * 0.222), Vector3(0.024, 0.083, 0.112), INK)
		"police":
			for s in [-1, 1]:
				m.box(Vector3(s * 0.424, 0.35, 0), Vector3(0.042, 0.131, 0.94), BLUE)
				m.box(Vector3(s * 0.445, 0.357, 0.054), Vector3(0.03, 0.15, 0.15), GOLD, Basis(Vector3.RIGHT, PI / 4))
			m.box(Vector3(0, 0.83, -0.061), Vector3(0.581, 0.046, 0.14), INK)


static func _truck(m: Shapes, kind: String, paint: Color) -> void:
	_chassis(m, 1.025, 0.656)
	m.box(Vector3(0, 0.354, 0), Vector3(0.797, 0.318, 2.043), paint)
	if kind == "bus":
		m.box(Vector3(0, 0.691, 0), Vector3(0.786, 0.401, 2.025), GLASS)
		m.box(Vector3(0, 0.933, 0), Vector3(0.83, 0.104, 2.076), IVORY)
		for s in [-1, 1]:
			for i in 5:
				m.box(Vector3(s * 0.39, 0.691, (i - 2) * 0.474), Vector3(0.042, 0.452, 0.052), IVORY)
			m.box(Vector3(s * 0.398, 0.403, 0), Vector3(0.03, 0.062, 1.94), IVORY)
			m.box(Vector3(0, 0.842, s * 1.021), Vector3(0.411, 0.172, 0.039), INK)
			m.box(Vector3(0, 0.842, s * 1.053), Vector3(0.055, 0.112, 0.03), GOLD)
		return
	var nose := IVORY if kind in ["cargo", "empty"] else paint
	_band(m, Vector4(0.393, 0.514, 0.354, 0.667), Vector4(0.373, 0.825, 0.301, 0.639), GLASS)
	m.box(Vector3(0, 0.848, 0.639), Vector3(0.78, 0.068, 0.639), nose)
	if kind in ["truck", "cargo", "empty", "fire"]:
		m.box(Vector3(0, 0.52, -0.371), Vector3(0.749, 0.023, 1.223), STEEL)
		for s in [-1, 1]:
			m.box(Vector3(s * 0.381, 0.594, -0.378), Vector3(0.054, 0.205, 1.274), paint)
		if kind == "fire":
			for s in [-1, 1]:
				m.box(Vector3(s * 0.212, 0.77, -0.38), Vector3(0.046, 0.061, 1.148), IVORY)
				m.box(Vector3(s * 0.396, 0.552, -0.38), Vector3(0.044, 0.046, 1.146), IVORY)
			for i in 6:
				m.box(Vector3(0, 0.774, -0.87 + i * 0.204), Vector3(0.427, 0.05, 0.044), STEEL)
		elif kind != "empty":
			for i in 3:
				var p := Vector3(0, 0.711, -0.777 + 0.404 * i)
				m.box(p, Vector3(0.663, 0.367, 0.368), paint if kind == "cargo" else Color("be8358"))
				m.box(p, Vector3(0.081, 0.378, 0.375), IVORY)
		return
	m.box(Vector3(0, 0.734, -0.381), Vector3(0.828, 0.559, 1.29), paint)
	for s in [-1, 1]:
		var at := Vector3(s * 0.419, 0.75, -0.38)
		match kind:
			"ambulance":
				m.box(at, Vector3(0.025, 0.335, 0.116), CHERRY)
				m.box(at, Vector3(0.025, 0.116, 0.335), CHERRY)
			"mail":
				m.box(at, Vector3(0.025, 0.305, 0.484), IVORY)
				for k in [-1, 1]:
					m.box(at + Vector3(s * 0.013, 0.042, k * 0.101), Vector3(0.025, 0.042, 0.245),
						BLUE, Basis(Vector3.RIGHT, -k * 0.587))
	m.box(Vector3(0, 0.721, -1.03), Vector3(0.027, 0.538, 0.023), STEEL)


static func _heli(m: Shapes, paint: Color) -> void:
	m.ball(Vector3(0, 0.595, 0.11), Vector3(0.463, 0.472, 0.753), paint, 10, 6)
	m.ball(Vector3(0, 0.66, 0.415), Vector3(0.448, 0.352, 0.513), GLASS, 10, 5)
	m.rod(Vector3(0, 0.551, -0.2), Vector3(0, 0.784, -1.225), 0.188, paint, 0.072, 7)
	m.box(Vector3(0, 0.876, -1.18), Vector3(0.101, 0.43, 0.213), IVORY, Basis(Vector3.RIGHT, -0.41))
	m.disk(0, 1, 0, 0.05, 0.202, INK)
	for s in [-1, 1]:
		for z in [-0.295, 0.483]:
			m.rod(Vector3(s * 0.21, 0.392, z), Vector3(s * 0.376, 0.042, z), 0.035, STEEL, -1, 5)
		m.rod(Vector3(s * 0.376, 0.042, -0.591), Vector3(s * 0.376, 0.042, 0.709), 0.042, INK, -1, 6)
		m.box(Vector3(s * 0.461, 0.657, -0.04), Vector3(0.045, 0.05, 0.171), IVORY)


static func _hull(m: Shapes, kind: String, paint: Color) -> void:
	_band(m, Vector4(0.345, -0.136, 0.84, -0.06), Vector4(0.476, 0.242, 0.993, 0.04), paint)
	_band(m, Vector4(0.476, 0.242, 0.993, 0.04), Vector4(0.498, 0.325, 1.038, 0.04), IVORY)
	m.box(Vector3(0, 0.338, -0.148), Vector3(0.725, 0.03, 1.147), Color("c1885d"))
	if kind == "boat":
		m.box(Vector3(0, 0.21, -1.019), Vector3(0.26, 0.47, 0.22), INK)
		m.box(Vector3(0, 0.468, 0.274), Vector3(0.675, 0.27, 0.137), SKY, Basis(Vector3.RIGHT, -0.34))
		return
	m.rod(Vector3(0, 0.323, 0.106), Vector3(0, 2.479, 0.106), 0.026, STEEL)
	m.box(Vector3(0, 2.32, -0.054), Vector3(0.044, 0.154, 0.325), CHERRY)
	for i in 5:
		var y := 0.67 + 0.31 * i
		var z := -0.893 + 0.183 * i
		var color := paint if i in [1, 3] else IVORY
		for s in [-1, 1]:
			m.face(Vector3(0, y, 0.103), Vector3(0.175, y, z), Vector3(0.175, y + 0.31, z + 0.183),
				Vector3(0, y + 0.31, 0.103), color, Vector3.RIGHT * s)
			m.face(Vector3(0, y, 0.161), Vector3(-0.141, y, 0.236 - z * 0.79),
				Vector3(-0.141, y + 0.31, 0.236 - (z + 0.183) * 0.79), Vector3(0, y + 0.31, 0.161),
				IVORY, Vector3.RIGHT * s)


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
