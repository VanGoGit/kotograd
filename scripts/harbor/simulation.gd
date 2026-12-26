extends "res://scripts/world.gd"
## Общая симуляция KotoWorld с уличными занятиями для жителей 3D.

signal navigate(wp: Vector2)
var profile := {}
var inhabited := false


func _init() -> void:
	cats_ai = preload("res://scripts/harbor/resident_ai.gd").new(self)
	set_process(false)


func center_cam(tx: float, ty: float) -> void:
	super(tx, ty)
	navigate.emit(map_focus)


func upgrade(b: int) -> bool:
	if not super(b):
		return false
	objs_version += 1
	return true


func _terraform(x: int, y: int, kind: int) -> void:
	super(x, y, kind)
	objs_version += 1
	recalc()


func _update_construction(dt: float) -> void:
	var count: int = stats.constructing.size()
	super(dt)
	if stats.constructing.size() != count:
		objs_version += 1


func new_game() -> void:
	super()
	if inhabited:
		_waterfront()
		compute_shore()


# A small walkable loop with a market square and fishing pier. Keep all other
# seeds completely procedural, including empty starts on the same coastline.
func _waterfront() -> void:
	var origin := Vector2i(mapgen.start_spot())
	var block := [
		" p    j  p   ",
		" hhh  T p F  ",
		"     +  *    ",
		" #=========# ",
		" = b + f c = ",
		" = *p+  k*p= ",
		" =+++++++++= ",
		" =ja s   a = ",
		" #=========# ",
		" p*u  d  u*p ",
	]
	var keys := {"h":"house","p":"palm","j":"jacaranda","T":"townhall","F":"farm",
		"#":"road","=":"road","+":"path","*":"flowers","b":"bakery","c":"cafe",
		"f":"fountain","a":"bench","d":"pier","u":"umbrella","k":"cattree","s":"cushion"}
	for y in range(-5, 6):
		for x in range(-7, 8):
			var i := (origin.y + y) * W + origin.x + x
			objs[i] = null
			terrain[i] = D.SAND if y >= 4 else GRASS
			if y == 5 and abs(x) <= 5:
				terrain[i] = WATER
	for y in block.size():
		for x in block[y].length():
			var key: String = block[y][x]
			if keys.has(key):
				var i: int = (origin.y + y - 5) * W + origin.x + x - 6
				var o := place_obj(i, keys[key], x * 17 + y, 0)
				if key == "+" and y == 6 and x in [2, 10]:
					o.decor = "lantern"
	time = 0.145
	recalc()
	rebuild_maps()
	for n in 8:
		cats_ai.spawn_cat()
	_assign_jobs()
	rebuild_maps()
	goals.sync_silently()
	parts.clear()
	floats.clear()
	map_focus = Vector2(origin) * T + Vector2(8, 24)
