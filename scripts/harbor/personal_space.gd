extends RefCounted
## В городе физический шаг мэра и проекция прохожих разделены. Обход
## меняет только 3D-координаты, не путь котика на работу и не сохранение.
const Activity = preload("res://scripts/harbor/activity.gd")
const D = preload("res://scripts/defs.gd")
const TILE := preload("res://scripts/harbor/walk_space.gd").TILE
const GAP := 0.91 # чуть меньше расстояния между двумя местами на скамье
const HEIGHT := 1.28
const LOOKAHEAD := 1.08
var people
var g
var nearby: Array[Vector3] = []
var _occupied := {}
var _held := {}
var _neighbors: Array[Vector2] = []


func setup(population) -> void:
	people = population
	g = people.stage


func _add(p: Vector3, start: Vector3) -> void:
	# На спуске высота прыжка складывается с уклоном. Сравниваем уровни
	# земли под ногами, чтобы мэр не проходил сквозь котика в прыжке.
	var ground := Vector3(start.x,start.y-g.jump,start.z)
	if absf(p.y-ground.y) < HEIGHT and p.distance_squared_to(ground) < 12:
		nearby.append(Vector3(p.x,start.y,p.z))


func _gather(start: Vector3) -> void:
	nearby.clear()
	var w = people.world
	var tile: Vector2 = g.pixel(start)/D.T - Vector2(0.5,0.5)
	for c in w.cats:
		if c.state in people.INTERIOR or absf(c.x-tile.x) > 2 or absf(c.y-tile.y) > 2:
			continue
		# Учитываем и тех, кто позади камеры. Пока модель видна, используем
		# точную позицию после шага в сторону или прыжка на сиденье.
		var model = people.actor(c)
		if model != null:
			_add(model.position,start)
			continue
		var i: int = w.cats_ai.spot(c)
		if i >= 0:
			var kind: String = w.cats_ai.spot_kind(i)
			var side: int = w.cats_ai.seat_side(c) if kind == "bench" else 0
			_add(Activity.anchor(g.terrain,i,kind,side),start)
		else:
			_add(g.at(w.cats_ai.cat_pos(c)),start)
	for id in w.events.visitors.size():
		var v: Dictionary = w.events.visitors[id]
		if v.fade > 0.35 and absf(v.x-tile.x) < 2 and absf(v.y-tile.y) < 2:
			var guest = people.guest_models.get(id)
			_add(guest.position if guest else g.at(Vector2(v.x*D.T+8,v.y*D.T+14)),start)
	for scene in people.scenes.nearby.values():
		for actor in scene.cast:
			if actor.is_visible_in_tree():
				_add(actor.global_position,start)


func _blocker(start: Vector3, end: Vector3) -> Vector3:
	# Проверяем весь отрезок, включая бег при невысоком FPS. Если при
	# загрузке оказались вплотную, всегда разрешаем выйти наружу.
	var blocker := Vector3.INF
	var nearest := INF
	for p in nearby:
		var d := p-start
		if d.dot(end-start) <= 0 or d.length_squared() >= nearest:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(p,start,end)
		if closest.distance_squared_to(p) < GAP*GAP:
			nearest = d.length_squared()
			blocker = p
	return blocker


func slide(start: Vector3, target: Vector3, lookahead := LOOKAHEAD, ignore := -1) -> Vector3:
	if start == target:
		return target
	_gather(start)
	var aim := _steer(start,target,lookahead,ignore)
	var end: Vector3 = g.terrain.walk.slide(start,aim,ignore)
	# Стена могла изменить направление шага в сторону сидящего рядом кота.
	if end != aim and _blocker(start,end) != Vector3.INF:
		return start
	return end


func _steer(start: Vector3, target: Vector3, lookahead: float, ignore: int) -> Vector3:
	var step := target-start
	var forward := step.normalized()
	# Заглядываем на шаг вперёд, чтобы не попасть в узкий зазор между
	# двумя сидящими рядом котиками. При посадке нужен точный последний шаг.
	var blocker := _blocker(start,target+forward*lookahead)
	if blocker == Vector3.INF:
		return target
	var best := start
	var score := -0.32
	# Выбираем касательную с наименьшим отклонением от заданного курса.
	# При встрече лоб в лоб поворачиваем в свободную сторону.
	var axis := start.direction_to(blocker)
	var angle := asin(minf(1.0,(GAP+0.006)/start.distance_to(blocker)))
	for sign_side in [1,-1]:
		var heading := axis.rotated(Vector3.UP,sign_side*angle)
		var end := start+heading*step.length()
		var progress := heading.dot(forward)
		if progress <= score or not g.terrain.walk.clear(Vector2(end.x,end.z),ignore) or _blocker(start,end+heading*lookahead) != Vector3.INF:
			continue
		var side := axis.rotated(Vector3.UP,sign_side*PI/2)
		if not g.walkable(blocker+side*GAP):
			progress -= 0.5
		if progress > score:
			best = end
			score = progress
	return target if best == start and _blocker(start,target) == Vector3.INF else best


func reached(point: Vector3, target: Vector3) -> bool:
	if point.distance_squared_to(target) < 0.00001:
		return true
	# В занятой клетке не требуем попасть в самый центр.
	if g.index(point) == g.index(target):
		for p in nearby:
			if p.distance_squared_to(target) < GAP*GAP:
				return true
	return false


func begin() -> void:
	_occupied.clear()
	_held.clear()
	if not g.terrain:
		return
	if g.mayor.visible and not g.rooms.active and g.mobility.mode == "":
		reserve(g.mayor.position)
	for scene in people.scenes.nearby.values():
		for actor in scene.cast:
			if actor.is_visible_in_tree():
				reserve(actor.global_position)
	# Видим и тех встречных, чей шаг в этом кадре ещё не рассчитан.
	# Так первый в очереди не вытесняет последнего из толпы рывком.
	for hit in people.visible_cats:
		if hit[1].state not in people.INTERIOR:
			_hold(hit[0])
	for guest in people.guest_models.values():
		_hold(guest)


