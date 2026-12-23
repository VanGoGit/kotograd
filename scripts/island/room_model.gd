extends RefCounted
## Стены и статичная мебель комнаты объединяются в один меш с цветом вершин.
const Shapes = preload("res://scripts/island/shapes.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const CREAM := Color("fff3d4")
const WOOD := Color("b76239")
const WALNUT := Color("753e32")
const HONEY := Color("ffbe42")
const ROSE := Color("ee5c55")
const TEAL := Color("12847d")
const NAVY := Color("273858")
const PALE := Color("9edae7")
const LEAF := Color("4ca75d")
const INK := Color("392638")
const ACCENTS := {"hall":TEAL,"house":Color("d86544"),"cafe":Color("d03d49"),"shop":Color("7166bf")}

# В едином непрозрачном меше альфа хранит номер отделки для room_finish.gdshader.
enum Finish { PAPER = 1, GRAIN, QUILT, TILE, PANEL, LIGHTHOUSE, MENU, REEF, CAPTAIN, BOAT, PLANK, MAT, SEA }

var m := Shapes.new()
var obstacles: Array[Rect2] = []
var globe: MeshInstance3D
var _root: Node3D
var _material := ShaderMaterial.new()
var _furniture: Array[Array] = []


# Цвета DYE и LIGHT из art/blender/furnish.py. Сохраняем номер отделки в альфа-канале.
func _model(key: String, tint: Color, light: Color) -> Mesh:
	if tint == Color.TRANSPARENT:
		return Studio.mesh("room_" + key)
	return Studio.recolor("room_" + key, {
		"009086":tint, "52bca5":tint.lightened(0.16) if light == Color.TRANSPARENT else light})


func _place(key: String, pos: Vector3, tint := Color.TRANSPARENT, stretch := Vector3.ONE, light := Color.TRANSPARENT) -> void:
	_furniture.append([_model(key,tint,light),Transform3D(Basis.from_scale(stretch),pos)])


func _moving(key: String, pos: Vector3, tint := Color.TRANSPARENT) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _model(key,tint,Color.TRANSPARENT)
	piece.position = pos
	piece.material_override = _material
	_root.add_child(piece)
	return piece


func _assemble() -> void:
	# У стен и картин вершины уже расположены тройками. Статичную мебель
	# добавляем с индексами Blender, чтобы не дублировать вершины и вызовы отрисовки.
	var indices := PackedInt32Array()
	indices.resize(m.vertices.size())
	for i in indices.size():
		indices[i] = i
	for item in _furniture:
		var mesh: Mesh = item[0]
		var pose: Transform3D = item[1]
		var source := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var faces: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		var base := m.vertices.size()
		for i in faces.size():
			faces[i] += base
		indices.append_array(faces)
		if pose.basis != Basis.IDENTITY:
			var normal_basis := pose.basis.inverse().transposed()
			for i in normals.size():
				normals[i] = (normal_basis*normals[i]).normalized()
		m.vertices.append_array(pose*points)
		m.normals.append_array(normals)
		m.colors.append_array(source[Mesh.ARRAY_COLOR])
	_furniture.clear()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.vertices
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var room := MeshInstance3D.new()
	room.name = "Interior"
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	room.mesh = surface
	room.material_override = _material
	_root.add_child(room)


func _finish(tint: Color, style: Finish) -> Color:
	return Color(tint,style/255.0)


func _picture(center: Vector3, size: Vector2, style: Finish) -> void:
	var right := Vector3.RIGHT*size.x*0.5
	var down := Vector3.DOWN*size.y*0.5
	var first := m.vertices.size()
	m.face(center-right-down,center+right-down,center+right+down,center-right+down,Color.WHITE,Vector3.BACK)
	# R и G задают углы иллюстрации. Дополнительная UV-развёртка остальной комнаты не нужна.
	for i in range(first,m.vertices.size()):
		var v := m.vertices[i]-center
		m.colors[i] = _finish(Color(float(v.x>0),float(v.y<0),0),style)


func _diptych() -> void:
	for side in [-1,1]:
		var pos := Vector3(side*1.231,2.184,-3.058)
		_place("picture_frame",pos)
		_picture(pos+Vector3.BACK*0.09,Vector2(0.706,0.816),Finish.CAPTAIN if side<0 else Finish.BOAT)


func _accent(kind: String) -> Color:
	return ACCENTS[kind]


func _venue(_kind: String) -> void:
	pass


func build(parent: Node3D, kind: String, furniture: Array[int]) -> void:
	_root = parent
	var accent := _accent(kind)
	_material.shader = preload("res://scripts/island/room_finish.gdshader")
	_material.set_shader_parameter("prints",preload("res://assets/room_prints.svg"))
	_material.set_shader_parameter("accent",accent)
	_shell(kind,accent)
	match kind:
		"hall": _hall(furniture)
		"shop": _shop()
		"cafe": _cafe()
		"house": _house()
		_: _venue(kind)
	_assemble()
	var stage := Shapes.new()
	stage.box(Vector3(0,-0.65,0),Vector3(500,0.2,500),Color("26465e"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stage.instance(parent,mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := OmniLight3D.new()
	fill.position = Vector3(0,3.8,0.65)
	fill.light_color = Color("ffe6be")
	fill.light_energy = 0.24
	fill.omni_attenuation = 0.8
	fill.omni_range = 9
	parent.add_child(fill)


func _block(x: float,z: float,w: float,d: float) -> void:
	obstacles.append(Rect2(x-w/2,z-d/2,w,d))


func _shell(kind: String, accent: Color) -> void:
	m.box(Vector3(0,-0.246,0),Vector3(9.42,0.49,6.7),WALNUT)
	m.box(Vector3(0,-0.106,0),Vector3(9.45,0.075,6.74),HONEY)
	if kind=="cafe":
		for x in 15:
			for z in 11:
				var tint := CREAM if (x+z)%2 else Color("8ed4c1")
				m.box(Vector3((x-7)*0.6,0.01,(z-5)*0.6),Vector3(0.593,0.02,0.593),_finish(tint,Finish.TILE))
	else:
		for i in 15:
			var z := (i-7)*0.44
			var x := -4.5
			while x<4.49:
				var width := minf(4.5-x,(1.33+i%4*0.49) if x==-4.5 else 3.1)
				var tint := Color("d98b52").lightened(0.045*((i+roundi(x)+7)%4))
				m.box(Vector3(x+width/2,0.01,z),Vector3(width-0.014,0.02,0.431),_finish(tint,Finish.PLANK))
				x += width
	m.box(Vector3(0,1.66,-3.22),Vector3(9.35,3.32,0.19),_finish(CREAM,Finish.PAPER))
	m.box(Vector3(0,0.562,-3.093),Vector3(9.13,1.12,0.093),_finish(accent,Finish.PANEL))
	for y in [0.09,1.08,3.27]:
		m.box(Vector3(0,y,-3.125),Vector3(9.41,0.124,0.364),WOOD if y!=1.08 else HONEY)
	for side in [-1,1]:
		var x: float = side*4.55
		m.box(Vector3(x,0.389,0),Vector3(0.2,0.778,6.62),_finish(accent,Finish.PANEL))
		m.box(Vector3(x,0.805,0),Vector3(0.234,0.093,6.63),WOOD)
		for z in [-3.08,0.0,3.17]:
			var h := 3.38 if z<0 else 0.912
			m.box(Vector3(x,h/2,z),Vector3(0.291,h,0.31),WALNUT)
			m.box(Vector3(x,h,z),Vector3(0.33,0.093,0.354),HONEY)
		_window(side*2.83,accent)
	m.box(Vector3(0,0.027,2.733),Vector3(1.7,0.028,0.805),_finish(accent,Finish.MAT))
	for i in [-1,1]:
		m.box(Vector3(i*0.711,0.043,2.733),Vector3(0.063,0.014,0.805),HONEY)


func _window(x: float, accent: Color) -> void:
	_place("window",Vector3(x,0,-2.939),accent)


func _seal(tint: Color) -> void:
	_place("seal",Vector3(0,2.139,-3.124),tint)


func _rug(x: float, z: float, size: float, tint: Color) -> void:
	_place("rug",Vector3(x,0,z),tint,Vector3(size,1,size))


func _plant(x: float, z: float) -> void:
	_block(x,z,0.75,0.75)
	_place("plant",Vector3(x,0,z))


func _sofa(x: float, z: float, tint: Color) -> void:
	_block(x,z,2.29,1.018)
	_place("sofa",Vector3(x,0,z),tint)


func _shelves(x: float,z: float) -> void:
	_block(x,z,1.926,0.547)
	_place("shelves",Vector3(x,0,z))


func _globe(x: float,z: float) -> void:
	_block(x,z,0.888,0.888)
	globe = _moving("globe",Vector3(x,0,z))


func _mug(x: float, y: float, z: float, tint: Color) -> void:
	_place("mug",Vector3(x,y,z),tint)


func _hall(furniture: Array[int]) -> void:
	_seal(NAVY)
	_diptych()
	_block(0,-1.64,2.934,2.371)
	_place("desk",Vector3(0,0,-1))
	_mug(0.89,0.921,-1.025,CREAM)
	_place("mayor_seat",Vector3(0,0,-1.856))
	if 0 in furniture:
		_rug(0,0.827,1.484,TEAL)
	if 1 in furniture:
		_sofa(-2.997,1.187,Color("ce444f"))
	if 2 in furniture:
		_shelves(3.282,-2.537)
	if 3 in furniture:
		_plant(-3.221,-1.692)
	if 4 in furniture:
		_globe(3.177,0.486)


func _shop() -> void:
	_seal(ACCENTS.shop)
	_rug(0,0.732,1.416,ACCENTS.shop)
	_plant(3.783,-2.116)
	_block(-2.872,-1.426,2.391,1.084)
	_place("counter",Vector3(-2.872,0,-1.426),ACCENTS.shop,Vector3(2.362/3.0,1.125,1.155))
	_place("register",Vector3(-3.23,1.013,-1.422))
	_bag(-2.282,-1.416,1.013,ROSE)
	_block(1.716,-1.717,2.563,0.733)
	_place("rack",Vector3(1.718,0,-1.72))
	for i in 4:
		_place("garment",Vector3(0.794+i*0.616,0,-1.72),[NAVY,ROSE,TEAL,HONEY][i])
	_block(3.1,0.667,1.193,1.193)
	_place("display",Vector3(3.1,0,0.667),ACCENTS.shop)
	_bag(2.83,0.698,0.506,TEAL)
	_bag(3.342,0.557,0.506,ROSE)
	_plant(-3.576,1.238)


func _bag(x: float, z: float, y: float, tint: Color) -> void:
	_place("bag",Vector3(x,y,z),tint)


func _cafe() -> void:
	_place("menu",Vector3(0,2.039,-3.009))
	_picture(Vector3(0,2.039,-2.881),Vector2(2.472,1.177),Finish.MENU)
	for i in 11:
		_place("awning",Vector3((i-5)*0.312,2.936,-2.775),ROSE if i%2==0 else CREAM)
	_block(0,-1.802,4.817,1.091)
	_place("cafe_bar",Vector3(0,0,-1.802))
	_place("register",Vector3(1.661,0.94,-1.778))
	_place("cake",Vector3(0,0.94,-1.813))
	_place("espresso",Vector3(-1.536,0.94,-1.962))
	for s in [-1,1]:
		_mug(-1.536+s*0.202,0.94,-1.662,CREAM)
		_plant(3.839*s,-2.19)
		var x: float = s*2.686
		_block(x,0.641,1.44,2.693)
		_place("cafe_table",Vector3(x,0,0.646))
		for j in [-1,1]:
			_place("stool",Vector3(x,0,0.643+j))
			_mug(x,0.704,0.64+j*0.321,TEAL)


func _house() -> void:
	_diptych()
	_place("clock",Vector3(0,2.224,-3.117))
	_block(-2.911,-1.149,2.149,2.921)
	_place("bed",Vector3(-2.911,0,-1.149))
	_block(-1.259,-2.016,0.714,0.689)
	_place("nightstand",Vector3(-1.259,0,-2.016))
	_rug(0.502,0.846,1.495,ROSE)
	_sofa(1.918,-1.651,TEAL)
	_plant(3.731,-2.189)
	_plant(-3.605,1.702)
	_block(2.387,0.146,1.434,0.862)
	_place("coffee_table",Vector3(2.387,0,0.146))
	_mug(2.028,0.563,0.111,CREAM)
