extends RefCounted
## Модули улиц в метрах. Биты 1 / 2 / 4 / 8 ведут к +Z / +X / -Z / -X.
const Props = preload("res://scripts/island/props.gd")
const Attractions = preload("res://scripts/island/attractions.gd")
const Shapes = Props.Shapes
const PAVING := ["road", "path", "blvd", "flamingotile", "pawtile", "highway", "rail", "crossing"]
const DIRECTIONS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const TAR := Color("42556a")
const EDGE := Color("9b857b")
const CONCRETE := Color("e2cab0")
const LIGHT := Color("fff5d8")
const YELLOW := Color("ffbf51")
const BLUE := Color("33797d")
const TIMBER := Color("844e3c")
const STEEL := Color("d3dcdb")
const RED := Color("d9573f")
const UP := Vector3.UP
const RISE := 0.095
var templates := {}


static func links(world, i: int, track: bool) -> int:
	var bits := 0
	var p := Vector2i(i % world.W, i / world.W)
	for j in 4:
		var q: Vector2i = p + DIRECTIONS[j]
		if world.is_rail(q.x, q.y) if track else world.is_drivable(q.x, q.y):
			bits |= 1 << j
	return bits


static func axis(mask: int) -> int:
	if mask in [1, 4, 5, 0]:
		return 5
	if mask in [2, 8, 10]:
		return 10
	return mask


static func draw(m: Shapes, kind: String, road: int, rail: int, zebra: bool, bridge: bool, variant := 0, turn := 0) -> void:
	# Одиночный участок сохраняет ориентацию при примерке. Как только
	# дорога получает соседа, соединение задаёт направление движения.
	if turn % 2:
		if road == 0 and kind != "flamingotile":
			road = 10
		if rail == 0:
			rail = 10
	var straight := axis(road)
	var track := axis(rail)
	if kind == "rail":
		straight = track
	elif kind == "crossing" and rail == 0:
		track = 10 if straight == 5 else 5
	elif kind == "crossing" and road == 0:
		straight = 10 if track == 5 else 5
	if kind in ["road", "highway", "crossing"]:
		_street(m, straight, kind == "highway", zebra, kind == "crossing")
	if kind in ["rail", "crossing"]:
		_railway(m, track, kind == "crossing")
	elif kind == "path":
		m.frame.basis = Basis(UP, turn * PI * 0.5)
		_sandstone(m, variant)
		m.frame = Transform3D.IDENTITY
	elif kind in ["blvd", "pawtile", "flamingotile"]:
		var s := Props.new()
		s.m = m
		var basis := Basis(UP, turn * PI * 0.5) * Basis.from_scale(Vector3(3.2, 1, 3.2))
		m.frame = Transform3D(basis, Vector3.UP * 0.024)
		Attractions.draw(s, kind, 0)
		m.frame = Transform3D.IDENTITY
		if kind == "flamingotile":
			for j in 4:
				if road & (1 << j):
					m.frame.basis = Basis(UP, j * PI * 0.5)
					_stripe(m, 0, 1.44, 2.36, 0.32, 0.087, Color("61ada8"))
			m.frame = Transform3D.IDENTITY
	if bridge:
		_bridge(m, straight)


static func _stripe(m: Shapes, x: float, z: float, w: float, d: float, y: float, tint: Color) -> void:
	m.face(Vector3(x-w*0.5,y,z-d*0.5), Vector3(x+w*0.5,y,z-d*0.5),
		Vector3(x+w*0.5,y,z+d*0.5), Vector3(x-w*0.5,y,z+d*0.5), tint, UP)


static func _sandstone(m: Shapes, variant: int) -> void:
	# Нерегулярная перевязка песчаника. Узкие швы продолжаются на
	# соседнем участке, а у камня разный оттенок на ребре и в центре.
	m.box(Vector3(0,0.036,0), Vector3(3.2,0.108,3.2), Color("b59d83"))
	var tones := [Color("dab990"),Color("e5cda9"),Color("d7b490"),Color("eac3a1")]
	for row in 4:
		var bottom := (row - 2) * 0.8 + 0.013
		var top := bottom + 0.774
		var slots := 3 if row % 2 == 0 else 4
		for k in slots:
			var left := maxf(-1.6, (k - slots * 0.5) * 1.06667) + 0.013
			var right := minf(1.6, (k+1 - slots * 0.5) * 1.06667) - 0.013
			var shade: Color = tones[(k+row*3+variant*(row+1))%4]
			var a := Vector3(left,0.096,bottom)
			var b := Vector3(right,0.096,bottom)
			var c := Vector3(right,0.096,top)
			var d := Vector3(left,0.096,top)
			var p := a.lerp(c,0.32 + 0.12 * ((k + variant)%4))
			m._triangle(a,b,p,shade.lightened(0.028),UP)
			m._triangle(c,d,p,shade.darkened(0.02),UP)
			m._triangle(b,c,p,shade,UP)
			m._triangle(a,d,p,shade,UP)
	if variant == 1:
		_fish_tile(m)


