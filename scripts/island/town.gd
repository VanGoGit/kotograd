extends Node3D
## Единая сетка для маршрутов, свободного бега и строительства.
const Props = preload("res://scripts/island/props.gd")
const Land = preload("res://scripts/island/land.gd")
const Catalog = preload("res://scripts/island/catalog.gd")
const Architecture = preload("res://scripts/island/architecture.gd")
const Attractions = preload("res://scripts/island/attractions.gd")
const GROUND := Catalog.TERRAIN + Catalog.SURFACES
const BRIDGES := ["road","rail","path","highway","blvd"]
static var ITEMS := Catalog.QUICK.duplicate()
static var NAMES := []
static var PRICES := []
static var BUILDINGS := []
static var TITLES := {}
var surfaces := {}
var wheels: Array[Node3D] = []
var meshes := {}


static func _static_init() -> void:
	for tab in Catalog.TABS:
		for id in tab.tools:
			var k := Catalog.kind(id)
			if k not in ITEMS:
				ITEMS.append(k)
	for k in ITEMS:
		NAMES.append(Catalog.title(k))
		TITLES[k] = NAMES.back()
		PRICES.append(Catalog.cost(k))
		if k=="platform" or (k not in GROUND and k not in Catalog.SMALL):
			BUILDINGS.append(k)


var grid := AStarGrid2D.new()
var blank := false
var glow := StandardMaterial3D.new()
var placed: Array[Dictionary] = []
var venues: Array[Dictionary] = []
var terrain := {}
var palms: Array[Node3D] = []
var wind := 0.0
var tall: Array[Node3D] = []
var preview: Node3D
var ghost := StandardMaterial3D.new()
var outline := StandardMaterial3D.new()
var markers := MultiMeshInstance3D.new()


static func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x),roundi(p.z))


static func point(tile: Vector2i) -> Vector3:
	return Vector3(tile.x,0.033,tile.y)


static func door_at(tile: Vector2i, turn: int, kind := "house") -> Vector2i:
	return tile + [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][turn%4]*(radius_of(kind)+1)


func _ready() -> void:
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("64b9d1")
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.vertex_color_use_as_albedo = true
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	setup_markers()
	var extent := Vector2i(Land.RADII)
	grid.region = Rect2i(-extent,Vector2i(extent.x*2+1,extent.y+Land.PIER_END+1))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for z in range(grid.region.position.y,grid.region.end.y):
			var on_pier := x==0 and z>=Land.PIER_START and z<=Land.PIER_END
			if (not blank and Land.scenic_blocked(x,z)) or (Land.radius(x,z)>Land.WALK_EDGE and not on_pier):
				grid.set_point_solid(Vector2i(x,z))
			elif not is_road(Vector2i(x,z)):
				grid.set_point_weight_scale(Vector2i(x,z),1.35)
	if blank:
		return
	for data in [
		["cafe",-4,-2,1], ["hall",4,-2,0], ["house",-4,-8,2], ["house",0,-8,0],
		["house",4,-8,3], ["shop",-10,-2,3], ["lighthouse",17,-13,0], ["fountain",0,-3,0],
		["house",9,5,1], ["house",-9,5,0], ["house",10,-6,2], ["cafe",-18,-2,3],
		["house",-10,-14,1], ["house",10,-14,0], ["cafe",4,15,2], ["house",-5,15,3]
	]:
		add_prop(data[0],Vector2i(data[1],data[2]),0,data[3])
	for p in [Vector2i(-3,4),Vector2i(3,4),Vector2i(-6,-4),Vector2i(6,-4),
		Vector2i(10,-2),Vector2i(-8,-6),Vector2i(-11,3),Vector2i(11,3),
		Vector2i(-4,9),Vector2i(5,9),Vector2i(-2,-9),Vector2i(1,-10),
		Vector2i(-20,-4),Vector2i(-19,-5),Vector2i(18,9),Vector2i(-14,-13)]:
		add_prop("palm",p,p.x+p.y)
	for s in [-1,1]:
		for z in [3,8,13,19]:
			add_prop("lamp",Vector2i(2*s,z))
		for p in [Vector2i(2,-18),Vector2i(9,-17),Vector2i(19,-10),Vector2i(23,-2),
			Vector2i(23,4),Vector2i(20,9),Vector2i(13,15),Vector2i(7,18),Vector2i(3,20)]:
			add_prop("palm",Vector2i(s*p.x,p.y),s*p.y)
		for x in [14,21]:
			add_prop("lamp",Vector2i(s*x,3))
			add_prop("bench",Vector2i(s*x,-1))
			add_prop("flowers",Vector2i(s*(x-1),-1))
		add_prop("bench",Vector2i(2*s,17),-s)
		add_prop("lamp",Vector2i(8*s,-13))
		add_prop("lamp",Vector2i(8*s,13))
		add_prop("lamp",Vector2i(6*s,-1))
		add_prop("flowers",Vector2i(3*s,3))
		add_prop("flowers",Vector2i(5*s,3))
		add_prop("bench",Vector2i(4*s,3),2)
		add_prop("flowers",Vector2i(2*s,-6))


