extends RefCounted
## Модели кварталов. Храним только сетки и материалы, чтобы копии, включая
## полупрозрачную модель для примерки, жили независимо друг от друга.

const D = preload("res://scripts/defs.gd")
const Catalog = preload("res://scripts/island/catalog.gd")
const Props = preload("res://scripts/island/props.gd")
const Shapes = Props.Shapes
const Architecture = preload("res://scripts/island/architecture.gd")
const Attractions = preload("res://scripts/island/attractions.gd")
const Roads = preload("res://scripts/harbor/terrain_roads.gd")
const VARIED := ["house", "cafe", "palm", "wildpalm", "agave", "rock", "trailer", "townhouse",
	"cottage", "apartments", "umbrella", "domino", "cushion", "jacaranda"]
const WILD := ["agave", "rock", "wildpalm"]
const INK := Color("394657")
const PLASTER := Color("fff3dc")
const TURQUOISE := Color("148989")
const RED := Color("e85041")
const YELLOW := Color("ffa839")
const GRAVEL := Color("7e8191")

var windows := StandardMaterial3D.new()
var light_on := ShaderMaterial.new()
var light_off := ShaderMaterial.new()
var paint := StandardMaterial3D.new()
var palm := ShaderMaterial.new()
var meshes := {}


func _init() -> void:
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	paint.metallic_specular = 0.0
	palm.shader = preload("res://scripts/harbor/terrain_palm.gdshader")
	light_on.shader = preload("res://scripts/harbor/terrain_windows.gdshader")
	light_off.shader = light_on.shader
	light_on.set_shader_parameter("occupied", true)
	light_off.set_shader_parameter("occupied", false)
	windows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lighting(0.0)


func lighting(dark: float, wind := 0.0) -> void:
	windows.albedo_color = Color("7ac3cd").lerp(Color("ffcf74"), smoothstep(0.0, 0.42, dark))
	light_on.set_shader_parameter("dusk", dark)
	light_off.set_shader_parameter("dusk", dark)
	palm.set_shader_parameter("wind", wind)


static func extent(node: Node3D) -> AABB:
	if node is MeshInstance3D:
		return node.get_aabb()
	var result := AABB()
	for child in node.get_children():
		var box: AABB = child.transform * extent(child)
		result = box if result.size == Vector3.ZERO else result.merge(box)
	return result


func model(kind: String, style: int) -> Node3D:
	style = posmod(style, 4)
	var key := kind + str(style) if kind in VARIED else kind
	var root := Node3D.new()
	if not meshes.has(key):
		var s := Props.new()
		_draw(s, kind, style)
		# Тёплая охра у основания, тёмные свесы. Даёт объём на телефоне
		# с отключёнными картами теней.
		for i in s.m.vertices.size():
			var base := 1.0 - smoothstep(0.0, 0.56, s.m.vertices[i].y)
			var shade := maxf(-s.m.normals[i].y, 0.0)
			s.m.colors[i] *= Color.WHITE.lerp(Color("b59290"), 0.48 * base + 0.30 * shade)
		if not s.m.vertices.is_empty():
			s.m.instance(root, palm if kind in ["palm","wildpalm","jacaranda"] else paint)
		if not s.lamps.vertices.is_empty():
			# Каждая прямоугольная рама содержит 12 треугольников.
			# Круглые лампы и одиночные окна зажигаются целиком.
			var groups := s.lamps.vertices.size() / 36
			var rooms := groups > 2 and s.lamps.vertices.size() % 36 == 0
			for j in s.lamps.colors.size():
				var slot := (j/36) % 255 if rooms else 0
				s.lamps.colors[j].a = slot/255.0
			s.lamps.instance(root, windows)
		var scale := _scale(kind)
		meshes[key] = []
		for part in root.get_children():
			part.scale = scale
			meshes[key].append([part.mesh, part.material_override, scale])
	else:
		for part in meshes[key]:
			var copy := MeshInstance3D.new()
			copy.mesh = part[0]
			copy.material_override = part[1]
			copy.scale = part[2]
			root.add_child(copy)
	if kind == "pier_wheel":
		var wheel := Attractions.add_wheel(root, windows)
		wheel.scale = _scale(kind)
		wheel.position *= wheel.scale
		wheel.name = "Wheel"
	return root


