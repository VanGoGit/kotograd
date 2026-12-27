extends RefCounted
## Поиск путей: пешком по клеткам (AStarGrid2D) и на машине по дорогам,
## с объездом пробок; подъезды к зданиям.

const D = preload("res://scripts/defs.gd")
const W := D.W
const H := D.H
const HILL := D.HILL
const MOUNTAIN := D.MOUNTAIN
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var world: KotoWorld
var _walk := AStarGrid2D.new()
var _walk_version := -1
var _roads_version := -1
var _neighbors := {}
var _road_cost := PackedByteArray()
var _previous := PackedInt32Array()


func _init(w) -> void:
	world = w


# =====================================================================
#  Поиск путей
# =====================================================================

func _tile_cost(i: int) -> float:
	var o = world.objs[i]
	if o != null:
		if o.t in ["path", "blvd", "road", "flamingotile"]:
			return 1.0
		if o.t == "rail" or o.t == "crossing":
			return 30.0
		return 1.6
	match world.terrain[i]:
		MOUNTAIN:
			return 3.5
		HILL:
			return 2.4
	return 2.0


# Стоимость входа и препятствия одинаковы для всех жителей до перепланировки.
func _rebuild_walk() -> void:
	_walk.region = Rect2i(0, 0, W, H)
	_walk.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_walk.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_walk.update()
	for i in W * H:
		var tile := Vector2i(i % W, i / W)
		var passable := world.walkable_idx(i)
		_walk.set_point_solid(tile, not passable)
		if passable:
			_walk.set_point_weight_scale(tile, _tile_cost(i))
	_walk_version = world.objs_version


## Сравниваем входы по полной стоимости, а не только по длине пути.
## Как и раньше, начальная клетка не входит в результат.
func walk_path(sx: int, sy: int, goals: Dictionary):
	if goals.has(sy * W + sx):
		return []
	if goals.is_empty() or not world.in_map(sx, sy):
		return null
	if _walk_version != world.objs_version:
		_rebuild_walk()
	var start := Vector2i(sx, sy)
	# Под жителем могли только что застроить клетку. Как и прежде, с неё
	# можно уйти, но нельзя использовать её в маршрутах других жителей.
	var blocked := _walk.is_point_solid(start)
	if blocked:
		_walk.set_point_solid(start, false)
	var best := INF
	var route = null
	for i: int in goals:
		if i < 0 or i >= W * H:
			continue
		var end := Vector2i(i % W, i / W)
		# Минимальная цена шага равна единице.
		if absi(end.x - sx) + absi(end.y - sy) >= best:
			continue
		var path := _walk.get_id_path(start, end)
		if path.is_empty():
			continue
		path.pop_front()
		var cost := 0.0
		for tile in path:
			cost += _walk.get_point_weight_scale(tile)
		if cost < best:
			best = cost
			route = path
	if blocked:
		_walk.set_point_solid(start, true)
	return route


func goals_around(b: int) -> Dictionary:
	var g := {}
	for p in world.around(b):
		if world.foot_ok(p.y * W + p.x):
			g[p.y * W + p.x] = true
	if g.is_empty():
		for p in world.around(b):
			if world.walkable_idx(p.y * W + p.x):
				g[p.y * W + p.x] = true
	return g


## Постоянная часть цены въезда. Задержку из-за пробки прибавляем при поиске.
func _base_cost(n: int) -> int:
	var o = world.objs[n]
	var c := 2 if o.t == "highway" else (6 if o.t == "crossing" else 4)
	if world.junctions.has(n):
		c += 3
	return c


func _road_neighbors(u: int) -> Array:
	if _neighbors.has(u):
		return _neighbors[u]
	var out := []
	for dv: Vector2i in DIRS:
		var x := u % W + dv.x
		var y := u / W + dv.y
		if world.is_drivable(x, y):
			var n := y * W + x
			if _road_cost[n] == 0:
				_road_cost[n] = _base_cost(n)
			out.append(n)
	_neighbors[u] = out
	return out