func model(kind: String, style: int, parent: Node = self) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var varied := kind in ["house","cafe","palm","trailer","townhouse","cottage","apartments","umbrella","domino","cushion","jacaranda"]
	var key := kind+str(style) if varied else kind
	# Геометрия общая для каталога, проекта и готовых копий.
	if meshes.has(key):
		for part in meshes[key]:
			var instance := MeshInstance3D.new()
			instance.mesh = part[0]
			instance.material_override = part[1]
			root.add_child(instance)
	else:
		var props := Props.new()
		match kind:
			"house","cafe": props.house(style,kind=="cafe")
			"hall": props.hall()
			"shop": props.shop()
			"road","sand","hill","t_water","t_meadow","t_grass","t_mountain","t_dry": props.ground_tile(kind)
			"palm": props.palm(3.21+style*0.163)
			"flowers": props.flowers()
			"bench": props.bench()
			"fountain": props.fountain()
			"lamp","lantern": props.lamp()
			"lighthouse": props.lighthouse()
			_:
				if Catalog.category(kind) in range(2,10):
					Architecture.draw(props,kind,style)
				else:
					Attractions.draw(props,kind,style)
		props.finish(root,glow)
		meshes[key] = []
		for part in root.get_children():
			meshes[key].append([part.mesh,part.material_override])
	if kind=="pier_wheel":
		var wheel := Attractions.add_wheel(root,glow)
		if parent==self:
			wheels.append(wheel)
	return root


static func bounds(node: Node3D) -> AABB:
	var box := AABB()
	for child in node.get_children():
		var extent: AABB = child.get_aabb() if child is MeshInstance3D else bounds(child)
		box = box.merge(child.transform*extent)
	return box


static func radius_of(kind: String) -> int:
	return 0 if kind in GROUND or kind in Catalog.SMALL or kind=="lamp" else 1


func footprint(kind: String, center: Vector2i) -> Rect2i:
	var radius := radius_of(kind)
	return Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1))


func mark(area: Rect2i, solid: bool) -> void:
	grid.fill_solid_region(area,solid)


func is_road(tile: Vector2i) -> bool:
	return (not blank and Land.road(tile.x,tile.y)) or terrain.get(tile) in ["road","highway","crossing","blvd"]


func has_venue(kind: String) -> bool:
	return venues.any(func(v): return v.kind==kind)


func item_count() -> int:
	return Catalog.QUICK.size() if blank and not has_venue("hall") else Catalog.QUICK.size()-1


func ground_height(p: Vector3) -> float:
	return surfaces.get(cell(p),{}).get("height",0.033)


func spot(tile: Vector2i) -> Vector3:
	var p := point(tile)
	p.y = ground_height(p)
	return p


