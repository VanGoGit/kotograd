extends RefCounted
## A room keeps the artist's coordinates. One transform moves all parts of a
## furnishing, including its light, walk blockers, pick boxes and seating.
const Interiors = preload("res://scripts/island/interiors.gd")
const STEP := Interiors.STEP
const ENTRY := Vector2i(roundi(Interiors.ENTRY.x/STEP),roundi(Interiors.ENTRY.z/STEP))
const DEFAULT := Color.TRANSPARENT
const PAINT := [DEFAULT,Color("d64263"),Color("e9912c"),Color("169886"),Color("407cb8"),Color("8b5abb"),Color("ef7994"),Color("744534")]
const PAPER := [DEFAULT,Color("ffded4"),Color("fff0b0"),Color("c4efda"),Color("c5e7ff"),Color("e3d6fd"),Color("ffdae9"),Color("efe3ce")]
const FLOOR := [DEFAULT,Color("efbd83"),Color("ad6746"),Color("6ecbb1"),Color("71b6df"),Color("b49adf"),Color("ef96a1"),Color("774237")]
const EXTRAS := ["sofa","coffee_table","chair","stool","plant","shelves","speaker"]
const MAX_ITEMS := 32
const NAMES := {
	"rug":["Ковёр","Rug"], "plant":["Фикус","Plant"], "sofa":["Диван","Sofa"],
	"shelves":["Стеллаж","Bookcase"], "globe":["Глобус","Globe"], "desk":["Стол мэра","Mayor's desk"],
	"checkout":["Касса","Checkout"], "rack":["Вешалка","Clothes rack"], "display":["Витрина","Display"],
	"bar":["Барная стойка","Coffee bar"], "cafe_table":["Стол с табуретами","Table and stools"],
	"bed":["Кровать","Bed"], "nightstand":["Тумба с лампой","Bedside lamp"],
	"coffee_table":["Столик","Coffee table"], "chair":["Стул","Chair"],
	"cooler":["Кулер","Water dispenser"], "speaker":["Колонка","Speaker"],
	"suitcase":["Чемодан","Suitcase"], "workstation":["Рабочий стол","Work desk"],
	"counter":["Стойка","Counter"], "crates":["Ящики","Crates"], "mat":["Коврик","Mat"],
	"washer":["Стиральная машина","Washer"], "camera":["Камера","Camera"],
	"cinema_seat":["Кресло","Armchair"], "game":["Игровой автомат","Arcade machine"],
	"sculpture":["Скульптура","Sculpture"], "telescope":["Телескоп","Telescope"],
	"fridge":["Холодильник","Fridge"], "stove":["Плита","Stove"], "sink":["Мойка","Sink"],
	"bath":["Ванна","Bathtub"], "basket":["Корзинка","Basket"],
	"dining":["Обеденный стол","Dining table"], "stool":["Табурет","Stool"],
}

class Piece:
	var id: String
	var kind: String
	var origin: Vector2
	var at: Vector2
	var turn := 0
	var color := 0
	var attached: Array[Node3D] = []
	var box := AABB()
	var base := Rect2()
	var node: Node3D

	func pose() -> Transform3D:
		var rot := Basis(Vector3.UP,turn*PI/2)
		return Transform3D(rot,Vector3(at.x,0,at.y)-rot*Vector3(origin.x,0,origin.y))

	func footprint() -> Rect2:
		var size := base.size if turn%2 == 0 else Vector2(base.size.y,base.size.x)
		var mid := base.get_center()
		var center := pose()*Vector3(mid.x,0,mid.y)
		return Rect2(Vector2(center.x,center.z)-size/2,size)

	func moved() -> bool:
		return extra() or turn != 0 or not at.is_equal_approx(origin)

	func extra() -> bool:
		return id.begins_with("+")

	func add_bounds(aabb: AABB) -> void:
		box = box.merge(aabb) if box.has_surface() else aabb


