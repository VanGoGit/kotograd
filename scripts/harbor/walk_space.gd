extends RefCounted
## Места для лап внутри проходимых клеток. Общая сетка KotoWorld остаётся
## прежней. Размеры оборудования в метрах соответствуют art/blender.
const D = preload("res://scripts/defs.gd")
const Signals = preload("res://scripts/harbor/mobility_signals.gd")
const TILE := D.T * 0.2
const RADIUS := 0.37
const STEP := 0.14
const DIVISIONS := 12
const UNIT := TILE/DIVISIONS
const W := D.W
var world
var flags := Vector2.INF
var _tiles := {}
var _floors := {}
var _blocked := {}


# Скруглённый прямоугольник в координатах модели. Для столба достаточно
# центра и радиуса. Учитываем и поворот мебели на углу тротуара.
class Obstacle:
	var owner: int
	var center: Vector2
	var axis: Vector2
	var half: Vector2
	var radius: float

	func offset(p: Vector2) -> Vector2:
		var d := p-center
		var local := Vector2(axis.dot(d),axis.cross(d))
		return local-local.clamp(-half,half)

	func push(p: Vector2) -> Vector2:
		var d := offset(p)
		if d.length_squared() >= radius*radius or d.is_zero_approx():
			return Vector2.ZERO
		d = d.normalized()*(radius+0.001)-d
		return axis*d.x+axis.orthogonal()*-d.y


func _add(i: int, center: Vector2, axis: Vector2, half: Vector2, radius: float) -> void:
	var shape := Obstacle.new()
	shape.owner = i
	shape.center = center
	shape.axis = axis
	shape.half = half
	shape.radius = radius
	var span := axis.abs()*half.x+axis.orthogonal().abs()*half.y+Vector2.ONE*radius
	var lo := Vector2i(((center-span)/TILE).floor())
	var hi := Vector2i(((center+span)/TILE).floor())
	for z in range(maxi(0,lo.y),mini(D.H,hi.y+1)):
		for x in range(maxi(0,lo.x),mini(W,hi.x+1)):
			var tile := z*W+x
			if not _tiles.has(tile):
				_tiles[tile] = []
			_tiles[tile].append(shape)


func _post(kind: String, i: int, yaw: float, offset: Vector3, _horizontal: bool) -> void:
	var p := Vector2(i%W+0.5,i/W+0.5)*TILE+Vector2(offset.x,offset.z).rotated(-yaw)
	var axis := Vector2.RIGHT.rotated(-yaw)
	match kind:
		"gate": _add(i,p,axis,Vector2(0.13,0.11),RADIUS+0.12)
		"ramp": _add(i,p,axis,Vector2(0.32,0),RADIUS+0.06)
		"traffic": _add(i,p,axis,Vector2.ZERO,RADIUS+0.15)


static func flag_origin(w) -> Vector2:
	var ev = w.events.active if w.events else null
	if ev == null or ev.kind not in ["beach","market","tourists"]:
		return Vector2.INF
	return ev.pos*D.T+Vector2(8,8)


func rebuild(terrain) -> void:
	world = terrain.world
	_tiles.clear()
	_floors.clear()
	_blocked.clear()
	Signals.each_post(world,_post)
	flags = flag_origin(world)
	if flags.is_finite():
		for side in [-1,1]:
			_add(-2,flags*0.2+Vector2(6.8*side,0),Vector2.RIGHT,Vector2.ZERO,RADIUS+0.077)
	for i in terrain.blocks:
		var o = world.objs[i]
		var at: Vector3 = terrain.blocks[i].node.position
		var p := Vector2(at.x,at.z)
		if not world.walkable_idx(i):
			# Не даём голове пересечь стену, даже если лапы ещё на тротуаре.
			_add(i,p,Vector2.RIGHT,Vector2.ONE*(o.w*TILE*0.5-0.18),RADIUS)
			continue
		var axis := Vector2.RIGHT.rotated(-terrain.rotation_at(i))
		var front := -axis.orthogonal()
		var kind: String = o.get("decor",o.t)
		match kind:
			"playground":
				# Башня с лестницей, спуск и качели. По центру остаётся проход.
				_add(i,p+axis*1.34-front*1.25,axis,Vector2(0.81,0.81),RADIUS)
				_add(i,p+axis*1.34+front*1.04,axis,Vector2(0.68,1.59),RADIUS)
				_add(i,p-axis*1.478-front*0.913,axis,Vector2(0.98,0.91),RADIUS+0.05)
				_add(i,p-axis*1.478+front*1.327,axis,Vector2(0.99,1.05),RADIUS+0.06)
				_floor(i,p,Vector2(2.925,2.89),0.165)
			"tennis","volleyball":
				var tennis := kind == "tennis"
				var size := 2.0 if tennis else 1.0
				_add(i,p,axis,Vector2(0,1.163*size),RADIUS+0.065)
				_floor(i,p,Vector2(1.47,1.405)*size,0.211 if tennis else 0.149)
			"skatepark":
				_add(i,p-front*1.044,axis,Vector2(2.76,1.73),RADIUS)
				_add(i,p+front*1.778,axis,Vector2(1.71,0.08),RADIUS)
				_floor(i,p,Vector2(2.93,2.89),0.188)
			"urban_light":
				for x in range(-2,3):
					for z in 4:
						_add(i,p+axis*x*1.12+front*(z-1.5)*1.178,axis,Vector2.ZERO,RADIUS+0.16)
				_floor(i,p,Vector2(2.865,2.81),0.147)
			"parking": _floor(i,p,Vector2.ONE*1.56,0.11)
			"boatdock":
				# Кнехты по краям настила, ящик с флажком и пришвартованный катер.
				for x in [-1.327,-0.237,1.302]:
					for z in [0.464,1.268]:
						_add(i,p+axis*x+front*z,axis,Vector2.ZERO,RADIUS+0.112)
				_add(i,p-axis*0.728-front*0.64,axis,Vector2(0.436,0.455),RADIUS)
				_add(i,p+axis*0.678-front*0.516,axis,Vector2(0.38,0.76),RADIUS+0.1)
				_floor(i,p,Vector2(1.473,1.43),0.3335)
			"bench": _add(i,p,axis,Vector2(0.69,0.26),RADIUS)
			"cushion": _add(i,p,axis,Vector2(0.3,0.12),RADIUS+0.63)
			"cattree": _add(i,p-front*0.14,axis,Vector2(0.45,0.4),RADIUS)
			"domino": _add(i,p,axis,Vector2(0.94,0.33),RADIUS+0.06)
			"umbrella": _add(i,p-front*0.208,axis,Vector2.ZERO,RADIUS+0.07)
			"palm","jacaranda": _add(i,p,axis,Vector2.ZERO,RADIUS+0.29)
			"lantern": _add(i,p,axis,Vector2.ZERO,RADIUS+0.18)
			"flowers": _add(i,p,axis,Vector2.ZERO,RADIUS+0.51)
			"statue": _add(i,p,axis,Vector2.ZERO,RADIUS+0.86)


