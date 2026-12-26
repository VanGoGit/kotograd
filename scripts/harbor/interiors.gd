extends Node3D
## Один интерьер за раз. Наряды и обстановка сохраняются независимо от сцены.
const Cat = preload("res://scripts/harbor/people_actor.gd")
const Room = preload("res://scripts/harbor/room_model.gd")
const Catalog = preload("res://scripts/harbor/building_types.gd")
const OUTFITS := Cat.OUTFITS
const CLOTH_PRICES := [0,30,40,45,65]
const FURNITURE_PRICES := [20,55,35,15,40]
const FURNITURE := ["Ковёр", "Диван", "Стеллаж", "Фикус", "Глобус"]
const ORIGIN := Vector3(512,0,0)
const STEP := 0.2
const ENTRY := Vector3(0,0.043,1.43)

var active := false
var kind := ""
var outside_position := Vector3.ZERO
var outside_yaw := 0.0
var outfit := 0
var furniture: Array[int] = []

var _mayor: Node3D
var _camera: Camera3D
var _scene: Node3D
var _grid := AStarGrid2D.new()
var _path: Array[Vector2i] = []


func setup(game) -> void:
	_mayor = game.mayor
	_camera = game.camera
	_grid.region = Rect2i(-20,-13,41,27)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()


func layout(building: String) -> String:
	return Catalog.room(building)


func _create_room() -> Room:
	return Room.new()


func enter(building: String) -> void:
	if active or layout(building).is_empty():
		return
	kind = building
	outside_position = _mayor.position
	outside_yaw = _mayor.rotation.y
	active = true
	_mayor.position = ORIGIN+ENTRY
	_mayor.rotation.y = 0
	_build()
	position_camera()


func leave() -> void:
	if not active:
		return
	active = false
	kind = ""
	_path.clear()
	_scene.queue_free()
	_scene = null
	_mayor.position = outside_position
	_mayor.rotation.y = outside_yaw


func set_outfit(index: int) -> void:
	if index<0 or index>=OUTFITS.size():
		return
	if outfit!=index:
		outfit = index
		_mayor.set_outfit(index)
	if active:
		_mayor.rotation.y = 0


func furnish(index: int) -> void:
	if index<0 or index>=FURNITURE.size() or index in furniture:
		return
	furniture.append(index)
	if kind=="hall":
		_build()


func _build() -> void:
	if _scene!=null:
		_scene.queue_free()
	_scene = Node3D.new()
	add_child(_scene)
	_scene.position = ORIGIN
	var room := _create_room()
	room.build(_scene,layout(kind),furniture)
	_path.clear()
	_navigate(room)
	# Не оставляем мэра внутри только что купленной мебели.
	if not _walkable(_mayor.position):
		_mayor.position = ORIGIN+ENTRY


func _navigate(room: Room) -> void:
	set_blocks(_grid,room.obstacles)


static func set_blocks(grid: AStarGrid2D, obstacles: Array[Rect2]) -> void:
	grid.fill_solid_region(grid.region,false)
	for obstacle in obstacles:
		var padded := obstacle.grow(0.26)
		var lower := Vector2i((padded.position/STEP).ceil())
		var upper := Vector2i((padded.end/STEP).floor())
		grid.fill_solid_region(Rect2i(lower,upper-lower+Vector2i.ONE).intersection(grid.region),true)


func position_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x/maxf(1,size.y)
	var focus := ORIGIN+Vector3(0,1.0,0.19)
	var distance := maxf(9.8,2.1+10.5/aspect)
	_camera.position = focus+Vector3(0,sin(0.56),cos(0.56))*distance
	_camera.look_at(focus)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi((at.x-ORIGIN.x)/STEP),roundi((at.z-ORIGIN.z)/STEP))


func _walkable(at: Vector3) -> bool:
	var cell := _cell(at)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func target_at(screen: Vector2) -> void:
	var hit = Plane(Vector3.UP,ENTRY.y).intersects_ray(
		_camera.project_ray_origin(screen),_camera.project_ray_normal(screen))
	if hit==null or not _grid.is_in_boundsv(_cell(hit)):
		return
	# Щелчок по столу ведёт к доступному месту возле него.
	_path = _grid.get_id_path(_cell(_mayor.position),_cell(hit),true)


func move(direction: Vector3, delta: float) -> void:
	var old := _mayor.position
	var length := delta*3.35
	if direction.length_squared()>0.0:
		_path.clear()
		var shift := direction.normalized()*length
		for component in [Vector3(shift.x,0,0),Vector3(0,0,shift.z)]:
			if _walkable(_mayor.position+component):
				_mayor.position += component
	else:
		while not _path.is_empty() and length>0.0:
			var p := _path[0]
			var target := ORIGIN+Vector3(p.x*STEP,ENTRY.y,p.y*STEP)
			var before := _mayor.position
			_mayor.position = before.move_toward(target,length)
			length -= before.distance_to(target)
			if _mayor.position==target:
				_path.pop_front()
	var v := _mayor.position-old
	if not v.is_zero_approx():
		_mayor.rotation.y = lerp_angle(_mayor.rotation.y,atan2(v.x,v.z),1-exp(-delta*15))
	_mayor.animate(delta,v.length()/maxf(0.001,delta))