func tick(delta: float) -> void:
	wind += delta*1.55
	for i in range(wheels.size()-1,-1,-1):
		if is_instance_valid(wheels[i]):
			wheels[i].rotation.z += 0.25*delta
		else:
			wheels.remove_at(i)
	for palm in palms:
		palm.rotation.z = sin(wind+palm.position.x*0.41+palm.position.z*0.22)*0.026


func add_prop(kind: String, tile: Vector2i, turn := 0, style := 0, new_build := false, instant := false) -> void:
	var previous: Dictionary = surfaces.get(tile,{})
	var surface: String = terrain.get(tile,"")
	var crossing := (kind=="rail" and is_road(tile)) or (kind=="road" and surface=="rail")
	var bridge := surface=="t_water" and kind in BRIDGES
	var prop := model("crossing" if crossing else kind,style)
	prop.position = point(tile)
	prop.position.y = ground_height(prop.position) if terrain.has(tile) else (0.032 if is_road(tile) else 0.0)
	prop.rotation.y = (previous.turn if crossing and kind=="road" else turn)*PI/2
	var area := footprint(kind,tile)
	var entry := {"node":prop,"area":area,"kind":kind,"tile":tile,"turn":turn,"style":style,
		"level":0,"cost":Catalog.cost(kind) if new_build else 0,"built":new_build}
	if kind in GROUND:
		if previous:
			entry.under = previous
			previous.node.visible = bridge
			if not bridge:
				prop.position.y = 0.0
		if bridge:
			prop.position.y = 0.14
			var deck := Props.Shapes.new()
			deck.box(Vector3(0,-0.062,0),Vector3(1,0.12,1),Props.WOOD)
			deck.instance(prop)
		entry.surface = "crossing" if crossing else kind
		entry.height = prop.position.y+float({"hill":0.46,"t_mountain":0.83,"sand":0.051,"road":0.058,
			"rail":0.123,"crossing":0.123,"highway":0.056}.get(entry.surface,0.06))
		set_surface(tile,entry)
	else:
		mark(area,true)
	if kind in BUILDINGS and (kind!="fountain" or new_build):
		entry.door = door_at(tile,turn,kind)
		venues.append(entry)
	if kind=="palm":
		palms.append(prop)
	if kind not in GROUND and kind not in ["flowers","bench"]:
		prop.set_meta("height",prop.position.y+bounds(prop).end.y)
		prop.set_meta("width",1.56 if area.size.x==3 else 0.38)
		tall.append(prop)
	if new_build:
		placed.append(entry)
	if new_build and not instant and kind not in GROUND:
		prop.scale = Vector3.ONE*0.01
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(prop,"scale",Vector3.ONE,0.36)


func set_surface(tile: Vector2i, entry: Dictionary) -> void:
	if entry.is_empty():
		terrain.erase(tile)
		surfaces.erase(tile)
		grid.set_point_weight_scale(tile,1.35)
	else:
		surfaces[tile] = entry
		terrain[tile] = entry.surface
		entry.node.show()
		grid.set_point_weight_scale(tile,1.0 if entry.surface in Catalog.SURFACES else 1.5)
	mark(Rect2i(tile,Vector2i.ONE),terrain.get(tile)=="t_water")


func upgrade(entry: Dictionary) -> void:
	entry.cost += Catalog.next_cost(entry.kind,entry.level)
	entry.level += 1
	var badge := Props.Shapes.new()
	var x: float = -0.31+entry.level*0.19
	var z := float(radius_of(entry.kind))+0.39
	var y := 0.17 if entry.kind=="parking" else 0.44
	badge.rod(Vector3(x,0,z),Vector3(x,y,z),0.026,Props.INK,-1,5)
	badge.ball(Vector3(x,y,z),Vector3.ONE*0.105,Props.SUN,7,4)
	badge.instance(entry.node)