func _floor(i: int, p: Vector2, half: Vector2, height: float) -> void:
	if world.objs[i].get("turn",0)%2:
		half = Vector2(half.y,half.x)
	_floors[i] = [Rect2(p-half,half*2),height]


func rise(wp: Vector2) -> float:
	var tile := Vector2i((wp/D.T).floor())
	if not world.in_map(tile.x,tile.y):
		return 0
	var o = world.objs[tile.y*W+tile.x]
	if o == null or not _floors.has(o.i):
		return 0
	var top: Array = _floors[o.i]
	return top[1] if top[0].has_point(wp*0.2) else 0.0


func _index(p: Vector2) -> int:
	var x := floori(p.x/TILE)
	var z := floori(p.y/TILE)
	return z*W+x if world.in_map(x,z) else -1


func clear(p: Vector2, ignore := -1) -> bool:
	var i := _index(p)
	if i < 0 or not world.walkable_idx(i):
		return false
	return not _tiles.has(i) or _clear_of_shapes(p,_tiles[i],ignore)


func _clear_of_shapes(p: Vector2, shapes: Array, ignore: int) -> bool:
	for shape: Obstacle in shapes:
		if shape.owner != ignore and shape.offset(p).length_squared() < shape.radius*shape.radius:
			return false
	return true


func _step(p: Vector2, step: Vector2, ignore: int) -> Vector2:
	var next := p+step
	var i := _index(next)
	if _tiles.has(i):
		for shape: Obstacle in _tiles[i]:
			if shape.owner != ignore:
				next += shape.push(next)
	if clear(next,ignore):
		return next
	# Вдоль берега или на стыке двух препятствий сохраняем свободную ось.
	for part in [Vector2(step.x,0),Vector2(0,step.y)]:
		if not part.is_zero_approx() and clear(p+part,ignore):
			return p+part
	return p


func slide(start: Vector3, target: Vector3, ignore := -1) -> Vector3:
	var d := Vector2(target.x-start.x,target.z-start.z)
	if d.is_zero_approx():
		return start
	var origin := Vector2(start.x,start.z)
	var p := origin
	var count := ceili(d.length()/STEP)
	for n in count:
		var next := _step(p,d/count,ignore)
		# В кадре видна хорда, а не все промежуточные точки дуги.
		# Не срезаем скругление угла на большой скорости.
		if n > 0 and not clear_line(origin,next,ignore):
			break
		p = next
	return Vector3(p.x,start.y,p.y)


func clear_line(a: Vector2, b: Vector2, ignore := -1) -> bool:
	var count := maxi(1,ceili(a.distance_to(b)/STEP))
	if count == 1:
		return clear(b,ignore)
	# На каждом отрезке часто десятки точек в одной клетке. Проходимость
	# клетки одинакова у всех, форму препятствий проверяем в каждой точке.
	var previous := -2
	var shapes = null
	for j in range(1,count+1):
		var point := a.lerp(b,float(j)/count)
		var i := _index(point)
		if previous != i:
			if i < 0 or not world.walkable_idx(i):
				return false
			previous = i
			shapes = _tiles.get(i)
		if shapes != null and not _clear_of_shapes(point,shapes,ignore):
			return false
	return true


