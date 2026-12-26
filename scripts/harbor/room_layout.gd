extends "res://scripts/island/room_model.gd"
## Kept separate from the activity recipes so the older island can use exactly
## the same Blender models without an editor or per-building state.
const Plan = preload("res://scripts/harbor/room_plan.gd")
var spots: Array[Dictionary] = []
var plan := Plan.new()
var purchase := ""


func _piece(key := "", x := 0.0, z := 0.0) -> void:
	plan.start(key,x,z)


func _block(x: float, z: float, w: float, d: float) -> void:
	super(x,z,w,d)
	plan.block()


func _model(key: String, tint: Color, light: Color) -> Mesh:
	var item := plan.current
	if key == "shell" and plan.wall:
		return Studio.recolor("room_shell",{"009086":tint,"52bca5":tint.lightened(0.24),"fff3d4":Plan.PAPER[plan.wall]})
	if key == "parquet" and plan.floor_id:
		var tone: Color = Plan.FLOOR[plan.floor_id]
		return Studio.recolor("room_parquet",{"cd784c":tone.darkened(0.14),"e49b63":tone,"ecab71":tone.lightened(0.14),
			"d98352":tone.darkened(0.08),"e8965c":tone.lightened(0.04),"e99f69":tone.lightened(0.09),
			"f8bf82":tone.lightened(0.28),"b76239":tone.darkened(0.24)})
	if key == "ceramic" and plan.floor_id:
		var tile: Color = Plan.FLOOR[plan.floor_id]
		return Studio.recolor("room_ceramic",{"249990":tile.darkened(0.25),"70c9b0":tile,
			"9bdec5":tile.lightened(0.25),"238981":tile.darkened(0.36)})
	if not item or not item.color:
		return super(key,tint,light)
	var c: Color = Plan.PAINT[item.color]
	var pal := {"009086":c,"52bca5":c.lightened(0.24)}
	match key:
		"bed","cinema_seat","stool":
			pal = {"ee5c55":c,"fb775d":c.lightened(0.23)}
		"coffee_table","cafe_table","nightstand","globe","shelves","crate":
			pal = {"b76239":c,"753e32":c.darkened(0.34),"d98649":c.lightened(0.16)}
		"plant": pal = {"d77045":c}
		"desk","mayor_seat","cafe_bar": pal = {"12847d":c,"46ad95":c.lightened(0.21),"b76239":c.darkened(0.12)}
		"speaker","camera","aquarium": pal = {"273858":c,"6b5199":c.darkened(0.21)}
		"washer","telescope","cooler": pal = {"fff3d4":c,"12847d":c.darkened(0.17)}
		"rack": pal = {"ffbe42":c}
		"garment": pal = {"009086":tint.lerp(c,0.65),"52bca5":c.lightened(0.25)}
		"mug","apple","medicine","perfume","fish","stick","fader":
			return super(key,tint,light)
	return Studio.recolor("room_"+key,pal)


func _place(key: String, pos: Vector3, tint := Color.TRANSPARENT, stretch := Vector3.ONE, light := Color.TRANSPARENT) -> void:
	super(key,pos,tint,stretch,light)
	_track()


func _track() -> void:
	if plan.current:
		var part: Array = _furniture.back()
		plan.current.add_bounds(part[1]*part[0].get_aabb())
		part.append(plan.current)


func _moving(key: String, pos: Vector3, tint := Color.TRANSPARENT) -> MeshInstance3D:
	var part := super(key,pos,tint)
	if plan.current:
		plan.current.attached.append(part)
		plan.current.add_bounds(part.transform*part.mesh.get_aabb())
	return part


func _assemble() -> void:
	_piece()
	plan.prepare(obstacles,spots,purchase)
	for item: Plan.Piece in plan.pieces.values():
		if plan.editing or not item.attached.is_empty():
			item.node = Node3D.new()
			item.node.name = item.id
			_root.add_child(item.node)
			item.node.transform = item.pose()
			for child in item.attached:
				child.reparent(item.node,false)
	# Separate meshes only while dragging. Walking uses the usual single batch.
	var batch: Array[Array] = []
	for part in _furniture:
		if part.size() == 2:
			batch.append(part)
			continue
		var item: Plan.Piece = part[2]
		if not plan.pieces.has(item.id):
			continue
		if plan.editing:
			var model := MeshInstance3D.new()
			model.mesh = part[0]
			model.transform = part[1]
			model.material_override = _material
			item.node.add_child(model)
		else:
			batch.append([part[0],item.pose()*part[1]])
	_furniture = batch
	super()


func _shell(kind: String, accent: Color) -> void:
	_material.set_shader_parameter("room_scale",plan.scale)
	if plan.wall:
		accent = Plan.PAINT[plan.wall]
		_material.set_shader_parameter("accent",accent)
	var stretch := Vector3(plan.scale.x,1,plan.scale.y)
	_place("shell",Vector3.ZERO,accent,stretch)
	var tile := kind in ["cafe","kitchen","bath","wc"] if not plan.floor_id else plan.floor_id in [3,4,5,6]
	_place("ceramic" if tile else "parquet",Vector3.ZERO,Color.TRANSPARENT,stretch)
	if plan.scale == Vector2.ONE:
		for side in [-1,1]:
			_window(side*2.83,accent)
