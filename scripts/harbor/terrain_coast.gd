extends RefCounted
## Мелкие детали принадлежат земле. При застройке исчезают вместе с травой,
## а при освобождении участка возвращаются в прежние места.
const Shapes = preload("res://scripts/harbor/shapes.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const D = preload("res://scripts/defs.gd")
static var stamps := {}


static func horizon(parent: Node3D, glow: Material, paint: Material) -> void:
	var span := Vector2(D.W, D.H) * 3.2
	var islet := Vector3(span.x * 0.63, 0, span.y + 32)
	Studio.place(parent, "out_light_islet").position = islet
	Studio.place(parent, "out_arch").position = Vector3(span.x + 39, 0, span.y * 0.55)
	Studio.place(parent, "out_cliffs").position = Vector3(span.x * 0.47, 0, -55)
	Studio.place(parent, "out_butte").position = Vector3(-35, 0, span.y * 0.31)
	var tower := Studio.place(parent, "out_lighthouse")
	tower.position = islet + Vector3.UP * 4.85
	tower.scale = Vector3.ONE * 2.8
	for part in parent.get_children():
		if part is MeshInstance3D and part.material_override == Studio.painted():
			part.material_override = paint
	var light := Studio.place(tower, "out_lighthouse_glass")
	light.material_override = glow


## Одна отрисовка на участок вместе с травой и полевыми цветами.
## Разворачиваем индексы каждой модели только при первом использовании.
static func _stamp(m: Shapes, key: String, p: Vector3, yaw: float, size := 1.0, phase := -1.0) -> void:
	if not stamps.has(key):
		var data := Studio.mesh(key).surface_get_arrays(0)
		var src := Shapes.new()
		for index in data[Mesh.ARRAY_INDEX]:
			src.vertices.append(data[Mesh.ARRAY_VERTEX][index])
			src.normals.append(data[Mesh.ARRAY_NORMAL][index])
			src.colors.append(data[Mesh.ARRAY_COLOR][index])
		stamps[key] = src
	var part: Shapes = stamps[key]
	var rot := Basis(Vector3.UP, yaw)
	m.vertices.append_array(Transform3D(rot.scaled(Vector3.ONE*size), p) * part.vertices)
	m.normals.append_array(Transform3D(rot, Vector3.ZERO) * part.normals)
	if phase < 0:
		m.colors.append_array(part.colors)
	else:
		# Вся модель краба двигается с одной фазой, заданной номером клетки.
		for color in part.colors:
			m.colors.append(Color(color, phase))


static func shore(m: Shapes, i: int, center: Vector3, inward: Vector3) -> void:
	var side := inward.cross(Vector3.UP)
	var spot := center + side * sin(i * 4.43) * 0.56 + inward * (0.73 + 0.30 * cos(i * 3.77))
	var angle := atan2(inward.x, inward.z)
	var choice := (i * 331) % 97
	if choice < 12:
		_stamp(m, "out_starfish", spot, i)
		for j in 3:
			var p := spot + side * (0.35 + j*0.21) + inward * (0.25 * sin(i+j))
			_stamp(m, "out_shell", p, angle+i+j*2.35, 1.0-j*.11)
	elif choice < 19:
		_stamp(m, "out_crab", spot, angle, 1.0, 0.62 + 0.28 * (i % 71) / 71.0)
	elif choice < 30:
		_stamp(m, "out_branch", spot, angle)
	elif choice < 62:
		_stamp(m, "out_dune", spot + inward*0.58, i)
	elif choice < 83:
		for j in 4:
			var p := spot + side * (j*0.32 - 0.36) + inward * (0.28 * sin(i+j) - 0.40)
			_stamp(m, "out_stone_" + str(j%2), p, angle+j*0.84, 0.34 - 0.067*j)


static func wildflowers(m: Shapes, p: Vector3, i: int, kind: int) -> void:
	var key := "out_yucca" if kind == D.DRY else "out_bloom_" + str(i%3)
	_stamp(m, key, p, i, 0.93 + 0.19 * cos(i*1.52))


static func understory(m: Shapes, p: Vector3, i: int, kind: int) -> void:
	if kind == D.SAND or kind == D.MOUNTAIN:
		var pale := kind == D.SAND
		_stamp(m, "out_stone_1" if pale else "out_stone_0", p, i, .086 + .028*sin(i*1.48))
		return
	var key := "out_grass_" + str(2 if kind == D.DRY else i%2)
	if kind == D.MEADOW:
		key = "out_bloom_" + str(i%3)
	_stamp(m, key, p, i*2.39, .95 + .19*sin(i*2.48))
