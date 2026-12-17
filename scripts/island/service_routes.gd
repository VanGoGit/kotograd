extends Node3D
## Маршруты по построенной сети. Для поездок и анимации используется один граф.
const Town = preload("res://scripts/island/town.gd")
const Vehicle = preload("res://scripts/island/vehicle_models.gd")
const DIR := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]
const RAILS := ["rail","crossing"]

class Service:
	var model: Vehicle
	var stops := []
	var next := 0
	var route := Curve3D.new()
	var distance := 0.0
	var wait := 1.5

var town: Town
var trains: Array[Service] = []
var flight: Service
var _graph := AStar2D.new()
var _lines := {}
var _pieces := {}
var _count := -1
var _tail := -1


func connected(a: Dictionary,b: Dictionary) -> bool:
	refresh()
	if a.tile==b.tile:
		return false
	for line in _lines.get(a.tile,[]):
		if line in _lines.get(b.tile,[]):
			return true
	return false


func refresh() -> void:
	# У острова операции добавления и отмены затрагивают конец списка.
	# Не сканируем карту в кадрах между стройками и при обычной застройке.
	var count := town.placed.size()
	var tail: Dictionary = town.placed.back() if count else {}
	var id: int = tail.node.get_instance_id() if count else 0
	if id==_tail:
		return
	var single_add: bool = count>0 and count==_count+1 and (
		count==1 or town.placed[-2].node.get_instance_id()==_tail)
	_tail = id
	_count = count
	if single_add and tail.kind not in ["station","platform","airport"] and tail.get("surface") not in RAILS:
		return
	for train in trains:
		train.model.queue_free()
	trains.clear()
	_lines.clear()
	_graph.clear()
	var components := {}
	var ids := {}
	var stops := {}
	var airports := []
	for tile in town.terrain:
		if town.terrain[tile] not in RAILS:
			continue
		ids[tile] = ids.size()
		_graph.add_point(ids[tile],Vector2(tile))
	for tile in ids:
		var mask := 0
		for i in DIR.size():
			var neighbor: Vector2i = tile+DIR[i]
			if ids.has(neighbor):
				mask |= 1<<i
				if i<2:
					_graph.connect_points(ids[tile],ids[neighbor])
		_align(tile,mask)
	# Отдельный состав для каждой связной линии, имеющей хотя бы две остановки.
	for start in ids.values():
		if components.has(start):
			continue
		components[start] = start
		var pending := [start]
		while pending:
			for neighbor in _graph.get_point_connections(pending.pop_back()):
				if not components.has(neighbor):
					pending.append(neighbor)
					components[neighbor] = start
	for venue in town.venues:
		if venue.kind=="airport":
			airports.append(venue.node)
		elif venue.kind in ["station","platform"]:
			var area: Rect2i = venue.area
			var center: Vector2i = venue.tile
			var attached := {}
			var radius := area.size.x>>1
			for direction in DIR:
				var edge: Vector2i = center+direction*(radius+1)
				for i in range(-radius,radius+1):
					var tile := edge+Vector2i(direction.y,-direction.x)*i
					if not ids.has(tile):
						continue
					var line: int = components[ids[tile]]
					if not attached.has(line) or tile.distance_squared_to(center)<center.distance_squared_to(attached[line]):
						attached[line] = tile
			_lines[center] = attached.keys()
			for line in attached:
				if not stops.has(line):
					stops[line] = []
				var id_at: int = ids[attached[line]]
				if id_at not in stops[line]:
					stops[line].append(id_at)
	for line in stops:
		if stops[line].size()>=2:
			trains.append(_new_service("train",stops[line]))
	if flight and flight.stops!=airports:
		flight.model.queue_free()
		flight = null
	if not flight and airports:
		flight = _new_service("plane",airports)


func _align(tile: Vector2i,mask: int) -> void:
	var entry: Dictionary = town.surfaces[tile]
	if entry.get("neighbors")==mask:
		return
	entry.neighbors = mask
	# Подменяем только меш рельсов. Платформа моста и скрытое покрытие остаются на месте.
	var part: MeshInstance3D = entry.node.get_child(0)
	var crossing: bool = entry.surface=="crossing"
	var straight := 16 if crossing else 0
	if not _pieces.has(straight):
		_pieces[straight] = part.mesh
	if mask in [0,1,2,4,5,8,10]:
		part.mesh = _pieces[straight]
		if mask==0:
			entry.node.rotation.y = (entry.under.turn if crossing and entry.kind=="road" else entry.turn)*PI/2
		else:
			entry.node.rotation.y = PI/2 if mask in [2,8,10] else 0.0
		return
	var piece := straight+mask
	if not _pieces.has(piece):
		var props := Town.Props.new()
		Town.Attractions.track(props,mask,crossing)
		var holder := Node3D.new()
		_pieces[piece] = props.m.instance(holder).mesh
		holder.free()
	part.mesh = _pieces[piece]
	entry.node.rotation.y = 0


