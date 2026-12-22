extends RefCounted
## Одна сетка высот для сцены, пешеходов, транспорта и указателя стройки.
## Разрез клетки идёт от северо-западного угла к юго-восточному.
const D = preload("res://scripts/defs.gd")
const Roads = preload("res://scripts/harbor/terrain_roads.gd")
const Models = preload("res://scripts/harbor/terrain_models.gd")
const Coast = preload("res://scripts/harbor/terrain_coast.gd")
const Shapes = Models.Shapes
const W := D.W
const H := D.H
const STEP := 3.2
const SEA := -0.44
const CHUNK := 12
const NX := ceili(float(W) / CHUNK)
const NY := ceili(float(H) / CHUNK)
const TINTS := [Color("76a76a"), Color("e6cc98"), Color("edc790"), Color("72a15e"),
	Color("bf936f"), Color("d1ac6d"), Color("65ac81")]
const PEACH := Color("ea7e5d")
const LEAF := Color("467852")
const PETALS := [Color("fff0ca"), Color("ffbc39"), Color("ff877f")]
const N := Vector3.UP
const EX := Vector3.RIGHT
const EZ := Vector3.BACK

var soil := PackedByteArray()
var corners := PackedFloat32Array()
var pigments := PackedColorArray()
var platforms := PackedFloat32Array()
var roads := Roads.new()
var walks := PackedByteArray()
var lawn := Models.Studio.painted(preload("res://scripts/harbor/lawn.gdshader"))
var paint := Models.Studio.painted(preload("res://scripts/harbor/terrain_street.gdshader"))
var foliage := ShaderMaterial.new()
var depth_map: ImageTexture


func _init() -> void:
	foliage.shader = preload("res://scripts/harbor/terrain_verge.gdshader")
	platforms.resize(W*H)
	walks.resize(W*H)
	corners.resize((W+1)*(H+1))
	pigments.resize((W+1)*(H+1))


static func chunk_index(x: int, y: int) -> int:
	return x / CHUNK + (y / CHUNK) * NX


static func _height(kind: int, detail: float) -> float:
	match kind:
		D.SAND: return 0.04
		D.HILL: return 1.60 + detail * 0.25
		D.MOUNTAIN: return 4.12 + detail * 0.81
		_: return 0.16


func update_soil(tiles: PackedByteArray) -> void:
	var old := soil
	soil = tiles.duplicate()
	if old.is_empty():
		for z in H + 1:
			for x in W + 1:
				_corner(x, z)
		_depth()
		return
	# A brush stroke usually touches only a few vertices. Keep the
	# shoreline texture until the player actually changes the coast.
	var coast_changed := false
	for i in W*H:
		if old[i] == soil[i]:
			continue
		coast_changed = coast_changed or old[i] == D.WATER or soil[i] == D.WATER
		var x := i % W
		var z := i / W
		_corner(x,z)
		_corner(x+1,z)
		_corner(x,z+1)
		_corner(x+1,z+1)
	if coast_changed:
		_depth()


func _corner(x: int, z: int) -> void:
	# Все клетки используют общие вершины. Горные хребты чуть выше
	# средней линии, а ровное поле остаётся плоским для строительства.
	var detail := sin(0.39*x + 0.65*z) * 0.69 + sin(1.67*x - 1.73*z) * 0.31
	var total := 0.0
	var highest := 0.0
	var tint := Color(0, 0, 0, 0)
	var count := 0
	for iz in range(maxi(z-1, 0), mini(H, z+1)):
		for ix in range(maxi(x-1, 0), mini(W, x+1)):
			var kind := soil[iz*W+ix]
			if kind == D.WATER:
				continue
			var h := _height(kind, detail)
			total += h
			highest = maxf(highest, h)
			tint += TINTS[kind]
			count += 1
	var index := x + z * (W+1)
	corners[index] = lerpf(total/count, highest, 0.23) if count else 0.16
	pigments[index] = (tint / count).lerp(Color("ccbf73"), 0.09 + 0.09*detail) if count else TINTS[D.SAND]


func _depth() -> void:
	# Two-pass 3/4 chamfer distance. Render the ocean with one lookup,
	# even on a map with new islands or many tiny lakes.
	var pixels := PackedByteArray()
	pixels.resize(W*H)
	for i in W*H:
		if soil[i] != D.WATER:
			continue
		var d := 255
		if i >= W:
			d = mini(d, pixels[i-W]+32)
			if i % W:
				d = mini(d, pixels[i-W-1]+45)
			if i % W != W-1:
				d = mini(d, pixels[i-W+1]+45)
		if i % W:
			d = mini(d, pixels[i-1]+32)
		pixels[i] = d
	for i in range(W*H-1, -1, -1):
		if not pixels[i]:
			continue
		var d := pixels[i]
		if i < W * (H-1):
			d = mini(d, pixels[i+W]+32)
			if i % W:
				d = mini(d, pixels[i+W-1]+45)
			if i % W != W-1:
				d = mini(d, pixels[i+W+1]+45)
		if i % W != W-1:
			d = mini(d, pixels[i+1]+32)
		pixels[i] = d
	var coastal := Image.create_from_data(W, H, false, Image.FORMAT_R8, pixels)
	if depth_map == null:
		depth_map = ImageTexture.create_from_image(coastal)
	else:
		depth_map.update(coastal)


