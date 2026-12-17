extends Node3D
## Управляемые поездки, кольцевая линия автобуса и морская прогулка.
const Vehicle = preload("res://scripts/island/vehicle_models.gd")
const Land = preload("res://scripts/island/land.gd")
const Town = preload("res://scripts/island/town.gd")
const Routes = preload("res://scripts/island/service_routes.gd")
const HINTS := {
	"car": "Авто · WASD или стрелки",
	"bike": "Велосипед · WASD или стрелки",
	"bus": "Автобус № 1 · кольцевая",
	"boat": "Прогулка вокруг острова"
}
const CRUISE_RADIUS := Land.RADII.x+8.0
const RING := Land.RING
const CORNERS := [
	Vector3(7,0,1), Vector3(-7,0,1), Vector3(-7,0,-12), Vector3(-15,0,-12),
	Vector3(-15,0,12),
	# Две полосы проспекта связывают центральные кварталы с внешним кольцом.
	Vector3(-0.75,0,12), Vector3(-0.75,0,RING.y),
	Vector3(-RING.x,0,RING.y), Vector3(-RING.x,0,-RING.y),
	Vector3(RING.x,0,-RING.y), Vector3(RING.x,0,RING.y),
	Vector3(0.75,0,RING.y), Vector3(0.75,0,12),
	Vector3(15,0,12), Vector3(15,0,-12), Vector3(7,0,-12)
]

var mode := ""
var routes := Routes.new()
var game
var _driver: Vehicle
var _bus: Vehicle
var _boat: Vehicle
var _traffic: Array[Vehicle] = []
var _distances := PackedFloat32Array()
var _street := Curve3D.new()
var _clock := 0.0
var _speed := 0.0
var _heading := 0.0
var _angle := 0.0


func setup(world) -> void:
	game = world
	routes.town = game.town
	add_child(routes)
	_boat = _model("boat",Color("218ec9"))
	_cruise()
	if game.town.blank:
		return
	# Дуги на поворотах, общая шкала в метрах для колёс и интервалов движения.
	_street.bake_interval = 0.09
	for i in CORNERS.size():
		var corner: Vector3 = CORNERS[i]
		var incoming: Vector3 = (corner-CORNERS[i-1]).normalized()
		var outgoing: Vector3 = (CORNERS[(i+1)%CORNERS.size()]-corner).normalized()
		_street.add_point(corner-incoming*0.81,Vector3.ZERO,incoming*0.45)
		_street.add_point(corner+outgoing*0.81,-outgoing*0.45)
	_street.add_point(_street.get_point_position(0))
	_bus = _model("bus",Color("ffad30"))
	_traffic = [
		_model("car",Color("ed5447"),"white"),
		_model("bike",Color("fcaf33"),"gray"),
		_bus,
		_model("car",Color("68c5c2"),"ginger"),
		_model("bike",Color("b273ff"),"siamese"),
		_model("car",Color("ffb64f"),"gray"),
		_model("car",Color("4b95d1"),"white"),
		_model("car",Color("ab82d2"),"siamese")
	]
	for i in _traffic.size():
		_distances.append(1.0+i*_street.get_baked_length()/_traffic.size())
		_on_street(i)


func _model(type: String, paint: Color, coat := "") -> Vehicle:
	var model := Vehicle.new()
	add_child(model)
	model.build(type,paint,coat)
	return model


func can_exit() -> bool:
	return not mode.is_empty()


func connected(a: Dictionary,b: Dictionary) -> bool:
	return routes.connected(a,b)


func safe_position() -> Vector3:
	# Файл города всегда хранит координаты пешехода, даже посреди морской прогулки.
	var p: Vector3 = game.mayor.position
	if mode=="boat":
		p = Town.point(Vector2i(0,Land.PIER_END-1))
	if not game.town.can_move(p):
		p = Town.point(Town.cell(p))
	if not game.town.can_move(p):
		p = Town.point(Vector2i(0,5))
	p.y = game.town.ground_height(p)
	return p