var pieces := {}
var current: Piece
var scale := Vector2.ONE
var wall := 0
var floor_id := 0
var grid := AStarGrid2D.new()
var editing := false
var extra_id := ""
# Walkable areas dedicated to an activity (dance floor, bowling lane).
var clear_floor: Array[Rect2] = []
var _saved := {}
var _blocks: Array[Rect2] = []
var _owners: Array[Piece] = []
var _spots: Array[Dictionary] = []


static func _integer(v, limit: int) -> bool:
	return (v is float or v is int) and v >= 0 and v < limit and int(v) == v


## Optional 3D data in a city JSON. Keep a bad piece from spoiling the city.
static func clean(raw) -> Dictionary:
	var safe := {}
	if not raw is Dictionary:
		return safe
	for key in ["wall","floor"]:
		if _integer(raw.get(key),PAINT.size()) and raw[key] != 0:
			safe[key] = int(raw[key])
	var items := {}
	if raw.get("items") is Dictionary:
		for id in raw.items:
			if items.size() >= MAX_ITEMS:
				break
			var row = raw.items[id]
			if not id is String or id.length() > 24:
				continue
			var kind: String = id.rstrip("0123456789")
			if kind.begins_with("+"):
				if not kind.substr(1) in EXTRAS:
					continue
			elif not NAMES.has(kind):
				continue
			if not row is Array or row.size() != 4 or not _integer(row[2],4) or not _integer(row[3],PAINT.size()):
				continue
			if not (row[0] is float or row[0] is int) or not (row[1] is float or row[1] is int):
				continue
			if absf(row[0]) <= 4.4 and absf(row[1]) <= 3.1:
				items[id] = [float(row[0]),float(row[1]),int(row[2]),int(row[3])]
	if not items.is_empty():
		safe.items = items
	return safe


func load_layout(data: Dictionary) -> void:
	wall = data.get("wall",0)
	floor_id = data.get("floor",0)
	_saved = data.get("items",{})


func snapshot() -> Dictionary:
	var data := {}
	if wall: data.wall = wall
	if floor_id: data.floor = floor_id
	var items := {}
	for item: Piece in pieces.values():
		if item.color or item.moved():
			items[item.id] = [item.at.x,item.at.y,item.turn,item.color]
	if not items.is_empty():
		data.items = items
	return data


func extras() -> Array:
	return _saved.keys().filter(func(id):return id.begins_with("+"))


func start(kind: String, x: float, z: float) -> void:
	if kind == "":
		current = null
		return
	var id := kind if extra_id.is_empty() else extra_id
	var n := 1
	while pieces.has(id):
		n += 1
		id = kind+str(n)
	current = Piece.new()
	current.id = id
	current.kind = kind
	current.origin = Vector2(x,z)
	current.at = current.origin
	if _saved.has(id):
		var row: Array = _saved[id]
		current.at = Vector2(row[0],row[1])
		current.turn = row[2]
		current.color = row[3]
	pieces[id] = current


func block() -> void:
	_owners.append(current)


func limits() -> Rect2:
	var extent := Vector2(4.33,2.91)*scale
	return Rect2(-extent,extent*2)


func _point(pose: Transform3D, at: Vector2) -> Vector2:
	var v := pose*Vector3(at.x,0,at.y)
	return Vector2(v.x,v.z)


func _obstacles() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for i in _blocks.size():
		var r := _blocks[i]
		var item := _owners[i]
		if item and item.moved():
			var size := r.size if item.turn%2 == 0 else Vector2(r.size.y,r.size.x)
			r = Rect2(_point(item.pose(),r.get_center())-size/2,size)
		result.append(r)
	return result