func _new_service(kind: String,stops: Array) -> Service:
	var s := Service.new()
	s.stops = stops
	s.model = Vehicle.new()
	add_child(s.model)
	s.model.build(kind,Color("d64841") if kind=="train" else Color("158bba"))
	if stops.size()>1:
		_depart(s)
	else:
		var airport: Node3D = stops[0]
		s.model.position = _runway(airport)
		s.model.rotation.y = airport.rotation.y+PI/2
	return s


func _depart(s: Service) -> void:
	s.distance = 0.0
	s.route.clear_points()
	var index := s.next
	s.next = (index+1)%s.stops.size()
	if s.model.kind=="plane":
		_fly(s.route,s.stops[index],s.stops[s.next])
	else:
		_follow_rails(s.route,_graph.get_point_path(s.stops[index],s.stops[s.next]))
	_pose(s)


func _follow_rails(curve: Curve3D,points: PackedVector2Array) -> void:
	for i in points.size():
		var tile := Vector2i(points[i])
		var height: float = town.surfaces[tile].node.position.y+0.123
		var p := Vector3(tile.x,height,tile.y)
		if i>0 and i<points.size()-1:
			var in_dir := points[i]-points[i-1]
			var out_dir := points[i+1]-points[i]
			if in_dir!=out_dir:
				var incoming := Vector3(in_dir.x,0,in_dir.y)
				var outgoing := Vector3(out_dir.x,0,out_dir.y)
				curve.add_point(p-incoming*0.49,Vector3.ZERO,incoming*0.27)
				curve.add_point(p+outgoing*0.49,-outgoing*0.27)
				continue
		curve.add_point(p)


func _runway(airport: Node3D) -> Vector3:
	# При показе постройки меняется масштаб модели. На положение полосы он не влияет.
	return airport.position+airport.basis.z.normalized()*0.889+Vector3.UP*0.138


func _fly(curve: Curve3D,origin: Node3D,destination: Node3D) -> void:
	var a := _runway(origin)
	var b := _runway(destination)
	var dir := (b-a).normalized()
	var start := origin.basis.x.normalized()*(1 if dir.dot(origin.basis.x)>0 else -1)
	var end := destination.basis.x.normalized()*(1 if dir.dot(destination.basis.x)>0 else -1)
	var height := clampf(a.distance_to(b)*0.34,7,15)
	var run := minf(6.5,a.distance_to(b)*0.24)
	curve.add_point(a)
	curve.add_point(a+start*0.52,Vector3.ZERO,start*0.48)
	var climb := (dir*run*0.63+Vector3.UP*height*0.36)
	curve.add_point(a+start*run+Vector3.UP*height*0.63,-climb,climb)
	curve.add_point((a+b)*0.5+Vector3.UP*height,-dir*1.5,dir*1.5)
	var descent := (dir*run*0.63+Vector3.DOWN*height*0.36)
	curve.add_point(b-end*run+Vector3.UP*height*0.63,-descent,descent)
	curve.add_point(b-end*0.52,-end*0.48)
	curve.add_point(b)


func _pose(s: Service) -> void:
	var curve := s.route
	s.model.position = curve.sample_baked(s.distance)
	var ahead := curve.sample_baked(minf(s.distance+0.15,curve.get_baked_length()))
	var behind := curve.sample_baked(maxf(s.distance-0.15,0))
	var tangent := (ahead-behind).normalized()
	s.model.rotation = Vector3(-asin(clampf(tangent.y,-1,1)),atan2(tangent.x,tangent.z),0)


func _move(s: Service,delta: float,speed: float) -> void:
	if s.wait>0:
		s.wait -= delta
		return
	var length := s.route.get_baked_length()
	s.distance = minf(length,s.distance+speed*delta)
	_pose(s)
	if s.distance>=length:
		s.wait = 2.0
		_depart(s)


func tick(delta: float) -> void:
	refresh()
	for train in trains:
		_move(train,delta,2.85)
	if flight and flight.stops.size()>1:
		_move(flight,delta,7.5)