func toggle(kind: String) -> String:
	if kind=="bus" and not _bus:
		return "На этом острове нет автобусного маршрута"
	if not kind.is_empty() and not HINTS.has(kind):
		return "Выберите транспорт"
	if not mode.is_empty():
		var leave := kind==mode or kind.is_empty()
		_dismount()
		if leave:
			return "Снова пешком"
	if kind.is_empty():
		return ""
	_heading = game.mayor.rotation.y
	_speed = 0
	if kind=="car" or kind=="bike":
		var site := _parking_spot(kind)
		if not site.is_finite():
			return "Выйдите на свободный участок"
		_driver = _model(kind,Color("2b9ccc") if kind=="car" else Color("ef4e3c"))
		_driver.position = site
		_driver.rotation.y = _heading
	elif kind=="bus":
		_driver = _bus
	else:
		# У правого борта пирса. Подход с торца остаётся свободен для парома.
		_angle = 0.045
		_cruise()
		_driver = _boat
	mode = kind
	_seat_mayor()
	return HINTS[kind]


func _dismount() -> void:
	var dismount := safe_position()
	if mode in ["bike","car"]:
		_driver.queue_free()
	elif mode=="bus":
		# Высадка у обочины, а не внутри едущего автобуса.
		for side in [1,-1]:
			var p: Vector3 = dismount+_bus.basis.x*side*1.07
			if game.town.can_move(p):
				dismount = p
				break
		dismount.y = game.town.ground_height(dismount)
	game.mayor.position = dismount
	game.mayor.tail.show()
	game.mayor.animate(0,0)
	mode = ""
	_driver = null


func _parking_spot(kind: String) -> Vector3:
	var origin: Vector3 = game.mayor.position
	for radius in [0.0,0.65,1.3,1.95]:
		for i in (1 if radius==0 else 8):
			var p: Vector3 = origin+Vector3.BACK.rotated(Vector3.UP,i*TAU/8)*radius
			p.y = game.town.ground_height(p)
			if _clear(p,_heading,kind):
				return p
	return Vector3.INF


func _clear(p: Vector3, yaw: float, kind: String) -> bool:
	# can_move уже учитывает радиус пешехода. Проверяем ещё края обоих бамперов.
	if not game.town.can_move(p):
		return false
	var along := Vector3.BACK.rotated(Vector3.UP,yaw)
	var width := along.cross(Vector3.UP)*0.209 if kind=="car" else Vector3.ZERO
	var end := along*(0.531 if kind=="car" else 0.308)
	for corner in [p+end+width,p-end+width,p+end-width,p-end-width]:
		if not game.town.can_move(corner):
			return false
		if absf(game.town.ground_height(corner)-p.y)>0.26:
			return false
	for vehicle in _traffic:
		if _approaching(p,vehicle.position,1.56 if vehicle==_bus else 1.25):
			return false
	for train in routes.trains:
		if _approaching(p,train.model.position,1.34):
			return false
	for cat in game.cats:
		if _approaching(p,cat.position,1.047 if kind=="car" else 0.77):
			return false
	return true


func _approaching(p: Vector3, obstacle: Vector3, radius: float) -> bool:
	# Если пешеход подошёл сам, разрешаем отъехать от него.
	var d := p.distance_squared_to(obstacle)
	return d<radius*radius and (_driver==null or d<_driver.position.distance_squared_to(obstacle))