## Путь по дорогам: самый быстрый с учётом магистралей, светофоров и пробок.
func road_route(starts: Array, goals: Dictionary, avoid: Dictionary = {}):
	if starts.is_empty() or goals.is_empty():
		return null
	if _roads_version != world.objs_version:
		_neighbors.clear()
		_road_cost.resize(W * H)
		_road_cost.fill(0)
		_previous.resize(W * H)
		_roads_version = world.objs_version
	_previous.fill(-2)
	var buckets: Array = [[]]
	for s0: int in starts:
		_previous[s0] = -1
		buckets[0].append(s0)
	var c := 0
	while c < buckets.size():
		if buckets[c] == null:
			c += 1
			continue
		for u: int in buckets[c]:
			if goals.has(u):
				var out := []
				var k := u
				while k != -1:
					out.append(Vector2i(k % W, k / W))
					k = _previous[k]
				out.reverse()
				return out
			for n: int in _road_neighbors(u):
				# Узлы извлекаем по возрастанию цены, а въезд в n с любой
				# стороны стоит одинаково. Первый найденный путь уже оптимален.
				if _previous[n] != -2 or avoid.has(n):
					continue
				_previous[n] = u
				var nd := c + _road_cost[n] + mini(3, world._cong.get(n, 0)) * 5
				if buckets.size() <= nd:
					buckets.resize(nd + 1)
				if buckets[nd] == null:
					buckets[nd] = []
				buckets[nd].append(n)
		c += 1
	return null


func roads_around(b: int) -> Array:
	var out := []
	for p in world.around(b):
		if world.is_road(p.x, p.y):
			out.append(p.y * W + p.x)
	return out


## Выезды от дома: дорога вплотную или через одну клетку «Дорожки» прямо перед ней.
## Каждый — [клетка дороги, клетка дорожки или -1, направление от дома к дороге].
func driveways(b: int) -> Array:
	var out := []
	var bx := b % W
	var by := b / W
	var w: int = world.objs[b].w if world.objs[b] != null else 1
	for p in world.around(b):
		var d := Vector2i(0, 1) if p.y >= by + w else (Vector2i(0, -1) if p.y < by else (Vector2i(-1, 0) if p.x < bx else Vector2i(1, 0)))
		if world.is_road(p.x, p.y):
			out.append([p.y * W + p.x, -1, d])
			continue
		var o = world.objs[p.y * W + p.x] if world.in_map(p.x, p.y) else null
		if o != null and o.t == "path" and world.is_road(p.x + d.x, p.y + d.y):
			out.append([(p.y + d.y) * W + p.x + d.x, p.y * W + p.x, d])
	return out


## Дороги, на которые машина выезжает прямо от дома (вплотную или через дорожку).
func home_roads(b: int) -> Array:
	var out := []
	for dw in driveways(b):
		if not out.has(dw[0]):
			out.append(dw[0])
	return out


## Дорога, до которой от здания можно дойти: вплотную, через дорожку или в паре шагов по траве.
func access_roads(b: int) -> Array:
	var near := home_roads(b)
	if not near.is_empty():
		return near
	var seen := {}
	var front: Array = []
	for p in world.around(b):
		var i: int = p.y * W + p.x
		if world.foot_ok(i):
			seen[i] = true
			front.append(i)
	var out: Array = []
	for depth in 3:
		var nxt: Array = []
		for i in front:
			for dv in DIRS:
				var nx: int = i % W + dv.x
				var ny: int = i / W + dv.y
				if not world.in_map(nx, ny):
					continue
				var n := ny * W + nx
				if seen.has(n):
					continue
				seen[n] = true
				if world.is_road(nx, ny):
					out.append(n)
				elif world.foot_ok(n):
					nxt.append(n)
		if not out.is_empty():
			return out
		front = nxt
	return out