static func _scale(kind: String) -> Vector3:
	if kind in ["airport", "garage", "parking", "crossing"] or kind in Roads.PAVING:
		return Vector3.ONE
	if kind.begins_with("t_"):
		return Vector3(3.2, 1, 3.2)
	if kind in ["house", "cafe"]:
		return Vector3(0.91, 1, 0.86)
	if kind in ["platform", "umbrella", "domino", "cushion", "cattree", "jacaranda", "statue", "billboard"]:
		return Vector3(1.42, 1.2, 1.42)
	var w := D.size_of(kind)
	return Vector3(w, 1.0 + (w - 1) * 0.44, w)


static func _draw(s: Props, kind: String, style: int) -> void:
	if kind.begins_with("t_"):
		s.ground_tile(Catalog.kind(kind))
		return
	if kind in Roads.PAVING:
		Roads.draw(s.m, kind, 5, 10 if kind == "crossing" else 5, false, false)
		return
	match kind:
		"house", "cafe": s.house(style, kind == "cafe")
		"shop": s.shop()
		"townhall": s.hall()
		"flowers": s.flowers()
		"bench": s.bench()
		"palm", "wildpalm": s.palm(3.15 + style * 0.27)
		"fountain": s.fountain()
		"lantern": s.lamp()
		"lighthouse": s.lighthouse()
		"agave": _agave(s.m, style)
		"rock": _rocks(s.m, style)
		"airport": _airport(s)
		"parking", "garage": _parking(s, kind == "garage")
		_:
			if Catalog.category(kind) in range(2, 10):
				Architecture.draw(s, kind, style)
			else:
				Attractions.draw(s, kind, style)


static func _agave(m: Shapes, style: int) -> void:
	for j in 17:
		var rot := Basis(Vector3.UP, j * 2.4 + style)
		var radial := rot.z
		var b := 0.28 + j * 0.044
		var tip := Vector3.UP * (1.22 - b) + radial * b
		var back := (tip * 0.46 - radial * 0.09 + Vector3.UP * 0.18)
		var corner := back - Vector3.UP * 0.09 + radial * 0.06
		var left := corner - rot.x * 0.13
		var right := corner + rot.x * 0.13
		var paint: Color = [Color("237864"), Color("529966"), Color("80ac65")][j % 3]
		m._triangle(Vector3.ZERO, left, back, paint.darkened(0.21), -rot.x)
		m._triangle(Vector3.ZERO, right, back, paint, rot.x)
		m._triangle(tip, left, back, paint, Vector3.UP)
		m._triangle(tip, right, back, paint.lightened(0.17), Vector3.UP)
		m.face(Vector3.ZERO, left, tip, right, paint.darkened(0.18), -Vector3.UP)


static func _rocks(m: Shapes, style: int) -> void:
	for j in 3:
		var p := Vector3(cos(j * 2.24 + style), 0.04, sin(j * 2.24 + style)) * 0.44
		var tint := Color("af8170").lerp(Color("eeb888"), (style + j) * 0.17)
		var r := 0.91 - j * 0.25
		m.ball(p, Vector3(0.79, 0.81 + 0.14 * style, 0.97) * r, tint, 6, 4)
		m.ball(p + Vector3(0.23, 0, 0.30), Vector3(0.52, 0.21, 0.71) * r, tint.darkened(0.19), 5, 3)