func heights(i: int) -> Vector4:
	var k := i + i/W
	return Vector4(corners[k], corners[k+1], corners[k+W+2], corners[k+W+1])


func base_y(origin: int, size: int) -> float:
	if origin < 0 or origin >= W*H or soil.is_empty():
		return SEA
	if size == 1 and soil[origin] == D.WATER:
		return Roads.sample(0.5, 0.5, heights(origin))
	var result := SEA
	var x := origin % W
	var z := origin / W
	for iz in range(z, mini(z + size, H) + 1):
		for ix in range(x, mini(x + size, W) + 1):
			result = maxf(result, corners[iz*(W+1)+ix])
	return result


func height_at(wp: Vector2, objs: Array) -> float:
	var p := wp / D.T
	var x := floori(p.x)
	var z := floori(p.y)
	if x < 0 or z < 0 or x >= W or z >= H or soil.is_empty():
		return SEA
	var i := x + W*z
	var o = objs[i]
	if o == null and soil[i] == D.WATER:
		return SEA
	if platforms[i] > 0.0:
		return platforms[i]
	var paved: bool = o != null and o.t in Roads.PAVING
	if walks[i]:
		paved = Roads.on_walk(walks[i], (p.x-x-0.5)*STEP, (p.y-z-0.5)*STEP)
	return Roads.sample(p.x-x, p.y-z, heights(i)) + (Roads.RISE if paved else 0.0)


func refresh_foundation(i: int, o) -> void:
	platforms[i] = 0.0
	if o != null and not (o.t in Roads.PAVING or o.t in Models.WILD or o.t in D.STREET_DECOR):
		platforms[i] = base_y(o.i, o.w)


func chunk(world, index: int) -> Node3D:
	var root := Node3D.new()
	var ground := Shapes.new()
	var street := Shapes.new()
	var plants := Shapes.new()
	var left := (index % NX) * CHUNK
	var top := (index / NX) * CHUNK
	for z in range(top, mini(top + CHUNK, H)):
		for x in range(left, mini(left + CHUNK, W)):
			var i := z * W + x
			var o = world.objs[i]
			walks[i] = 0
			if soil[i] == D.WATER and o == null:
				continue
			var h := heights(i)
			var p := Vector3((x + 0.5) * STEP, 0, (z + 0.5) * STEP)
			if o != null and o.t in Roads.PAVING:
				Roads.append(street, roads.tile(world, i), p, h)
			if soil[i] == D.WATER:
				continue
			if Roads.walkable_verge(world, i):
				walks[i] = Roads.walk_mask(world, i)
				if walks[i]:
					Roads.append(street, roads.sidewalk(walks[i]), p, h)
			var a := Vector3(x * STEP, h.x, z * STEP)
			var b := Vector3((x+1) * STEP, h.y, z * STEP)
			var c := Vector3((x+1) * STEP, h.z, (z+1) * STEP)
			var d := Vector3(x * STEP, h.w, (z+1) * STEP)
			_surface(ground, i, a, b, c, d, o)
			if (z == 0 or soil[i-W] == D.WATER):
				_bank(ground, a, b, -EZ, i)
			if (x == W-1 or soil[i+1] == D.WATER):
				_bank(ground, b, c, EX, i)
			if (z == H-1 or soil[i+W] == D.WATER):
				_bank(ground, c, d, EZ, i)
			if (x == 0 or soil[i-1] == D.WATER):
				_bank(ground, d, a, -EX, i)
			if o == null:
				_plant(plants, i, p, h)
				if soil[i] == D.SAND:
					if z == H-1 or soil[i+W] == D.WATER:
						Coast.shore(plants, i, (c+d)*0.5, -EZ)
					elif x == W-1 or soil[i+1] == D.WATER:
						Coast.shore(plants, i, (b+c)*0.5, -EX)
					elif x == 0 or soil[i-1] == D.WATER:
						Coast.shore(plants, i, (a+d)*0.5, EX)
					elif z == 0 or soil[i-W] == D.WATER:
						Coast.shore(plants, i, (a+b)*0.5, EZ)
			elif platforms[i] > minf(minf(h.x,h.z), minf(h.y,h.w)) + 0.018:
				_plinth(ground, platforms[i], a, b, c, d)
	if not ground.vertices.is_empty():
		ground.instance(root, lawn).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not street.vertices.is_empty():
		street.instance(root, paint)
	if not plants.vertices.is_empty():
		var detail := plants.instance(root, foliage)
		detail.visibility_range_end = 48.0
		detail.visibility_range_end_margin = 3.0
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _surface(m: Shapes, i: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, o) -> void:
	var j := i + i/W
	var paint0: Color = TINTS[soil[i]]
	# Тёплые пятна сухой травы пересекают края клеток.
	var weight := 0.32 + 0.051 * sin(i * 5.103)
	var one := pigments[j].lerp(paint0, weight)
	var two := pigments[j+1].lerp(paint0, weight)
	var three := pigments[j+W+2].lerp(paint0, weight)
	var four := pigments[j+W+1].lerp(paint0, weight)
	# Старшие 3 бита задают тип земли, младшие 5 хранят радиус контактной тени.
	var radius := 0.0
	if o != null and o.w == 1 and o.t not in Roads.PAVING:
		match o.t:
			"palm", "wildpalm", "jacaranda", "lantern": radius = 0.53
			"rock", "bench", "agave", "flowers": radius = 0.93
			_: radius = 1.53
	one.a = (soil[i] * 32 + roundi(radius * 16.0)) / 255.0
	two.a = one.a
	three.a = one.a
	four.a = one.a
	var first := m.colors.size()
	m._triangle(a, b, c, one, N)
	m._triangle(a, c, d, one, N)
	m.colors[first+1] = two
	m.colors[first+2] = three
	m.colors[first+4] = three
	m.colors[first+5] = four


