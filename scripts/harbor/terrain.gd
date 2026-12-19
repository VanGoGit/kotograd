extends Node3D
## Трёхмерная проекция KotoWorld. Индекс тайла и якорь здания совпадают
## с индексами симуляции, все входные точки мира 2D измеряются в пикселях.
const D = preload("res://scripts/defs.gd")
const Land = preload("res://scripts/harbor/terrain_land.gd")
const Models = preload("res://scripts/harbor/terrain_models.gd")
const Roads = Land.Roads
const SEA_SHADER = preload("res://scripts/harbor/terrain_sea.gdshader")
const W := D.W
const H := D.H

var world
var stage
var land := Land.new()
var library := Models.new()
var water := ShaderMaterial.new()
var chunks := {}
var blocks := {}
var wheels := {}
var works := {}
var panes := {}
var version := -1
var previous := PackedInt64Array()
var hidden := {}


func setup(simulation, game) -> void:
	world = simulation
	stage = game
	if water.shader == null:
		var coast := Vector2(W, H) * Land.STEP
		var plane := PlaneMesh.new()
		plane.size = coast * 6.0
		water.shader = SEA_SHADER
		water.set_shader_parameter("coast_size", coast)
		var surface := MeshInstance3D.new()
		surface.mesh = plane
		surface.material_override = water
		surface.position = Vector3(coast.x * 0.5, Land.SEA, coast.y * 0.5)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(surface)
		Land.Coast.horizon(self, library.windows)
	rebuild()


func height_at(wp: Vector2) -> float:
	if world == null:
		return Land.SEA
	return land.height_at(wp, world.objs)


func base_y(origin: int, size: int) -> float:
	return land.base_y(origin, size)


func model(kind: String, style: int) -> Node3D:
	return library.model(kind, style)


func _road_offset(i: int) -> Vector2:
	# Фонарям и скамейкам на дороге оставляем тротуар, чтобы машины
	# проезжали мимо. На перекрёстках выбираем угол.
	var connections := Roads.links(world, i, false)
	if connections == 0 and world.objs[i].get("turn", 0) % 2:
		connections = 10
	var links := Roads.axis(connections)
	if links == 5:
		return Vector2(1.38, 0)
	if links == 10:
		return Vector2(0, -1.38)
	return Vector2(1.36, -1.36)


func rotation_at(i: int) -> float:
	var o = world.objs[i]
	if o == null:
		return 0.0
	if o.has("decor"):
		return decor_pose(i, o.get("decor_turn", 0)).basis.get_euler().y
	var yaw := float(o.get("turn", 0)) * PI * 0.5
	if o.t in Models.WILD:
		yaw += float(o.v) * 2.4
	return yaw


func decor_pose(i: int, turn: int) -> Transform3D:
	var o = world.objs[i]
	var cell := Vector2(i % W + 0.5, i / W + 0.5)
	var p := cell * Land.STEP
	var angle := turn * PI * 0.5
	var lift := 0.0
	if o != null and o.t == "road":
		var offset := _road_offset(i)
		p += offset
		angle += atan2(-offset.x, -offset.y)
		lift = 0.075
	var at := Vector3(p.x, height_at(p * 5.0) + lift, p.y)
	return Transform3D(Basis(Vector3.UP, angle), at)


func position_of(i: int) -> Vector3:
	var o = world.objs[i]
	var p := Vector2(i % W + 0.5, i / W + 0.5)
	if o != null:
		i = o.i
		p = world.center_of(i) + Vector2(0.5, 0.5)
		if o.has("decor"):
			return decor_pose(i, o.get("decor_turn", 0)).origin
	return Vector3(p.x * Land.STEP, height_at(p * D.T), p.y * Land.STEP)


func project(screen: Vector2) -> int:
	# Обходим только клетки, которые пересекает луч. В каждой клетке
	# достаточно проверить края и диагональ двух треугольников рельефа.
	var camera: Camera3D = stage.camera
	var dir := camera.project_ray_normal(screen)
	var start := camera.project_ray_origin(screen)
	var slab := AABB(Vector3(0, Land.SEA - 0.01, 0), Vector3(W * Land.STEP, 6, H * Land.STEP))
	if not slab.has_point(start):
		var entry = slab.intersects_segment(start, start + dir * camera.far)
		if entry == null:
			return -1
		start = entry
	var point := Vector2(start.x, start.z) / Land.STEP
	var delta := Vector2(dir.x, dir.z) / Land.STEP
	var step := Vector2i(delta.sign())
	var grid := Vector2i((point + delta * 0.001).floor())
	var tx := (grid.x + maxi(step.x, 0) - point.x) / delta.x if step.x else INF
	var tz := (grid.y + maxi(step.y, 0) - point.y) / delta.y if step.y else INF
	var begin := 0.0
	while world.in_map(grid.x, grid.y):
		var stop := minf(camera.far, minf(tx, tz))
		var i := grid.x + grid.y * W
		var o = world.objs[i]
		if land.platforms[i] > 0.0 or (world.terrain[i] == D.WATER and o == null):
			var top := land.platforms[i] if o != null else Land.SEA
			if start.y + dir.y * (stop if dir.y < 0 else begin) <= top:
				return i
		else:
			var h := land.heights(i)
			var local := point - Vector2(grid)
			var base := start.y - (Roads.RISE if o != null and o.t in Roads.PAVING else 0.0)
			var diagonal := (local.y-local.x) / (delta.x-delta.y) if delta.x != delta.y else begin
			for t in [begin, clampf(diagonal, begin, stop), stop]:
				var uv: Vector2 = local + delta * t
				if base + dir.y * t <= Roads.sample(uv.x, uv.y, h):
					return i
		if stop >= camera.far:
			break
		begin = stop
		if tx <= stop:
			grid.x += step.x
			tx += absf(1.0 / delta.x)
		if tz <= stop:
			grid.y += step.y
			tz += absf(1.0 / delta.y)
	return -1