static func _airport(s: Props) -> void:
	var m := s.m
	m.box(Vector3(0, 0.10, 0), Vector3(9.26, 0.20, 9.18), GRAVEL)
	m.box(Vector3(0, 0.23, 2.667), Vector3(8.67, 0.06, 2.85), INK)
	for i in 9:
		m.box(Vector3((i - 4) * 0.81, 0.267, 2.667), Vector3(0.47, 0.016, 0.10), PLASTER)
	for side in [-1, 1]:
		for i in 6:
			m.box(Vector3(side * 3.92, 0.267, 1.72 + i * 0.38), Vector3(0.53, 0.016, 0.19), PLASTER)
		for i in 11:
			s.lamps.disk((i - 5) * 0.81, 0.2, 2.667 + 1.48 * side, 0.045, 0.10, Color.WHITE, -1, 5)
	m.box(Vector3(0, 1.45, -1.86), Vector3(8.23, 2.66, 3.64), PLASTER)
	s.lamps.box(Vector3(0, 2.08, -1.86), Vector3(8.26, 1.11, 3.68), Color.WHITE)
	for j in 14:
		m.box(Vector3((j - 6.5) * 0.63, 2.12, -1.86), Vector3(0.09, 1.29, 3.82), TURQUOISE)
	m.box(Vector3(0, 2.94, -1.86), Vector3(8.94, 0.40, 4.25), TURQUOISE)
	m.box(Vector3(0, 2.82, -1.86), Vector3(9.02, 0.11, 4.36), PLASTER)
	s.lamps.box(Vector3(0, 0.89, 0), Vector3(1.38, 1.4, 0.14), Color.WHITE)
	m.box(Vector3(0, 1.53, 0.31), Vector3(2.2, 0.12, 0.89), YELLOW)
	for x in [-2.92, 0.0]:
		m.disk(x, 3.14, -1.85, 1.35, 0.007, PLASTER, -1, 24)
		m.disk(x, 3.146, -1.85, 1.24, 0.008, INK, -1, 24)
		m.box(Vector3(x, 3.157, -1.85), Vector3(0.86, 0.006, 0.21), PLASTER)
		for side in [-1, 1]:
			m.box(Vector3(x + side * 0.44, 3.157, -1.85), Vector3(0.2, 0.006, 1.49), PLASTER)
	m.disk(2.92, 3.10, -1.85, 0.74, 2.65, PLASTER, 0.51)
	m.disk(2.92, 5.57, -1.85, 0.63, 0.51, TURQUOISE, 1.31)
	s.lamps.disk(2.92, 6.08, -1.85, 1.13, 0.85, Color.WHITE, 1.27)
	m.disk(2.92, 6.93, -1.85, 1.38, 0.27, TURQUOISE, 1.04)
	m.disk(2.92, 7.19, -1.85, 0.06, 1.13, INK)
	m.disk(2.92, 8.19, -1.85, 0.09, 0.19, RED)


static func _parking(s: Props, garage: bool) -> void:
	var m := s.m
	if not garage:
		m.box(Vector3(0, 0.045, 0), Vector3(3.12, 0.09, 3.12), GRAVEL)
		for side in [-1, 0, 1]:
			m.box(Vector3(side * 1.49, 0.10, 0), Vector3(0.046, 0.02, 2.93), PLASTER)
		m.box(Vector3(0, 0.10, 0), Vector3(3.02, 0.02, 0.068), PLASTER)
		return
	for lvl in 4:
		var y := 0.13 + lvl * 1.11
		m.box(Vector3(0, y - 0.065, 0), Vector3(5.84, 0.13, 5.84), GRAVEL)
		for side in [-1, 1]:
			m.box(Vector3(side * 2.83, y + 0.06, 0), Vector3(0.16, 0.21, 5.83), PLASTER)
			for i in 6:
				m.box(Vector3(i - 2.5, y + 0.003, side * 1.28), Vector3(0.038, 0.006, 1.92), PLASTER)
			for half in [-1, 1]:
				m.box(Vector3(half * 1.92, y + 0.03, side * 2.88), Vector3(1.91, 0.22, 0.13), TURQUOISE)
				if lvl < 3:
					m.box(Vector3(side * 2.72, y + 0.56, half * 2.63), Vector3(0.27, 1.12, 0.32), PLASTER)
					s.lamps.box(Vector3(side * 2.72, y + 0.94, half * 2.63), Vector3(0.29, 0.12, 0.34), Color.WHITE)
				m.box(Vector3(side * 2.72, y + 0.16, half * 2.63), Vector3(0.31, 0.30, 0.36), YELLOW)


