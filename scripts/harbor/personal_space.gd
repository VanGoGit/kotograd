extends RefCounted
## В городе физический шаг мэра и проекция прохожих разделены. Обход
## меняет только 3D-координаты, не путь котика на работу и не сохранение.
const Activity = preload("res://scripts/harbor/activity.gd")
const D = preload("res://scripts/defs.gd")
const GAP := 0.91 # чуть меньше расстояния между двумя местами на скамье
const HEIGHT := 1.28
const LOOKAHEAD := 1.08
var people
var g
var nearby: Array[Vector3] = []


func setup(population) -> void:
	people = population
	g = people.stage


func _add(p: Vector3, start: Vector3) -> void:
	if absf(p.y-start.y) < HEIGHT and p.distance_squared_to(start) < 12:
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


func slide(start: Vector3, target: Vector3, lookahead := LOOKAHEAD) -> Vector3:
	if start == target:
		return target
	_gather(start)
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
		if progress <= score or not g.walkable(end) or _blocker(start,end+heading*lookahead) != Vector3.INF:
			continue
		var side := axis.rotated(Vector3.UP,sign_side*PI/2)
		if not g.walkable(blocker+side*GAP):
			progress -= 0.5
		if progress > score:
			best = end
			score = progress
	return target if best == start and _blocker(start,target) == Vector3.INF else best


func reached(point: Vector3, target: Vector3) -> bool:
	if point == target:
		return true
	# В занятой клетке не требуем попасть в самый центр.
	if g.index(point) == g.index(target):
		for p in nearby:
			if p.distance_squared_to(target) < GAP*GAP:
				return true
	return false


func pass_mayor(model: Node3D, point: Vector3, motion: Vector2, delta: float) -> Vector3:
	# Прохожие уступают неподвижному мэру. Направление берём из текущего
	# участка их маршрута, чтобы сохранять сторону обхода до конца встречи.
	var mayor = g.mayor
	if not mayor or not mayor.visible or not g.terrain or g.rooms.active or g.mobility.mode != "":
		return point
	var center: Vector3 = mayor.position
	if absf(center.y-point.y) >= HEIGHT or center.distance_squared_to(point) > 9:
		return point
	center.y = point.y
	var offset := point-center
	if not motion.is_zero_approx():
		var forward := Vector3(motion.x,0,motion.y).normalized()
		var side := Vector3(forward.z,0,-forward.x)
		var across := offset.dot(side)
		var along := offset.dot(forward)
		var clearance := GAP*(1.0-along*along/2.25)
		if absf(across) < clearance:
			if across < 0:
				side = -side
			if not g.walkable(center+side*GAP):
				side = -side
			offset = forward*along+side*clearance
	var p := center+offset
	if model.visible and p.distance_squared_to(model.position) < 6.25:
		p = model.position.move_toward(p,delta*11)
		p.y = point.y
	if center.distance_squared_to(p) < GAP*GAP:
		var dir := center.direction_to(p)
		p = center+(Vector3.RIGHT if dir.is_zero_approx() else dir)*GAP
	if p == point:
		return point
	if not g.walkable(p):
		# У самой стены свободна только одна сторона.
		var side := p-center
		for angle in [PI/2,-PI/2,PI]:
			p = center+side.rotated(Vector3.UP,angle)
			if g.walkable(p):
				return g.at(g.pixel(p))
		return point
	return g.at(g.pixel(p))