func bounds(i: int) -> AABB:
	if i < 0 or i >= W*H:
		return AABB()
	var o = world.objs[i]
	if o != null and blocks.has(o.i):
		return blocks[o.i].box
	var base := position_of(i)
	return AABB(base - Vector3(1.6, 0.055, 1.6), Vector3(3.2, 0.11, 3.2))


func pick(screen: Vector2) -> int:
	var camera: Camera3D = stage.camera
	var start := camera.project_ray_origin(screen)
	var end := start + camera.project_ray_normal(screen) * camera.far
	var nearest := INF
	var hit := -1
	for i in blocks:
		var block = blocks[i]
		if not block.node.visible:
			continue
		var point = block.box.intersects_segment(start, end)
		if point == null:
			continue
		var distance := start.distance_squared_to(point)
		if distance < nearest:
			nearest = distance
			hit = i
	return hit


func rebuild() -> void:
	for i in chunks:
		chunks[i].free()
	chunks.clear()
	for i in blocks:
		blocks[i].node.free()
	blocks.clear()
	wheels.clear()
	works.clear()
	panes.clear()
	hidden.clear()
	previous.resize(W*H)
	previous.fill(0)
	_refresh(true)


func _refresh(full := false) -> void:
	var dirty := {}
	var changed: bool = full or land.soil != world.terrain
	var old := land.soil
	if changed:
		land.update_soil(world.terrain)
		water.set_shader_parameter("depth_map", land.depth_map)
	if full:
		for j in Land.NX * Land.NY:
			dirty[j] = true
	# First level all foundations. Changes to a single road can move the
	# crosswalk at the next intersection, including across chunk borders.
	var anchors := []
	var keep := {}
	for i in W*H:
		var o = world.objs[i]
		var key := 0
		if o != null:
			key = hash([o.t, o.i, o.get("turn",0), o.get("decor", ""), world.crosswalks.has(i)])
			if o.i == i and (not o.t in Roads.PAVING or o.has("decor")):
				anchors.append(i)
				keep[i] = true
		if not full and (previous[i] != key or (changed and old[i] != land.soil[i])):
			var x := i % W
			var z := i / W
			for iz in range(maxi(0, z-1), mini(H, z+2)):
				for ix in range(maxi(0, x-1), mini(W, x+2)):
					dirty[Land.chunk_index(ix, iz)] = true
			# Retaining walls on a 3x3 construction site reach beyond
			# the four cells touching each changed elevation.
			if changed:
				for dz in [-3, 3]:
					for dx in [-3, 3]:
						dirty[Land.chunk_index(clampi(x+dx,0,W-1),clampi(z+dz,0,H-1))] = true
		if changed or previous[i] != key:
			land.refresh_foundation(i, o)
		previous[i] = key
	for j in dirty:
		if chunks.has(j):
			chunks[j].free()
		chunks[j] = land.chunk(world, j)
		add_child(chunks[j])
	for i in blocks.keys():
		if not keep.has(i):
			_remove(i)
	for i in anchors:
		var o = world.objs[i]
		var p := position_of(i)
		var rotation_y := rotation_at(i)
		var pair: bool = world.pairs.get(i) == "L"
		var stamp := hash([o.t, o.v, o.get("decor", ""), o.get("decor_v",0), p, rotation_y, pair, world.patios.get(i), o.lvl, o.build > 0.0])
		if blocks.has(i):
			if blocks[i].stamp == stamp:
				continue
			_remove(i)
		_build(i, p, rotation_y, pair, stamp)
	version = world.objs_version
	library.lighting(world.dark, world.wind, world.hour())
	_windows()
	water.set_shader_parameter("dusk", world.dark / 0.42)


func _remove(i: int) -> void:
	blocks[i].node.free()
	blocks.erase(i)
	hidden.erase(i)
	works.erase(i)
	panes.erase(i)
	wheels.erase(i)


