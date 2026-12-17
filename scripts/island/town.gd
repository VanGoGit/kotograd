extends Node3D
## Единая сетка для маршрутов, свободного бега и строительства.
const Props = preload("res://scripts/island/props.gd")
const Land = preload("res://scripts/island/land.gd")
const ITEMS := ["house","palm","bench","flowers","shop","cafe","road","hill","sand","hall"]
const NAMES := ["Домик","Пальма","Скамейка","Клумба","Магазин","Кафе","Улица","Холм","Песок","Мэрия"]
const PRICES := [65,9,12,6,95,85,3,5,2,110]
const BUILDINGS := ["house","shop","cafe","hall"]
const GROUND := ["road","hill","sand"]
const TITLES := {"house":"Домик","hall":"Мэрия","cafe":"Кафе","shop":"Магазин"}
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


static func door_at(tile: Vector2i, turn: int) -> Vector2i:
	return tile + [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][turn%4]*2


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


func model(kind: String, style: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var props := Props.new()
	match kind:
		"house","cafe": props.house(style,kind=="cafe")
		"hall": props.hall()
		"shop": props.shop()
		"road","sand","hill": props.ground_tile(kind)
		"palm": props.palm(3.21+style*0.163)
		"flowers": props.flowers()
		"bench": props.bench()
		"fountain": props.fountain()
		"lamp": props.lamp()
		"lighthouse": props.lighthouse()
	props.finish(root,glow)
	return root


func footprint(kind: String, center: Vector2i) -> Rect2i:
	var radius := 1 if kind in BUILDINGS or kind in ["lighthouse","fountain"] else 0
	return Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1))


func mark(area: Rect2i, solid: bool) -> void:
	grid.fill_solid_region(area,solid)


func is_road(tile: Vector2i) -> bool:
	return (not blank and Land.road(tile.x,tile.y)) or terrain.get(tile)=="road"


func has_venue(kind: String) -> bool:
	return venues.any(func(v): return v.kind==kind)


func item_count() -> int:
	return ITEMS.size() if blank and not has_venue("hall") else ITEMS.size()-1


func ground_height(p: Vector3) -> float:
	match terrain.get(cell(p),""):
		"hill": return 0.46
		"road": return 0.058
		"sand": return 0.051
	return 0.033


func spot(tile: Vector2i) -> Vector3:
	var p := point(tile)
	p.y = ground_height(p)
	return p


func tick(delta: float, rain: float) -> void:
	wind += delta*(1.55+rain)
	for palm in palms:
		palm.rotation.z = sin(wind+palm.position.x*0.41+palm.position.z*0.22)*(0.026+rain*0.036)


func add_prop(kind: String, tile: Vector2i, turn := 0, style := 0, new_build := false, instant := false) -> void:
	var prop := model(kind,style)
	prop.position = point(tile)
	prop.position.y = ground_height(prop.position) if terrain.has(tile) else (0.032 if is_road(tile) else 0.0)
	prop.rotation.y = turn*PI/2
	var area := footprint(kind,tile)
	var entry := {"node":prop,"area":area,"kind":kind,"tile":tile,"turn":turn,"style":style}
	if kind in GROUND:
		terrain[tile] = kind
		grid.set_point_weight_scale(tile,1.0 if kind=="road" else (2.1 if kind=="hill" else 1.6))
	else:
		mark(area,true)
	if kind in BUILDINGS:
		entry.door = door_at(tile,turn)
		venues.append(entry)
	if kind=="palm":
		palms.append(prop)
	if kind not in GROUND and kind not in ["flowers","bench"]:
		prop.set_meta("height",6.4 if kind=="lighthouse" else (2.76 if kind=="lamp" else 3.65))
		prop.set_meta("width",1.56 if area.size.x==3 else 0.34)
		tall.append(prop)
	if new_build:
		placed.append(entry)
	if new_build and not instant and kind not in GROUND:
		prop.scale = Vector3.ONE*0.01
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(prop,"scale",Vector3.ONE,0.36)


func undo() -> void:
	if placed.is_empty():
		return
	var last: Dictionary = placed.pop_back()
	if last.kind in GROUND:
		terrain.erase(last.tile)
		grid.set_point_weight_scale(last.tile,1.35)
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


func check_site(kind: String, tile: Vector2i, mayor: Node3D, cats: Array) -> String:
	if kind=="hall" and has_venue("hall"):
		return "Мэрия уже построена"
	if mayor and point(tile).distance_to(mayor.position)>6.6:
		return "Подойдите поближе"
	var area := footprint(kind,tile)
	for x in range(area.position.x,area.end.x):
		for z in range(area.position.y,area.end.y):
			if Land.radius(x,z)>0.84 or z>=Land.PIER_START:
				return "Слишком близко к воде"
			var part := Vector2i(x,z)
			if is_road(part):
				return "Оставьте улицу свободной"
			if terrain.has(part) and (kind in GROUND or terrain.get(part)!=terrain.get(tile)):
				return "Выберите ровный участок"
			if terrain.has(tile) and not terrain.has(part):
				return "Выберите ровный участок"
			if not open(part):
				return "Здесь уже занято"
	if not mayor:
		return ""
	if kind not in GROUND:
		for v in venues:
			if area.has_point(v.door):
				return "Оставьте проход к зданию"
	for actor in cats + [mayor]:
		var d: Vector3 = actor.position-point(tile)
		if maxf(absf(d.x),absf(d.z)) < area.size.x*0.5+0.38:
			return "Здесь стоит котик"
	return ""


func access_error(kind: String, tile: Vector2i, turn: int, mayor: Node3D) -> String:
	if kind in GROUND:
		return ""
	var area := footprint(kind,tile)
	var pier := Vector2i(0,Land.PIER_START)
	var door := door_at(tile,turn)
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
	for mesh in preview.get_children():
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