# При загрузке, стройке под котом или щелчке по самой стойке подбираем
# ближайшую свободную точку. Для конечной цели остаёмся на нужной клетке.
func free_point(p: Vector2, tile := -1) -> Vector2:
	if clear(p):
		return p
	for k in range(1,13):
		for n in 16:
			var q := p+Vector2.DOWN.rotated(n*TAU/16)*k*0.2
			if (tile < 0 or _index(q) == tile) and clear(q):
				return q
	return Vector2.INF


func leg(start: Vector3, tile: Vector2i) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var a := Vector2(start.x,start.z)
	var b := free_point((Vector2(tile)+Vector2(0.5,0.5))*TILE,tile.y*W+tile.x)
	if not b.is_finite():
		return result
	if not clear_line(a,b):
		var points := detour(a,b)
		if points.is_empty():
			return result
		for p in points:
			result.append(Vector3(p.x,0,p.y))
	result.append(Vector3(b.x,0,b.y))
	return result


# Для локальных обходов запоминаем непроходимые отрезки внутри клетки.
# Следующему прохожему не придётся повторно проверять все 144 точки.
func _barriers(tile: Vector2i) -> Array[Rect2i]:
	if _blocked.has(tile):
		return _blocked[tile]
	var runs: Array[Rect2i] = []
	var start := tile*DIVISIONS
	var i := tile.y*W+tile.x
	if not world.in_map(tile.x,tile.y) or not world.walkable_idx(i):
		runs.append(Rect2i(start,Vector2i.ONE*DIVISIONS))
	elif _tiles.has(i):
		for z in range(start.y,start.y+DIVISIONS):
			var left := start.x
			for x in range(start.x,start.x+DIVISIONS+1):
				if x == start.x+DIVISIONS or clear(Vector2(x,z)*UNIT):
					if x > left:
						runs.append(Rect2i(left,z,x-left,1))
					left = x+1
	_blocked[tile] = runs
	return runs


# В тесном проходе центр ближайшего узла может оказаться внутри стойки.
func _entrance(grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var center := Vector2i((p/UNIT).round())
	if not grid.is_point_solid(center):
		return center
	var best := center
	var distance := INF
	for z in range(center.y-1,center.y+2):
		for x in range(center.x-1,center.x+2):
			var id := Vector2i(x,z)
			var q := Vector2(id)*UNIT
			if not grid.is_point_solid(id) and p.distance_squared_to(q) < distance and clear_line(p,q):
				distance = p.distance_squared_to(q)
				best = id
	return best


func passage(a: Vector2, b: Vector2, others: Array[Vector2], gap: float) -> bool:
	for p in others:
		if (p-a).dot(b-a) > 0 and p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b)) < gap*gap:
			return false
	return clear_line(a,b)


# Обходим сетку корта или горку по мелкой сетке лишь там, где прямая
# перекрыта. Оставляем повороты, чтобы кот не шёл короткой лесенкой.
func detour(a: Vector2, b: Vector2, others: Array[Vector2] = [], gap := 0.0) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	var first := Vector2i((a/UNIT).round())
	var last := Vector2i((b/UNIT).round())
	var region := Rect2i(first,Vector2i.ONE).expand(last).grow(13)
	grid.region = region
	grid.cell_size = Vector2.ONE*UNIT
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var lo := Vector2i((Vector2(region.position)/DIVISIONS).floor())
	var hi := Vector2i((Vector2(region.end)/DIVISIONS).ceil())
	for z in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			for strip in _barriers(Vector2i(x,z)):
				if region.intersects(strip):
					grid.fill_solid_region(region.intersection(strip))
	# Обход может вести вдоль занятой стойки. Временно исключаем места
	# соседей на этом шаге, не занося их в постоянную карту препятствий.
	for p in others:
		var left := Vector2i(((p-Vector2.ONE*gap)/UNIT).ceil()).max(region.position)
		var right := Vector2i(((p+Vector2.ONE*gap)/UNIT).ceil()).min(region.end)
		for z in range(left.y,right.y):
			for x in range(left.x,right.x):
				if p.distance_squared_to(Vector2(x,z)*UNIT) < gap*gap:
					grid.set_point_solid(Vector2i(x,z))
	first = _entrance(grid,a)
	last = _entrance(grid,b)
	var path := grid.get_point_path(first,last)
	if path.is_empty() and not others.is_empty():
		# Между плечом мэра и стойкой переезда проход бывает уже шага
		# сетки. Проверка каждого отрезка ниже отсечёт срезанные углы.
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
		path = grid.get_point_path(first,last)
	var turns := PackedVector2Array()
	if path.is_empty():
		return turns
	path.append(b)
	var j := 0
	while j < path.size():
		var k := path.size()-1
		while k >= j and not passage(a,path[k],others,gap):
			k -= 1
		if k < j:
			return PackedVector2Array()
		if k < path.size()-1 and not a.is_equal_approx(path[k]):
			turns.append(path[k])
		a = path[k]
		j = k+1
	return turns