func _build(i: int, p: Vector3, yaw: float, pair: bool, stamp: int) -> void:
	var o = world.objs[i]
	var kind: String = o.get("decor", o.t)
	var building := model(kind, o.get("decor_v", o.v) if o.has("decor") else o.v)
	if kind not in ["lantern", "urban_light"]:
		for part in building.get_children():
			if part is MeshInstance3D and part.material_override == library.windows:
				panes[i] = part
				part.material_override = library.light_off
	var node := Node3D.new()
	node.position = p
	node.add_child(building)
	building.rotation.y = yaw
	var extra := Models.Shapes.new()
	if world.patios.has(i):
		Models.patio(extra, kind, yaw, world.patios[i])
	if o.lvl > 1:
		if not kind in ["airport", "garage", "parking", "helipad", "playground"]:
			building.scale.y = 1.0 + minf(2, o.lvl-1) * 0.125
		extra.frame.basis = Basis(Vector3.UP, yaw)
		Models.flower_boxes(extra, o.w, o.lvl)
		extra.frame = Transform3D.IDENTITY
	if pair:
		# Общая галерея соединяет соседние дома. Входы и выбор каждого
		# из двух адресов по-прежнему независимы.
		extra.box(Vector3(1.6, 0.72, 0), Vector3(1.48, 1.44, 1.86), Color("f5cd91"))
		extra.box(Vector3(1.6, 1.48, 0), Vector3(1.6, 0.13, 2.09), Models.TURQUOISE)
		for side in [-1, 1]:
			extra.box(Vector3(1.6, 1.12, side * 0.945), Vector3(0.57, 0.48, 0.066), Models.INK)
	if not extra.vertices.is_empty():
		extra.instance(node, library.paint)
	if kind == "pier_wheel":
		wheels[i] = building.get_node("Wheel")
	if o.build > 0:
		var h := Models.extent(building).size.y
		node.add_child(Models.scaffold(o.w, h))
		works[i] = {"building":building, "height":building.scale.y, "duration":maxf(o.build, D.def(o.t).get("build", 1.0))}
		_grow(i, o.build)
	add_child(node)
	blocks[i] = {"stamp":stamp, "node":node, "box":node.transform * Models.extent(node)}


func _grow(i: int, seconds: float) -> void:
	var work = works[i]
	work.building.scale.y = lerpf(0.075, work.height, 1.0 - seconds / work.duration)


func _windows() -> void:
	if world.dark <= 0.08:
		return
	var hour: float = world.hour()
	var evening := hour >= 17.0 and hour < 23.5
	for i in panes:
		var o = world.objs[i]
		var d := D.def(o.t)
		var lit: bool = world.inside_count.get(i, 0) > 0
		if d.get("leisure", false) or d.get("wonder", false):
			lit = lit or evening
		elif world.pairs.has(i):
			var neighbor: int = i + (1 if world.pairs[i] == "L" else -1)
			lit = lit or world.inside_count.get(neighbor, 0) > 0
		var material := library.light_on if lit and o.build <= 0.0 else library.light_off
		if panes[i].material_override != material:
			panes[i].material_override = material


func sync(delta: float) -> void:
	var refresh: bool = world.objs_version != version
	for i in works:
		var o = world.objs[i]
		if o == null or o.build <= 0.0:
			refresh = true
		else:
			_grow(i, o.build)
			var node = blocks[i].node
			blocks[i].box = node.transform * Models.extent(node)
	if refresh:
		_refresh()
	else:
		_windows()
	for i in wheels:
		wheels[i].rotate_z(delta * 0.23)
	water.set_shader_parameter("dusk", world.dark / 0.42)
	library.lighting(world.dark, world.wind, world.hour())
	_occlusion()


func _occlusion() -> void:
	var next := {}
	if not stage.overview and stage.camera != null and stage.mayor != null:
		var eye: Vector3 = stage.camera.global_position
		var target: Vector3 = stage.focus + Vector3.UP * 0.57
		var activity = stage.get("activity")
		var active_spot: int = activity.camera_spot() if activity != null else -1
		for i in blocks:
			# Keep the prop under the seated or scratching cat, even if its
			# bounding box overlaps the last few centimetres of the ray.
			if i == active_spot:
				continue
			var box: AABB = blocks[i].box
			if box.size.y <= 0.55:
				continue
			# Разные границы для скрытия и возврата убирают мерцание,
			# когда камера идёт вдоль края крыши.
			var pad := 0.26 if hidden.has(i) else 0.085
			if box.grow(pad).intersects_segment(eye, target) != null:
				# При проходе мэра мимо отдыхающего жителя оставляем опору в кадре.
				if activity != null and world.cats_ai.spot_kind(i) != "" and world.cats.any(func(c): return world.cats_ai.spot(c) == i):
					continue
				next[i] = true
				blocks[i].node.visible = false
	for i in hidden:
		if not next.has(i):
			blocks[i].node.visible = true
	hidden = next
