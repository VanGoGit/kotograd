extends Node3D
## Трёхмерная проекция KotoWorld. Индекс тайла и якорь здания совпадают
## с индексами симуляции, координаты симуляции измеряются в пикселях карты.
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
var walk := preload("res://scripts/harbor/walk_space.gd").new()
var library := Models.new()
var winter := preload("res://scripts/harbor/winter_decor.gd").new()
var water := ShaderMaterial.new()
var chunks := {}
var blocks := {}
var wheels := {}
var works := {}
var panes := {}
var _lit_count = null
var _evening := false
var version := -1
var previous := PackedInt64Array()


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
		Land.Coast.horizon(self, library.windows, library.paint)
	rebuild()


func height_at(wp: Vector2) -> float:
	if world == null:
		return Land.SEA
	return land.height_at(wp, world.objs)


func base_y(origin: int, size: int) -> float:
	return land.base_y(origin, size)


func model(kind: String, style: int) -> Node3D:
	var building := library.model(kind, style)
	if winter.enabled:
		winter.apply(building,kind,style)
	return building


func set_winter(on: bool) -> void:
	if winter.enabled == on:
		return
	winter.enabled = on
	for material in [land.lawn,land.paint,land.foliage,library.paint,library.square,library.palm]:
		material.set_shader_parameter("winter",on)
	# Смена сезона не перестраивает рельеф, проходы и строительные леса.
	for i in blocks:
		if works.has(i) or world.objs[i] == null:
			continue
		var o = world.objs[i]
		var node: Node3D = blocks[i].node
		if winter.apply(node.get_child(0),o.get("decor",o.t),o.get("decor_v",o.v)):
			blocks[i].box = node.transform * Models.extent(node)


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


## Локальные центры среза труб из districts.py. Берём преобразование самого
## здания, включая поворот участка и надстроенные этажи.
func chimney(i: int, second: bool) -> Vector3:
	if not blocks.has(i) or world.objs[i] == null:
		return Vector3.INF
	var top: Vector3
	match world.objs[i].t:
		"factory": top = Vector3(-1.384,6.338,-1.684)
		"clothing": top = Vector3(1.41,4.29,-1.42)
		"powerplant": top = Vector3(1.122 if second else -1.122,5.613,-.927)
		_: return Vector3.INF
	var block: Node3D = blocks[i].node
	return block.transform * (block.get_child(0).transform * top)


func bounds(i: int) -> AABB:
	if i < 0 or i >= W*H:
		return AABB()
	var o = world.objs[i]
	if o != null and blocks.has(o.i):
		return blocks[o.i].box
	var base := position_of(i)
	return AABB(base - Vector3(1.6, 0.055, 1.6), Vector3(3.2, 0.11, 3.2))


# Проверяем только квартал между котом и камерой. Узкие предметы вроде
# фонарей не двигают камеру, за ними виден силуэт кота.
func camera_reach(center: Vector3, dir: Vector3, distance: float) -> float:
	var eye := center+dir*distance
	var area := Rect2(Vector2(center.x,center.z),Vector2.ZERO).expand(Vector2(eye.x,eye.z)).grow(0.3)
	var low := Vector2i((area.position/Land.STEP).floor())
	var high := Vector2i((area.end/Land.STEP).floor())
	var reach := distance
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var o = world.obj_at(x,z)
			if o == null or not blocks.has(o.i) or world.walkable_idx(o.i) or o.t in Models.WILD:
				continue
			var box: AABB = blocks[o.i].box
			# Когда наблюдаем за жителем внутри дома, сам дом — цель обзора.
			if box.has_point(center):
				continue
			# На склоне луч может пройти под основанием дома.
			if center.y < box.position.y:
				box = box.expand(Vector3(box.position.x,center.y,box.position.z))
			var hit = box.grow(0.18).intersects_segment(center,eye)
			if hit != null:
				# Отпускаем камеру за край только когда она уже выше крыши.
				var above := smoothstep(0.2,2.4,eye.y-box.end.y)*smoothstep(7.5,12.0,distance)
				reach = minf(reach,lerpf(center.distance_to(hit),distance,above))
	return maxf(0.06,reach)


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
	walk.rebuild(self)
	version = world.objs_version
	_lighting()
	_windows(true)


func _remove(i: int) -> void:
	blocks[i].node.free()
	blocks.erase(i)
	works.erase(i)
	panes.erase(i)
	wheels.erase(i)


func _build(i: int, p: Vector3, yaw: float, pair: bool, stamp: int) -> void:
	var o = world.objs[i]
	var kind: String = o.get("decor", o.t)
	var style: int = o.get("decor_v",o.v)
	var building := library.model(kind,style) if o.build > 0 else model(kind,style)
	if kind not in ["lantern", "urban_light"]:
		for part in building.get_children():
			if part is MeshInstance3D and part.material_override == library.windows:
				panes[i] = part
				part.material_override = library.light_off
	var node := Node3D.new()
	node.position = p
	node.add_child(building)
	building.rotation.y = yaw
	if world.patios.has(i):
		if kind == "bench":
			Models.Studio.place(building, "out_bookcase")
		elif kind == "domino":
			var direction: Vector2i = world.patios[i]
			Models.Studio.place(node, "out_deck").rotation.y = atan2(direction.x, direction.y)
	if o.lvl > 1:
		if kind not in ["airport", "garage", "parking", "helipad", "playground"]:
			building.scale.y = 1.0 + minf(2, o.lvl-1) * 0.125
		for j in range(1, o.lvl):
			var x: float = (1 if j == 1 else -1) * (o.w * 1.42 - 0.32)
			var box := Models.Studio.place(node, "out_herbs")
			box.rotation.y = yaw
			box.position = box.basis * Vector3(x, 0, o.w * 1.5)
	if pair:
		Models.Studio.place(node, "out_gallery")
	if kind == "pier_wheel":
		wheels[i] = building.get_node("Wheel")
	if o.build > 0:
		var h := Models.extent(building).size.y
		var scaffold := Models.Studio.place(node, "out_scaffold")
		scaffold.scale = Vector3(o.w, clampf(h, 1.92, 5.4) / 3.2, o.w)
		works[i] = {"building":building, "height":building.scale.y, "duration":maxf(o.build, D.def(o.t).get("build", 1.0))}
		_grow(i, o.build)
	add_child(node)
	blocks[i] = {"stamp":stamp, "node":node, "box":node.transform * Models.extent(node)}


func _grow(i: int, seconds: float) -> void:
	var work = works[i]
	work.building.scale.y = lerpf(0.075, work.height, 1.0 - seconds / work.duration)


func _windows(force := false) -> void:
	if world.light_darkness() <= 0.08:
		_lit_count = null
		return
	var hour: float = world.light_hour()
	var evening := hour >= 17.0 and hour < 23.5
	if not force and _evening == evening and _lit_count == world.inside_count:
		return
	_evening = evening
	_lit_count = world.inside_count.duplicate()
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
		if walk.flags != walk.flag_origin(world):
			walk.rebuild(self)
		_windows()
	for i in wheels:
		wheels[i].rotate_z(delta * 0.23)
	_lighting()


func _lighting() -> void:
	var dark: float = world.light_darkness()
	water.set_shader_parameter("dusk", dark / 0.42)
	# Стрелки на башне, как и часы в интерфейсе, показывают время города.
	library.lighting(dark, world.wind, world.hour())
	if winter.enabled:
		winter.lights.set_shader_parameter("night",dark / 0.42)
		winter.halos.set_shader_parameter("night",dark / 0.42)