func undo() -> void:
	if placed.is_empty():
		return
	var last: Dictionary = placed.pop_back()
	if last.kind in GROUND:
		set_surface(last.tile,last.get("under",{}))
	else:
		mark(last.area,false)
	venues.erase(last)
	palms.erase(last.node)
	tall.erase(last.node)
	last.node.queue_free()


func open(tile: Vector2i) -> bool:
	return grid.is_in_boundsv(tile) and not grid.is_point_solid(tile)


func can_move(p: Vector3) -> bool:
	for x in [-0.241,0.241]:
		for z in [-0.241,0.241]:
			if not open(cell(p+Vector3(x,0,z))):
				return false
	return true


func route(from: Vector3, to: Vector2i) -> Array[Vector2i]:
	if not open(to):
		return []
	var result := grid.get_id_path(cell(from),to)
	if result.size()>1 and from.distance_to(point(result[0])) < 0.14:
		result.pop_front()
	return result


func adjacent(area: Rect2i, types: Array) -> bool:
	for i in area.size.x:
		for p in [Vector2i(area.position.x+i,area.position.y-1),Vector2i(area.position.x+i,area.end.y),
				Vector2i(area.position.x-1,area.position.y+i),Vector2i(area.end.x,area.position.y+i)]:
			if terrain.get(p,"") in types:
				return true
	return false


func check_site(kind: String, tile: Vector2i, mayor: Node3D, cats: Array) -> String:
	if mayor and point(tile).distance_to(mayor.position)>6.6:
		return "Подойдите поближе"
	var d := Catalog.data(kind)
	if (kind=="hall" or d.has("wonder")) and has_venue(kind):
		return "Мэрия уже построена" if kind=="hall" else "Уже есть на острове"
	var area := footprint(kind,tile)
	var base: String = terrain.get(tile,"")
	if d.has("need_water") and Land.radius(tile.x,tile.y)<0.77 and not adjacent(area,["t_water"]):
		return "Выберите берег или участок у пруда"
	if d.has("need_high") and base not in ["hill","t_mountain"]:
		return "Нужна возвышенность 3 × 3"
	if d.has("need_blvd") and not adjacent(area,["blvd"]):
		return "Положите рядом с бульваром"
	if d.has("need_rail") and not adjacent(area,["rail","crossing"]):
		return "Нужны рельсы у края участка"
	for x in range(area.position.x,area.end.x):
		for z in range(area.position.y,area.end.y):
			if Land.radius(x,z)>0.84 or (abs(x)<=1 and z>=Land.PIER_START):
				return "Слишком близко к воде"
			var part := Vector2i(x,z)
			var ground: String = terrain.get(part,"")
			var crossing := (kind=="rail" and is_road(part) and ground!="crossing") or (kind=="road" and ground=="rail")
			if (is_road(part) or ground in Catalog.SURFACES) and not crossing:
				return "Оставьте улицу свободной"
			if ground=="t_water" and kind not in BRIDGES and kind not in Catalog.TERRAIN:
				return "Здесь вода"
			if ground==kind or (not open(part) and ground!="t_water"):
				return "Здесь уже занято"
			if kind not in GROUND and elevation(ground)!=elevation(base):
				return "Выберите ровный участок 3 × 3"
	if not mayor:
		return ""
	if kind not in GROUND or kind=="t_water":
		for v in venues:
			if area.has_point(v.door):
				return "Оставьте проход к зданию"
	for actor in cats + [mayor]:
		var delta: Vector3 = actor.position-point(tile)
		if maxf(absf(delta.x),absf(delta.z)) < area.size.x*0.5+0.38:
			return "Здесь стоит котик"
	return ""


static func elevation(ground: String) -> int:
	match ground:
		"hill": return 1
		"t_mountain": return 2
	return 0