static func _fish_tile(m: Shapes) -> void:
	# Enamel inlay in the sandstone. The same gold fish as the fountain
	# and the clasp on the mayor's jacket, all in the street's draw call.
	var center := UP * 0.102
	var lagoon := Color("228987")
	for i in 12:
		var a := Vector3.RIGHT.rotated(UP, TAU * i / 12)
		var b := Vector3.RIGHT.rotated(UP, TAU * (i+1) / 12)
		m.face(center+a*0.49,center+b*0.49,center+b*0.57,center+a*0.57,lagoon if i%2 else LIGHT,UP)
		m._triangle(center,center+a*0.49,center+b*0.49,lagoon,UP)
	var nose := Vector3(0.35,0.107,0)
	var fin := Vector3(-0.15,0.107,0)
	for s in [-1,1]:
		m.face(nose,Vector3(0.16,0.107,0.15*s),Vector3(-0.045,0.107,0.13*s),fin,YELLOW,UP)
	m._triangle(fin,Vector3(-0.34,0.107,0.15),Vector3(-0.34,0.107,-0.15),YELLOW,UP)
	_stripe(m,0.21,0,0.065,0.065,0.113,TAR)


static func _street(m: Shapes, mask: int, express: bool, zebra: bool, crossing: bool) -> void:
	m.box(Vector3(0, 0.037, 0), Vector3(3.2, 0.108, 3.2), TAR.darkened(0.13) if express else TAR)
	var straight := mask == 5 or mask == 10
	var half := 1.44 if express else 1.16
	for j in 4:
		m.frame.basis = Basis(UP, PI * j * 0.5)
		if mask & (1 << j):
			for side in [-1, 1]:
				_stripe(m, side * (half - 0.068), 1.6 - (1.6 - half) * 0.5, 0.043, 1.6 - half, 0.098, LIGHT)
			if not zebra and not crossing:
				if express:
					for side in [-1, 1]:
						_stripe(m, side * 0.051, 0.80 if straight else 1.31, 0.041, 1.6 if straight else 0.58, 0.097, YELLOW)
						_stripe(m, side * 0.72, 0.93, 0.039, 0.57, 0.097, LIGHT)
				else:
					_stripe(m, 0, 0.86 if straight else 1.31, 0.065, 0.78 if straight else 0.42, 0.097, YELLOW)
			continue
		if crossing:
			continue
		var left := bool(mask & (1 << ((j + 3) % 4)))
		var right := bool(mask & (1 << ((j + 1) % 4)))
		var x0 := -1.6 if left else -half
		var x1 := 1.6 if right else half
		var x := (x0 + x1) * 0.5
		var z := (half + 1.6) * 0.5
		m.box(Vector3(x, 0.108, z), Vector3(x1-x0, 0.083, 1.6-half), EDGE)
		m.box(Vector3(x, 0.15, half + 0.035), Vector3(x1-x0, 0.04, 0.07), LIGHT)
		if not express:
			for k in 4:
				m.box(Vector3(lerpf(x0,x1,(k+0.5)/4.0), 0.152, z+0.035),
					Vector3((x1-x0)/4.0-0.017, 0.036, 1.53-half), CONCRETE)
		if not right:
			m.box(Vector3(z, 0.111, z), Vector3(1.6-half, 0.118, 1.6-half), CONCRETE)
		_stripe(m, x, half - 0.068, x1-x0, 0.045, 0.097, LIGHT)
	m.frame = Transform3D.IDENTITY
	if zebra:
		if mask == 10:
			m.frame.basis = Basis(UP, PI * 0.5)
		for j in 8:
			_stripe(m, (j - 3.5) * 0.262, 0, 0.153, 0.82, 0.099, LIGHT)
		for side in [-1, 1]:
			_stripe(m, 0, side * 0.61, 2.10, 0.065, 0.099, LIGHT)
		m.frame = Transform3D.IDENTITY


static func _railway(m: Shapes, mask: int, crossing: bool) -> void:
	if not crossing:
		m.box(Vector3.ZERO, Vector3(3.2, 0.054, 3.2), Color("84797c"))
	for j in 4:
		if not mask & (1 << j):
			continue
		m.frame.basis = Basis(UP, j * PI * 0.5)
		if mask & (1 << ((j + 2) % 4)):
			if j > 1:
				continue
			if not crossing:
				for k in 7:
					m.box(Vector3(0, 0.04, 0.451*(k-3)), Vector3(2.42, 0.049, 0.16), TIMBER)
			for side in [-1, 1]:
				var x: float = side * 0.874
				if crossing:
					_stripe(m, x, 0, 0.22, 3.2, 0.1, TIMBER)
				m.box(Vector3(x, 0.083, 0), Vector3(0.104, 0.052 + j*0.002, 3.2), STEEL)
	# Стыкуем кривые двух радиусов общей дугой в 90 градусов.
	for j in 4:
		if mask == 15 or not (mask & (1 << j) and mask & (1 << ((j + 1) % 4))):
			continue
		m.frame.basis = Basis(UP, j * PI * 0.5)
		var center := Vector3(1.6, 0.084 + j * 0.002, 1.6)
		for k in 7:
			var rot := Basis(UP, -PI * (k + 0.5) / 14.0)
			if k % 2 == 0 and not crossing:
				m.box(center - rot.x * 1.6 - UP * 0.045, Vector3(2.34, 0.05, 0.15), TIMBER, rot)
			for r in [0.726, 2.474]:
				m.box(center - rot.x * r, Vector3(0.104, 0.052, r * 0.224 + 0.012), STEEL, rot)
	m.frame = Transform3D.IDENTITY


