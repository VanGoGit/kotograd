extends "res://scripts/cats.gd"
## Уличный досуг жителей 3D. Бронь в пути хранится в обычном маршруте кота,
## поэтому смена цели или загрузка карты сразу освобождает место.

var mayor_spot := -1
var _next_break := 0.0
var _last_stop := -1


func spot_kind(i: int) -> String:
	if not world.is_ready(i):
		return ""
	var o = world.objs[i]
	var kind: String = o.get("decor",o.t)
	return kind if kind in ["bench","cattree","cushion"] else ""


func spot(c: Dictionary) -> int:
	# Старые сохранения знают только seat. После сноса или замены объекта
	# не показываем позу даже на паузе, до следующего шага симуляции.
	if c.state not in ["idle","sleep"]:
		return -1
	var kind = c.get("resting","bench" if c.has("seat") else "")
	if kind == "" or (kind == "cushion") != (c.state == "sleep"):
		return -1
	var i := roundi(c.y)*W + roundi(c.x)
	return i if spot_kind(i) == kind else -1


func can_invite(i: int) -> bool:
	return available(i,{})


# Без аргумента проверяем место для мэра, с пустым словарём — для нового гостя.
func available(i: int, resident: Variant = null) -> bool:
	var kind := spot_kind(i)
	if kind == "":
		return false
	var left := 2 if kind == "bench" else 1
	if mayor_spot == i and resident != null:
		left -= 1
		if left == 0:
			return false
	for c: Dictionary in _at_tile(i):
		if is_same(c,resident):
			continue
		if c.state == "walk" and c.dest != null and c.dest.kind == "activity":
			if c.dest.i == i and c.dest.t == kind:
				left -= 1
		elif (c.has("resting") or c.has("seat")) and spot(c) == i:
			left -= 1
		if left == 0:
			return false
	return true


func seat_side(c: Dictionary, seated = null) -> int:
	var i := mayor_spot if c.is_empty() else spot(c)
	if i < 0:
		return 0
	if not c.is_empty() and mayor_spot == i:
		return 1
	for other in (world.cats if seated == null else seated):
		if other.has("seat") and not is_same(c,other) and spot(other) == i:
			return -1 if c.is_empty() or c.id < other.id else 1
	return 0


func use_spot(c: Dictionary, i: int, short := false) -> bool:
	if c.is_empty() or c.state not in ["walk","idle","sleep","in"] or not available(i,c):
		return false
	var target := Vector2i(i%W,i/W)
	var path
	if c.state == "in":
		if not world.is_ready(c.at):
			return false
		# Ищем от мебели к любому выходу, даже если первая дверь отрезана водой.
		var doors := world.paths.goals_around(c.at)
		if doors.is_empty():
			return false
		path = world.paths.walk_path(target.x,target.y,doors)
		if path == null or (short and path.size() > 7):
			return false
		path.reverse()
		path.append(target)
		var door: Vector2i = path.pop_front()
		c.x = float(door.x)
		c.y = float(door.y)
	else:
		var start := Vector2i(roundi(c.x),roundi(c.y))
		path = world.paths.walk_path(start.x,start.y,{i:true})
		if path == null:
			return false
		if c.x != start.x or c.y != start.y:
			if path.is_empty() or Vector2(c.x,c.y).distance_squared_to(Vector2(path.front())) > 1.0:
				path.push_front(start)
	c.erase("seat")
	c.erase("resting")
	c.plan = null
	c.erase("trip")
	c.near_car = false
	c.at = -1
	c.path = path
	c.pi = 0
	c.timer = 0.0
	c.dest = {"kind":"activity","i":i,"t":spot_kind(i),"short":short}
	c.state = "walk"
	if _occupants != null:
		_occupy(i,c)
	if path.is_empty():
		_walk_done(c)
	return true


func _nearby_spot(c: Dictionary, origin: Vector2, skip := -1) -> int:
	var nearby := []
	for i in world.stats.strolls:
		var dist := origin.distance_squared_to(world.center_of(i))
		if dist >= 1.0 and dist <= 25.0 and available(i,c):
			nearby.append(i)
	if nearby.size() > 1:
		nearby.erase(skip)
	return -1 if nearby.is_empty() else nearby.pick_random()