# The preview and the mayor use the same grid.
# A route can finish next to the requested point, never across a wall.
func _routes(blocks: Array[Rect2], output: Array[Dictionary] = []) -> bool:
	Interiors.set_blocks(grid,blocks)
	if grid.is_point_solid(ENTRY):
		return false
	var valid := true
	for index in _spots.size():
		var s := _spots[index]
		var item: Piece = pieces.get(s.piece)
		var pose := item.pose() if item else Transform3D.IDENTITY
		var front := _point(pose,s.front)
		var goal := Vector2i((front/STEP).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
		var path := grid.get_id_path(ENTRY,goal,true)
		var end: Vector2i = path.back() if not path.is_empty() else ENTRY
		if path.is_empty() or Vector2(end).distance_to(front/STEP) >= 3.5:
			if output.is_empty():
				return false
			valid = false
		if not output.is_empty():
			var spot := s.duplicate()
			spot.approach = end
			spot.front = front
			if item:
				spot.box = pose*s.box
				spot.yaw += item.turn*PI/2
				if s.has("seat"):
					spot.seat = pose*s.seat
			output[index] = spot
	return valid


## Fast checks first. Rugs can go under furniture, exercise mats need space.
func problem() -> String:
	var blocks := _obstacles()
	for item: Piece in pieces.values():
		if not item.moved():
			continue
		var area := item.footprint()
		if not limits().encloses(area):
			return "wall"
		for reserved in clear_floor:
			if area.intersects(reserved):
				return "activity"
		if item.kind == "rug":
			continue
		if area.intersects(Rect2(-0.49,1.08,0.98,2.25)):
			return "door"
		for i in blocks.size():
			if item != _owners[i] and area.intersects(blocks[i]):
				return "occupied"
		for other: Piece in pieces.values():
			if other != item and other.kind == "mat" and area.intersects(other.footprint()):
				return "occupied"
	if not _routes(blocks):
		return "path"
	return ""


func _fit_purchase(item: Piece) -> bool:
	# A previous visit may have moved a desk over the shop's default spot.
	var border := limits()
	for angle in [0,1,3,2]:
		item.turn = angle
		for radius in range(ceili(border.size.x/0.4)+1):
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if maxi(absi(x),absi(y)) != radius:
						continue
					item.at = item.origin+Vector2(x,y)*0.4
					if border.encloses(item.footprint()) and problem().is_empty():
						return true
	return false


func _discard(ids: Array, spots: Array[Dictionary]) -> void:
	for id in ids:
		pieces.erase(id)
	for i in range(_owners.size()-1,-1,-1):
		if _owners[i] and _owners[i].id in ids:
			_owners.remove_at(i)
			_blocks.remove_at(i)
	_spots.assign(_spots.filter(func(s):return s.piece not in ids))
	spots.resize(_spots.size())


func prepare(blocks: Array[Rect2], spots: Array[Dictionary], purchase: String) -> void:
	var cells := Vector2i(((limits().size*0.5-Vector2.ONE*0.30)/STEP).floor())
	grid.region = Rect2i(-cells,cells*2+Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	_blocks = blocks.duplicate()
	_spots = spots.duplicate()
	for i in blocks.size():
		var owner := _owners[i]
		if owner:
			owner.base = owner.base.merge(blocks[i]) if owner.base.has_area() else blocks[i]
	for item: Piece in pieces.values():
		if not item.base.has_area():
			var box := item.box
			item.base = Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
	if pieces.has(purchase):
		# Never reset a valid room to make space for a single new item.
		if pieces.size() > MAX_ITEMS or (not problem().is_empty() and not _fit_purchase(pieces[purchase])):
			_discard([purchase],spots)
	elif not _saved.is_empty() and not problem().is_empty():
		# An incompatible import falls back to the original plan, keeping dyes.
		_discard(extras(),spots)
		for item: Piece in pieces.values():
			item.at = item.origin
			item.turn = 0
	blocks.assign(_obstacles())
	_routes(blocks,spots)


func pick(origin: Vector3, end: Vector3) -> String:
	var best := ""
	var dist := INF
	for piece: Piece in pieces.values():
		var hit = (piece.pose()*piece.box).grow(0.018).intersects_segment(origin,end)
		if hit != null and hit.distance_squared_to(origin) < dist:
			best = piece.id
			dist = hit.distance_squared_to(origin)
	return best