func access_error(kind: String, tile: Vector2i, turn: int, mayor: Node3D) -> String:
	if kind in GROUND and kind!="t_water":
		return ""
	var area := footprint(kind,tile)
	var pier := Vector2i(0,Land.PIER_START)
	var door := door_at(tile,turn,kind)
	mark(area,true)
	var error := ""
	if kind in BUILDINGS and (not open(door) or grid.get_id_path(pier,door).is_empty()):
		error = "Поверните вход к свободной клетке"
	elif grid.get_id_path(pier,cell(mayor.position)).is_empty():
		error = "Не перекрывайте дорогу к причалу"
	else:
		for v in venues:
			if area.has_point(v.door) or grid.get_id_path(pier,v.door).is_empty():
				error = "Оставьте проход к зданию"
				break
	mark(area,false)
	return error


func setup_markers() -> void:
	# Все подсказки свободных клеток рисуются одним вызовом.
	var shape := Props.Shapes.new()
	shape.disk(0,0,0,0.189,0.01,Color("177e66"),-1,16)
	shape.disk(0,0.01,0,0.155,0.013,Color("fff9e9"),-1,16)
	shape.box(Vector3(0,0.031,0),Vector3(0.201,0.014,0.052),Color("187d5f"))
	shape.box(Vector3(0,0.031,0),Vector3(0.052,0.014,0.201),Color("187d5f"))
	var sample := shape.instance(self)
	markers.multimesh = MultiMesh.new()
	markers.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	markers.multimesh.mesh = sample.mesh
	markers.multimesh.instance_count = 15*15
	markers.material_override = sample.material_override
	markers.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample.queue_free()
	add_child(markers)
	markers.hide()


func show_sites(kind: String, mayor: Node3D, cats: Array) -> Array[Vector2i]:
	var origin := cell(mayor.position)
	var sites: Array[Vector2i] = []
	for x in range(-7,8):
		for z in range(-7,8):
			var tile := origin+Vector2i(x,z)
			if check_site(kind,tile,mayor,cats).is_empty():
				markers.multimesh.set_instance_transform(sites.size(),Transform3D(Basis.IDENTITY,spot(tile)+Vector3.UP*0.042))
				sites.append(tile)
	markers.multimesh.visible_instance_count = sites.size()
	markers.show()
	return sites


func show_preview(kind: String, style: int) -> void:
	if is_instance_valid(preview):
		preview.queue_free()
		preview = null
	if kind.is_empty():
		markers.hide()
		return
	preview = model(kind,style)
	for mesh in preview.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame := Props.Shapes.new()
	var size := footprint(kind,Vector2i.ZERO).size.x
	for s in [-1,1]:
		frame.box(Vector3(size*s*0.5,0.091,0),Vector3(0.083,0.08,size+0.08),Color.WHITE)
		frame.box(Vector3(0,0.091,size*s*0.5),Vector3(size,0.08,0.083),Color.WHITE)
		frame.rod(Vector3(s*0.281,0.173,size*0.5+0.105),Vector3(0,0.173,size*0.5+0.418),0.073,Color.WHITE)
	frame.instance(preview,outline).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_preview(tile: Vector2i, turn: int, valid: bool) -> void:
	preview.position = spot(tile)
	preview.rotation.y = turn*PI/2
	ghost.albedo_color = Color("b0ffe4bd") if valid else Color("ff615579")
	outline.albedo_color = Color("00bd73") if valid else Color("f3343f")


func reveal_player(camera: Vector3, player: Vector3) -> void:
	# Убираем только те декорации, которые оказались между камерой и мэром.
	var target := player + Vector3.UP*0.81
	var line := Vector2(camera.x-player.x,camera.z-player.z)
	for prop in tall:
		var offset := Vector2(prop.position.x-player.x,prop.position.z-player.z)
		var t := clampf(offset.dot(line)/maxf(0.001,line.length_squared()),0,1)
		prop.visible = t<=0 or lerpf(target.y,camera.y,t)>float(prop.get_meta("height")) or (
			offset.distance_to(t*line)>float(prop.get_meta("width"))+0.24)