func drive(direction: Vector3, delta: float) -> void:
	if mode not in ["car","bike"]:
		return
	direction.y = 0.0
	var p := _driver.position
	var road: bool = game.town.is_road(Town.cell(p))
	var top := 10.1 if mode=="car" else 6.85
	if not road:
		top *= 0.71
	var demand := 0.0
	var reverse := false
	if not direction.is_zero_approx():
		var desired := atan2(direction.x,direction.z)
		var heading := rotate_toward(_heading,desired,delta*8.4)
		if _clear(p,heading,mode):
			_heading = heading
		elif cos(desired-_heading)<-0.5:
			# В тесном месте сначала сдаём назад, затем разворачиваем машину.
			reverse = true
		demand = top*0.42 if reverse else top*maxf(0,cos(desired-_heading))
	_speed = move_toward(_speed,demand,(17.5 if demand>_speed else 29.0)*delta)
	# Не перескакиваем через ограды при редких кадрах веб-версии.
	var remaining := _speed*delta
	var forward := (Vector3.FORWARD if reverse else Vector3.BACK).rotated(Vector3.UP,_heading)
	while remaining>0:
		var step := minf(remaining,0.185)
		var next := p+forward*step
		next.y = game.town.ground_height(next)
		if not _clear(next,_heading,mode):
			_speed = 0
			break
		p = next
		remaining -= step
	_driver.roll(_driver.position.distance_to(p)*(-1 if reverse else 1))
	_driver.position = p
	_driver.rotation.y = _heading
	_seat_mayor()


func _seat_mayor() -> void:
	game.mayor.position = _driver.transform*_driver.seat
	game.mayor.rotation.y = _driver.rotation.y
	_driver.pose(game.mayor)


func _on_street(i: int) -> void:
	var d := _distances[i]
	var p := _street.sample_baked(d)
	var next := _street.sample_baked(fposmod(d+0.12,_street.get_baked_length()))
	var vehicle := _traffic[i]
	p.y = game.town.ground_height(p)
	vehicle.position = p
	vehicle.rotation.y = atan2(next.x-p.x,next.z-p.z)


func _cruise() -> void:
	# У причала увеличиваем радиус дуги, чтобы оставить проход для катера.
	var x := sin(_angle)
	var z := cos(_angle)
	var extra := 1.5*smoothstep(0.94,1,z)
	_boat.position = Vector3(CRUISE_RADIUS*x,-0.501+sin(_clock*2.44)*0.034,Land.PIER_END*z+extra)
	_boat.rotation = Vector3(0.026*sin(_clock*2.31),atan2(CRUISE_RADIUS*z,-Land.PIER_END*x),0.052*sin(_clock*2.97))


func tick(delta: float) -> void:
	_clock += delta
	routes.tick(delta)
	var length := _street.get_baked_length() if not _traffic.is_empty() else 0.0
	for i in _traffic.size():
		var vehicle := _traffic[i]
		var gap := fposmod(_distances[(i+1)%_traffic.size()]-_distances[i],length)
		var step := clampf(gap-2.37,0,3.8*delta)
		for train in routes.trains:
			var approaching := vehicle.to_local(train.model.position)
			if approaching.z>0 and approaching.z<2.1 and absf(approaching.x)<1.9:
				step = 0
				break
		# Транспорт пропускает мэра, включая его машину и велосипед.
		if mode not in ["bus","boat"]:
			var relative: Vector3 = vehicle.to_local(game.mayor.position)
			var space := 1.52 if mode.is_empty() else 2.26
			if relative.z>0 and relative.z<space and absf(relative.x)<0.89:
				step = 0
		for cat in game.cats:
			if cat.position.distance_squared_to(vehicle.position)>4.4:
				continue
			var walker: Vector3 = vehicle.to_local(cat.position)
			if walker.z>0 and absf(walker.x)<0.736:
				step = minf(step,0.65*delta)
				break
		_distances[i] = fposmod(_distances[i]+step,length)
		vehicle.roll(step)
		_on_street(i)
	var ferry = game.city.ferry if "city" in game and game.city else null
	var occupied: bool = ferry!=null and ferry.visible and ferry.position.z<Land.PIER_END+6
	if not (occupied and _angle>TAU-0.075 and _angle<TAU-0.049):
		_angle = fposmod(_angle+delta*(0.153 if mode=="boat" else 0.075),TAU)
	_cruise()
	if not mode.is_empty():
		_seat_mayor()
