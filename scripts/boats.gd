extends RefCounted
## Яхты и лодки: стоят у яхт-клубов и пристаней, а днём выходят покататься по заливу.

const D = preload("res://scripts/defs.gd")
const W := D.W
const H := D.H
const T := D.T
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const HULL_COLORS := ["e45b6b", "5b8de4", "ffd23f", "5fae73", "ff9f43", "9b7ad1"]

var world
var boats: Array = []
var _sync_t := 0.0


func _init(w) -> void:
	world = w


func _water(i: int) -> bool:
	if world.terrain[i] != world.WATER:
		return false
	var o = world.objs[i]
	# под мостами проплывают
	return o == null or o.t == "road" or o.t == "highway" or o.t == "rail"


## Причальные клетки здания: вода прямо рядом с ним.
func _docks(b: int) -> Array:
	var out: Array = []
	for p in world.around(b):
		var i: int = p.y * W + p.x
		if _water(i) and world.objs[i] == null:
			out.append(p)
	return out


## Лодки появляются у готовых пристаней и исчезают, если пристань снесли.
func rebuild() -> void:
	var want := {}
	for i in W * H:
		var o = world.objs[i]
		if o == null or o.i != i or o.build > 0.0:
			continue
		var n := int(D.def(o.t).get("boats", 0))
		if n > 0:
			want[i] = n
	var keep: Array = []
	var have := {}
	for bt in boats:
		if want.has(bt.home) and have.get(bt.home, 0) < want[bt.home]:
			keep.append(bt)
			have[bt.home] = have.get(bt.home, 0) + 1
	boats = keep
	for b in want:
		var docks := _docks(b)
		if docks.is_empty():
			continue
		while have.get(b, 0) < want[b]:
			var k: int = have.get(b, 0)
			var dock: Vector2i = docks[k % docks.size()]
			var kind: String = D.def(world.objs[b].t).get("boat", "yacht")
			boats.append({
				"home": b, "kind": kind, "dock": dock, "slot": k / docks.size(), "path": [], "k": 0, "prog": 0.0,
				"state": "dock", "timer": randf_range(2.0, 20.0), "dir": "r" if k % 2 == 0 else "l",
				"col": HULL_COLORS[(b + k * 3) % HULL_COLORS.size()], "cat": false,
			})
			have[b] = k + 1


func update(dt: float) -> void:
	_sync_t -= dt
	if _sync_t <= 0.0:
		_sync_t = 2.0
		rebuild()
	var h: float = world.hour()
	var day := h >= 7.5 and h < 19.5
	for bt in boats:
		match bt.state:
			"dock":
				bt.timer -= dt
				if bt.timer <= 0.0:
					bt.timer = randf_range(6.0, 14.0)
					if day:
						_set_sail(bt)
			"out", "back":
				var sp := 0.9 if bt.kind == "yacht" else 1.5
				bt.prog += sp * dt
				while bt.prog >= 1.0 and bt.k < bt.path.size() - 1:
					bt.prog -= 1.0
					bt.k += 1
				if bt.k >= bt.path.size() - 1:
					bt.k = bt.path.size() - 1
					bt.prog = 0.0
					if bt.state == "out":
						bt.state = "rest"
						bt.timer = randf_range(3.0, 8.0)
					else:
						bt.state = "dock"
						bt.timer = randf_range(15.0, 45.0)
						bt.cat = false
				else:
					_face(bt)
			"rest":
				bt.timer -= dt
				if bt.timer <= 0.0:
					var back: Array = bt.path.duplicate()
					back.reverse()
					bt.path = back
					bt.k = 0
					bt.prog = 0.0
					bt.state = "back"


## Выходим в залив: случайная точка на воде в нескольких клетках от пристани.
func _set_sail(bt: Dictionary) -> void:
	var start: int = bt.dock.y * W + bt.dock.x
	var prev := {start: -1}
	var dist := {start: 0}
	var q: Array = [start]
	var head := 0
	var far: Array = []
	var maxd := 14 if bt.kind == "yacht" else 10
	while head < q.size():
		var u: int = q[head]
		head += 1
		if dist[u] >= 6:
			far.append(u)
		if dist[u] >= maxd:
			continue
		for dv in DIRS:
			var nx: int = u % W + dv.x
			var ny: int = u / W + dv.y
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var n := ny * W + nx
			if prev.has(n) or not _water(n):
				continue
			prev[n] = u
			dist[n] = dist[u] + 1
			q.append(n)
	if far.is_empty():
		return
	var goal: int = far.pick_random()
	var path: Array = []
	var k := goal
	while k != -1:
		path.append(Vector2i(k % W, k / W))
		k = prev[k]
	path.reverse()
	bt.path = path
	bt.k = 0
	bt.prog = 0.0
	bt.state = "out"
	bt.cat = world.inside_count.get(bt.home, 0) > 0 or randf() < 0.6
	_face(bt)


func _face(bt: Dictionary) -> void:
	var a: Vector2i = bt.path[bt.k]
	var b: Vector2i = bt.path[mini(bt.k + 1, bt.path.size() - 1)]
	if b.x > a.x:
		bt.dir = "r"
	elif b.x < a.x:
		bt.dir = "l"
	elif b.y > a.y:
		bt.dir = "d"
	elif b.y < a.y:
		bt.dir = "u"


func boat_pos(bt: Dictionary) -> Vector2:
	if bt.state == "dock" or bt.path.is_empty():
		var off := Vector2(0, 0)
		if bt.slot > 0:
			off = Vector2(5 * (1 if bt.slot % 2 == 1 else -1), 3)
		return Vector2(bt.dock.x * T + 8, bt.dock.y * T + 9) + off
	var a: Vector2i = bt.path[bt.k]
	var b: Vector2i = bt.path[mini(bt.k + 1, bt.path.size() - 1)]
	return (Vector2(a) + (Vector2(b) - Vector2(a)) * bt.prog) * T + Vector2(8, 8)