func _hold(model: Node3D) -> void:
	if model.visible:
		_held[model] = model.position
		reserve(model.position)


func reserve(p: Vector3) -> void:
	var key := Vector2i((Vector2(p.x,p.z)/TILE).floor())
	if not _occupied.has(key):
		_occupied[key] = []
	_occupied[key].append(p)


func release(model: Node3D) -> void:
	if not _held.has(model):
		return
	var p: Vector3 = _held[model]
	var key := Vector2i((Vector2(p.x,p.z)/TILE).floor())
	_occupied[key].erase(p)
	_held.erase(model)


func _collect(p: Vector2) -> void:
	_neighbors.clear()
	var tile := Vector2i((p/TILE).floor())
	for z in range(tile.y-1,tile.y+2):
		for x in range(tile.x-1,tile.x+2):
			var key := Vector2i(x,z)
			if _occupied.has(key):
				for other: Vector3 in _occupied[key]:
					# На уклоне высота меняется после шага. Сначала
					# разнесём лапы, затем поставим их на поверхность.
					_neighbors.append(Vector2(other.x,other.z))


func _available(p: Vector2) -> bool:
	for other in _neighbors:
		if p.distance_squared_to(other) < GAP*GAP:
			return false
	return g.terrain.walk.clear(p)


func _separate(p: Vector2, previous: Vector2, id: int, limit: float) -> Vector2:
	if _available(p):
		return p
	# При совпадении координат выбираем постоянную сторону без случайных
	# чисел. У стены пробуем соседние места по обе стороны от этой точки.
	var axis := p.direction_to(previous)
	if axis.is_zero_approx():
		axis = Vector2.RIGHT.rotated(id*2.4)
	var q := p
	for other in _neighbors:
		if q.distance_squared_to(other) < GAP*GAP:
			var away := other.direction_to(q)
			q = other+(axis if away.is_zero_approx() else away)*(GAP+0.002)
	if previous.distance_squared_to(q) <= limit*limit and _available(q) and g.terrain.walk.clear_line(previous,q):
		return q
	if _available(previous):
		return previous
	for ring in range(1,13):
		for n in 16:
			var angle := (n+1)/2 * (1 if n%2 else -1) * TAU/16
			q = previous+axis.rotated(angle)*(GAP+0.01)*ring*0.25
			if _available(q) and (limit == INF or g.terrain.walk.clear_line(previous,q)):
				return q
	return previous


func _advance(model: Node3D, old: Vector2, p: Vector2, limit: float) -> Vector2:
	var walk = g.terrain.walk
	# Дойдём до поворота, даже если на следующем кадре лапа уже не
	# упирается в стенку. Иначе на длинной горке кот топчется на месте.
	var corner: Vector2 = model.corner
	if corner.is_finite():
		if not old.is_equal_approx(corner) and walk.passage(old,corner,_neighbors,GAP) and not walk.passage(old,p,_neighbors,GAP):
			return old.move_toward(corner,limit)
		model.corner = Vector2.INF
	var step := old.move_toward(p,limit)
	if walk.clear_line(old,step) and (old.distance_squared_to(p) < 1.0 or _available(step)):
		return step
	var turns: PackedVector2Array = walk.detour(old,p,_neighbors,GAP)
	if turns.is_empty():
		return step if walk.clear_line(old,step) else old
	model.corner = turns[0]
	return old.move_toward(turns[0],limit)


func place(model: Node3D, point: Vector3, motion: Vector2, delta: float, id: int) -> Vector3:
	if not g.terrain:
		return point
	var walk = g.terrain.walk
	var p := Vector2(point.x,point.z)
	var old := Vector2(model.position.x,model.position.z)
	var moving := not motion.is_zero_approx()
	var continuous: bool = model.visible and p.distance_squared_to(old) < 144 and walk.clear(old)
	if not continuous:
		model.corner = Vector2.INF
		old = p
	_collect(old)
	var limit: float = delta*maxf(11.0,7.0*people.world.speed) if continuous else INF
	# В пределах одного шага без соседей хватит одной проверки всего
	# отрезка. Точка назначения входит в clear_line.
	if continuous and _neighbors.is_empty() and not model.corner.is_finite() \
			and old.distance_squared_to(p) <= limit*limit and walk.clear_line(old,p):
		var direct: Vector3 = g.at(p*5.0)
		reserve(direct)
		return direct
	if continuous and not moving and not _available(p) and _available(old):
		p = old
	# Заранее отходим вбок при встрече. Держим выбранную сторону до
	# конца манёвра, даже если другой котик тоже идёт нам навстречу.
	if moving:
		var forward := motion.normalized()
		var side := forward.orthogonal()
		for other in _neighbors:
			var along := (p-other).dot(forward)
			var across := (p-other).dot(side)
			var clearance := GAP*(1.0-along*along/2.56)
			if absf(across) >= clearance:
				continue
			var offset := side*clearance
			if (old-other).dot(side) < -0.01:
				offset = -offset
			var center := other+forward*along
			if not walk.clear(center+offset):
				offset = -offset
			p = center+offset
	if not walk.clear(p):
		var free: Vector2 = walk.free_point(p)
		p = free if free.is_finite() else old
	if continuous:
		p = _advance(model,old,p,limit)
	else:
		old = p
		_collect(p)
	p = _separate(p,old,id,limit)
	var result: Vector3 = g.at(p*5.0)
	reserve(result)
	return result
