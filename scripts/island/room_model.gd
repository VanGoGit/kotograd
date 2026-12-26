extends RefCounted
## Стены и статичная мебель комнаты объединяются в один меш с цветом вершин.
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
enum Finish { PAPER = 1, GRAIN, QUILT, TILE, PANEL, LIGHTHOUSE, MENU, REEF, CAPTAIN, BOAT, PLANK, MAT, SEA, GLASS }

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


# В набережной эта метка объединяет предмет, реквизит и места для занятий.
func _piece(_key := "", _x := 0.0, _z := 0.0) -> void:
	pass


func _moving(key: String, pos: Vector3, tint := Color.TRANSPARENT) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _model(key,tint,Color.TRANSPARENT)
	piece.position = pos
	piece.material_override = _material
	_root.add_child(piece)
	return piece


func _assemble() -> void:
	# Сохраняем индексы Blender. Все неподвижные детали комнаты рисуются вместе.
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var normal_data := PackedVector3Array()
	var indices := PackedInt32Array()
	for item in _furniture:
		var mesh: Mesh = item[0]
		var pose: Transform3D = item[1]
		var source := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var faces: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		var base := vertices.size()
		for i in faces.size():
			faces[i] += base
		indices.append_array(faces)
		if pose.basis != Basis.IDENTITY:
			var normal_basis := pose.basis.inverse().transposed()
			for i in normals.size():
				normals[i] = (normal_basis*normals[i]).normalized()
		vertices.append_array(pose*points)
		normal_data.append_array(normals)
		colors.append_array(source[Mesh.ARRAY_COLOR])
	_furniture.clear()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normal_data
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var room := MeshInstance3D.new()
	room.name = "Interior"
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	room.mesh = surface
	room.material_override = _material
	_root.add_child(room)


func _picture(center: Vector3, size: Vector2, style: Finish) -> void:
	_place("print_"+str(style),center,Color.TRANSPARENT,Vector3(size.x,size.y,1))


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
	var backdrop := _moving("backdrop",Vector3(0,-0.55,0))
	backdrop.scale = Vector3(500,1,500)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backdrop.material_override = mat
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	_place("shell",Vector3.ZERO,accent)
	_place("ceramic" if kind == "cafe" else "parquet",Vector3.ZERO)
	for side in [-1,1]:
		_window(side*2.83,accent)


func _window(x: float, accent: Color) -> void:
	_place("window",Vector3(x,0,-2.939),accent)


func _seal(tint: Color) -> void:
	_place("seal",Vector3(0,2.139,-3.124),tint)


func _rug(x: float, z: float, size: float, tint: Color) -> void:
	_piece("rug",x,z)
	_place("rug",Vector3(x,0,z),tint,Vector3(size,1,size))


func _plant(x: float, z: float) -> void:
	_piece("plant",x,z)
	_block(x,z,0.75,0.75)
	_place("plant",Vector3(x,0,z))


func _sofa(x: float, z: float, tint: Color) -> void:
	_piece("sofa",x,z)
	_block(x,z,2.29,1.018)
	_place("sofa",Vector3(x,0,z),tint)


func _shelves(x: float,z: float, height := 1.0) -> void:
	_piece("shelves",x,z)
	_block(x,z,1.926,0.547)
	_place("shelves",Vector3(x,0,z),Color.TRANSPARENT,Vector3(1,height,1))


func _globe(x: float,z: float) -> void:
	_piece("globe",x,z)
	_block(x,z,0.888,0.888)
	globe = _moving("globe",Vector3(x,0,z))


func _mug(x: float, y: float, z: float, tint: Color) -> void:
	_place("mug",Vector3(x,y,z),tint)


func _hall(furniture: Array[int]) -> void:
	_seal(NAVY)
	_diptych()
	_piece("desk",0,-1.34)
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
	_piece("checkout",-2.872,-1.426)
	_block(-2.872,-1.426,2.391,1.084)
	_place("counter",Vector3(-2.872,0,-1.426),ACCENTS.shop,Vector3(2.362/3.0,1.125,1.155))
	_place("register",Vector3(-3.23,1.013,-1.422))
	_bag(-2.282,-1.416,1.013,ROSE)
	_piece("rack",1.716,-1.717)
	_block(1.716,-1.717,2.563,0.733)
	_place("rack",Vector3(1.718,0,-1.72))
	for i in 4:
		_place("garment",Vector3(0.794+i*0.616,0,-1.72),[NAVY,ROSE,TEAL,HONEY][i])
	_piece("display",3.1,0.667)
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
	_piece("bar",0,-1.802)
	_block(0,-1.802,4.817,1.091)
	_place("cafe_bar",Vector3(0,0,-1.802))
	_place("register",Vector3(1.661,0.94,-1.778))
	_place("cake",Vector3(0,0.94,-1.813))
	_place("espresso",Vector3(-1.536,0.94,-1.962))
	for s in [-1,1]:
		_mug(-1.536+s*0.202,0.94,-1.662,CREAM)
	for s in [-1,1]:
		_plant(3.839*s,-2.19)
		var x: float = s*2.686
		_piece("cafe_table",x,0.643)
		_block(x,0.641,1.44,2.693)
		_place("cafe_table",Vector3(x,0,0.646))
		for j in [-1,1]:
			_place("stool",Vector3(x,0,0.643+j))
			_mug(x,0.704,0.64+j*0.321,TEAL)


func _house() -> void:
	_diptych()
	_place("clock",Vector3(0,2.224,-3.117))
	_piece("bed",-2.911,-1.149)
	_block(-2.911,-1.149,2.149,2.921)
	_place("bed",Vector3(-2.911,0,-1.149))
	_piece("nightstand",-1.259,-2.016)
	_block(-1.259,-2.016,0.714,0.689)
	_place("nightstand",Vector3(-1.259,0,-2.016))
	_rug(0.502,0.846,1.495,ROSE)
	_sofa(1.918,-1.651,TEAL)
	_plant(3.731,-2.189)
	_plant(-3.605,1.702)
	_piece("coffee_table",2.387,0.146)
	_block(2.387,0.146,1.434,0.862)
	_place("coffee_table",Vector3(2.387,0,0.146))
	_mug(2.028,0.563,0.111,CREAM)