func _desired(c: Dictionary) -> Dictionary:
	var d := super(c)
	# Обычная прогулка заканчивается в пределах трёх клеток от цели.
	# До мебели доходим точно, даже если она стоит на соседней клетке.
	if d.kind == "stroll" and spot_kind(d.sb) != "":
		return {"kind":"activity","i":d.sb}
	if d.kind == "wander" and world.abs_hour() >= c.fail_until and randf() < 0.35:
		var origin := world.center_of(c.at) if c.state == "in" else Vector2(c.x,c.y)
		var i := _nearby_spot(c,origin)
		if i >= 0:
			return {"kind":"activity","i":i}
	# Днём у работающего кота есть один короткий перерыв. Место работы
	# сохраняется, даже когда кот вышел размяться. Коты выходят по очереди.
	if d.kind == "work" and c.state == "in" and c.at == c.job and world.abs_hour() >= _next_break \
			and c.get("break_day",0) != world.day and world.hour() >= 9.85 and world.hour() < 15.5:
		_next_break = world.abs_hour()+0.1
		var i := _nearby_spot(c,world.center_of(c.job),_last_stop)
		if i >= 0:
			return {"kind":"activity","i":i,"short":true}
	return d


func _go_to(c: Dictionary, d: Dictionary, allow_car := true) -> void:
	if d.kind != "activity":
		if d.kind == "work" and c.get("break_day",0) == world.day and \
				world.center_of(d.b).distance_squared_to(Vector2(c.x,c.y)) <= 25.0:
			allow_car = false
		super(c,d,allow_car)
	elif d.get("short",false):
		if use_spot(c,d.i,true):
			c.break_day = world.day
			_next_break = world.abs_hour()+1.8
			_last_stop = d.i
	elif not use_spot(c,d.i):
		c.plan = null
		c.timer = 0.5
		c.fail_until = world.abs_hour()+0.3


func _walk_done(c: Dictionary) -> void:
	var d = c.dest
	if d != null and d.kind == "activity":
		c.path = []
		c.dest = null
		c.state = "idle"
		c.timer = 0.2
		if spot_kind(d.i) != d.t or not available(d.i,c):
			return
		c.erase("prop")
		c.erase("prop_left")
		c.resting = d.t
		match d.t:
			"bench":
				c.seat = -1
				c.timer = randf_range(9,16)
			"cattree":
				c.timer = randf_range(5,8)
			"cushion":
				c.state = "sleep"
				c.timer = randf_range(10,16)
		if d.short:
			c.timer = minf(c.timer,7.0)
		world.social.on_stroll(c,d.i)
		return
	# Базовая симуляция тоже позволяет присесть или уснуть по пути.
	# Учитываем бронь мэра и котов, ещё идущих к этому месту.
	super(c)
	if c.state == "sleep" or c.has("seat"):
		var i := roundi(c.y)*W+roundi(c.x)
		if available(i,c):
			c.resting = spot_kind(i)
		else:
			c.erase("seat")
			c.state = "idle"
			c.timer = 0.2


func _update_cat(c: Dictionary, dt: float) -> void:
	if c.state == "walk" and c.dest != null and c.dest.kind == "activity":
		var next: Vector2i = c.path[c.pi]
		if spot_kind(c.dest.i) != c.dest.t or not world.walkable_idx(next.y*W+next.x):
			c.path = []
			c.dest = null
			c.state = "idle"
			c.timer = 0.25
	if c.has("resting"):
		if spot(c) < 0:
			c.timer = 0.0
		if c.timer <= dt:
			c.erase("resting")
	super(c,dt)


func activity_text(c: Dictionary) -> String:
	if spot(c) >= 0:
		match c.get("resting",""):
			"cattree": return "Sharpening claws" if I18n.lang() == "en" else "Точит когти"
			"cushion": return "Napping on a cushion" if I18n.lang() == "en" else "Дремлет на лежанке"
	return super(c)