func _bank(m: Shapes, a: Vector3, b: Vector3, outward: Vector3, i: int) -> void:
	var beach := soil[i] == D.SAND
	var middle := (a + b) * 0.5
	var nose := middle + outward * (0.32 + 0.18 * cos(2.701*i))
	nose.y = SEA + 0.083
	var left := a
	var right := b
	left.y = SEA - 0.26
	right.y = SEA - 0.26
	var toe := Vector3(nose.x, SEA-0.18, nose.z)
	var shade := Color("ebb877") if beach else Color("ad6751")
	m._triangle(a, b, nose, Color("f5ce86") if beach else Color("c9885d"), outward)
	m._triangle(a, left, nose, shade, outward)
	m._triangle(b, right, nose, shade.lightened(0.08), outward)
	m._triangle(left, toe, nose, shade.darkened(0.10), outward)
	m._triangle(right, toe, nose, shade, outward)


static func _plinth(m: Shapes, top: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var points := [a,b,c,d]
	var lip := []
	for p in points:
		lip.append(Vector3(p.x, top, p.z))
	m.face(lip[0],lip[1],lip[2],lip[3],Color("dbc298"), N)
	for j in 4:
		var k := (j + 1) % 4
		var outer := -EZ if j == 0 else EX if j == 1 else EZ if j == 2 else -EX
		m.face(points[j], points[k], lip[k], lip[j], Color("b37559"), outer)


func _plant(m: Shapes, i: int, center: Vector3, h: Vector4) -> void:
	var kind := soil[i]
	var flowers := kind == D.MEADOW
	if not flowers and i * 1721 % 257 > 198:
		return
	var random := Vector2(sin(i * 42.07), cos(i * 19.313))
	if walks[i] and Roads.on_walk(walks[i], random.x, random.y):
		return
	var root := Roads.slope(Vector3(random.x, 0.008, random.y), h) + center
	if kind in [D.DRY, D.GRASS, D.HILL] and i*53 % 37 < 9:
		Coast.wildflowers(m, root, i, kind)
		return
	if kind == D.SAND or kind == D.MOUNTAIN:
		var color := Color("fff1ba") if kind == D.SAND else PEACH
		m._triangle(root - EX*0.09, root + N*0.04, root + EZ*0.12, color, N)
		m._triangle(root + EZ*0.12, root + N*0.04, root + EX*0.09, color.darkened(0.12), N)
		return
	var tint := Color("d09d53") if kind == D.DRY else LEAF
	for j in range(5 if flowers else 3):
		var angle := random.x * 2.67 + j * 2.4
		var dir := Vector3(sin(angle), 0, cos(angle))
		var p := root + dir * 0.073
		var tip := p + N * (0.17 + random.y * 0.05) + dir*0.15
		var side := Vector3(dir.z, 0, -dir.x) * 0.069
		var color := tint.lightened(0.077*j)
		m._triangle(p+side, p-side, tip, color, N)
		m._triangle(p+side, p-side, tip, color, -N)
		if flowers and j < 3:
			var r := 0.086
			var paint0: Color = PETALS[(i+j/2)%3]
			m.face(tip-EX*r, tip+EZ*r, tip+EX*r, tip-EZ*r-N*0.03, paint0, N)
			m._triangle(tip-EX*0.045, tip+N*0.059, tip+EZ*0.045, Color("ffac2b"), N)