static func scaffold(size: int, height: float) -> Node3D:
	var m := Shapes.new()
	var edge := size * 1.52
	var h := clampf(height, 1.92, 5.4)
	for side in [-1, 1]:
		for depth in [-1, 1]:
			m.box(Vector3(side * edge, h * 0.5, depth * edge), Vector3(0.095, h, 0.095), YELLOW)
			for bar in 4:
				m.box(Vector3(side * edge, bar * 0.16 + 0.11, depth * edge), Vector3(0.12, 0.08, 0.12), INK)
		m.box(Vector3(edge * side, h * 0.65, 0), Vector3(0.13, 0.10, 2.02 * edge), YELLOW)
		m.rod(Vector3(side * edge, 0.07, -edge), Vector3(side * edge, h * 0.65, edge), 0.04, INK, -1, 4)
		m.box(Vector3(0, h, edge * side), Vector3(2.02 * edge, 0.10, 0.13), YELLOW)
		m.box(Vector3(0, 0.50, edge * side), Vector3(2.02 * edge, 0.24, 0.09), RED)
		for i in 8:
			m.box(Vector3((i - 3.5) * edge * 0.25, 0.50, edge * side), Vector3(edge * 0.11, 0.25, 0.11), PLASTER)
	var root := Node3D.new()
	m.instance(root)
	return root


static func flower_boxes(m: Shapes, size: int, level: int) -> void:
	# Высаживаем герань вдоль фасада после каждого улучшения.
	for j in range(1, level):
		var x := (1 if j == 1 else -1) * (size * 1.42 - 0.32)
		var p := Vector3(x, 0.16, size * 1.50)
		m.box(p, Vector3(0.79, 0.32, 0.24), Color("bc6140"))
		m.box(p + Vector3.UP * 0.14, Vector3(0.84, 0.10, 0.31), PLASTER)
		for k in 5:
			var q := p + Vector3((k - 2) * 0.15, 0.24, 0.04 * cos(float(k)))
			m.ball(q, Vector3(0.16, 0.14, 0.14), Color("57914e"), 5, 3)
			m.ball(q + Vector3.UP * (0.12 + 0.05 * sin(k)), Vector3(0.10, 0.09, 0.09), RED if k % 2 else YELLOW, 5, 3)


static func patio(m: Shapes, kind: String, yaw: float, direction: Vector2i) -> void:
	# Видимые эффекты соседства из world.patios. Столик кафе встаёт
	# на настил, а к лавочке у библиотеки добавляется буккроссинг.
	if kind == "bench":
		m.frame.basis = Basis(Vector3.UP, yaw)
		m.box(Vector3(0.98, 0.33, -0.07), Vector3(0.51, 0.66, 0.29), Props.BARK)
		m.box(Vector3(0.98, 0.48, 0.08), Vector3(0.43, 0.32, 0.04), INK)
		for j in 4:
			var height := 0.24 - j % 3 * 0.04
			var tint: Color = [RED, PLASTER, TURQUOISE, YELLOW][j]
			m.box(Vector3(0.83 + j*0.102, 0.32 + height*0.5, 0.099), Vector3(0.082,height,0.12),tint)
		m.box(Vector3(0.98, 0.69, -0.02), Vector3(0.58, 0.08, 0.40), TURQUOISE)
	elif kind == "domino":
		m.frame.basis = Basis(Vector3.UP, atan2(direction.x, direction.y))
		for j in 10:
			var tone := Color("e2ad7f") if j % 3 else Color("da986e")
			m.box(Vector3(0, 0.014, (j - 4.5) * 0.316), Vector3(3.13,0.036,0.304),tone)
		m.box(Vector3(0, 0.041, 1.17), Vector3(1.09, 0.019, 0.76), PLASTER)
		for side in [-1,1]:
			m.box(Vector3(0.42 * side, 0.057, 1.17), Vector3(0.07,0.018,0.71), RED)
	m.frame = Transform3D.IDENTITY