static func _bridge(m: Shapes, mask: int) -> void:
	m.box(Vector3(0, -0.085, 0), Vector3(3.2, 0.20, 3.2), Color("956a54"))
	for j in 4:
		m.frame.basis = Basis(UP, j * PI * 0.5)
		m.box(Vector3(1.20, -0.58, 1.20), Vector3(0.26, 1.06, 0.26), TIMBER)
		if mask & (1 << j):
			continue
		for k in 4:
			m.box(Vector3((k - 1.5) * 0.80, 0.25, 1.537), Vector3(0.11, 0.65, 0.11), BLUE)
		m.box(Vector3(0, 0.549, 1.537), Vector3(3.2, 0.095, 0.107), RED)
		m.box(Vector3(0, 0.315, 1.537), Vector3(3.2, 0.055, 0.066), LIGHT)
	m.frame = Transform3D.IDENTITY


func tile(world, i: int) -> Shapes:
	var kind: String = world.objs[i].t
	var road := links(world, i, false)
	if kind in ["path", "blvd", "flamingotile"]:
		var xy := Vector2i(i % world.W, i / world.W)
		if kind == "flamingotile":
			road = 0
		for j in 4:
			var v: Vector2i = xy + DIRECTIONS[j]
			var other = world.obj_at(v.x, v.y)
			if other != null and other.t in ["path", "blvd", "flamingotile", "pawtile"] and (kind != "flamingotile" or other.t == kind):
				road |= 1 << j
	var rail := links(world, i, true) if kind in ["rail", "crossing"] else 0
	var turn: int = world.objs[i].get("turn", 0)
	var zebra: bool = world.crosswalks.has(i)
	var bridge: bool = world.terrain[i] == 1
	var variant: int = (i * 13 + i/world.W * 3) % 4 if kind == "path" else 0
	var key := [kind, road, rail, zebra, bridge, variant, turn]
	if not templates.has(key):
		var m := Shapes.new()
		draw(m, kind, road, rail, zebra, bridge, variant, turn)
		templates[key] = m
	return templates[key]


## Наклоняем плоский модуль по тем же двум треугольникам, что и рельеф.
## Если полоса пересекает диагональ, разрезаем её, иначе она нырнёт под асфальт.
static func slope(p: Vector3, heights: Vector4) -> Vector3:
	var x := p.x / 3.2 + 0.5
	var z := p.z / 3.2 + 0.5
	p.y += sample(x, z, heights)
	return p


static func sample(x: float, z: float, heights: Vector4) -> float:
	return heights.x + minf(x,z) * (heights.z-heights.x) + maxf(x-z,0.0) * (heights.y-heights.x) + maxf(z-x,0.0) * (heights.w-heights.x)


static func _cut(a: Vector3, b: Vector3) -> Vector3:
	var da := a.x - a.z
	var db := b.x - b.z
	return a.lerp(b, da / (da - db))


static func _bent(m: Shapes, a: Vector3, b: Vector3, c: Vector3, h: Vector4, tint: Color, n: Vector3) -> void:
	var ab := slope(_cut(a,b), h)
	var ac := slope(_cut(a,c), h)
	a = slope(a,h)
	b = slope(b,h)
	c = slope(c,h)
	m._triangle(a, ab, ac, tint, n)
	m.face(ab, b, c, ac, tint, n)


static func append(m: Shapes, part: Shapes, origin: Vector3, h: Vector4) -> void:
	if h.x == h.y and h.y == h.z and h.z == h.w:
		# В равнинных кварталах не пересчитываем нормали фасок и шпал.
		origin.y += h.x
		for p in part.vertices:
			m.vertices.append(p + origin)
		m.normals.append_array(part.normals)
		m.colors.append_array(part.colors)
		return
	m.frame.origin = origin
	for j in range(0, part.vertices.size(), 3):
		var a := part.vertices[j]
		var b := part.vertices[j+1]
		var c := part.vertices[j+2]
		var n := part.normals[j]
		var tint := part.colors[j]
		if (a.x > a.z) != (b.x > b.z) and (a.x > a.z) != (c.x > c.z):
			_bent(m, a,b,c,h,tint,n)
		elif (b.x > b.z) != (a.x > a.z) and (b.x > b.z) != (c.x > c.z):
			_bent(m, b,c,a,h,tint,n)
		elif (c.x > c.z) != (a.x > a.z) and (c.x > c.z) != (b.x > b.z):
			_bent(m, c,a,b,h,tint,n)
		else:
			m._triangle(slope(a,h), slope(b,h), slope(c,h), tint, n)
	m.frame = Transform3D.IDENTITY
