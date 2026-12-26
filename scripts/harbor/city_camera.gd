extends RefCounted
## Одна перспективная камера от уровня улицы до всего архипелага.
## span измеряет высоту видимого участка при исходном поле зрения.
## Это позволяет сужать перспективу без скачка масштаба и без смены проекции.
const D = preload("res://scripts/defs.gd")
const MAP := Vector2(D.W,D.H) * D.T * 0.2
const WALK := 6.35
const BUILD := 13.5
const STRATEGY := 16.0
const DISTRICT := 46.0
const NEAREST := 3.8
const NO_ANCHOR := Vector2(-1,-1)
var g
var span := WALK
var heading := 0.0
var _center := Vector3.ZERO
var _anchor := NO_ANCHOR
var _ground := Vector3.ZERO
var _flight := 0.0
var _duration := 0.0
var _origin := Vector3.ZERO
var _departure := 0.0
var _rise := 0.0
var _local_build := 0.0
var _last_seat := Vector3.INF
var _room := WALK
var _last_center := Vector3.ZERO
var _last_heading := 0.0


func _init(stage) -> void:
	g = stage


func limit() -> float:
	var size: Vector2 = g.get_viewport().get_visible_rect().size
	return maxf(MAP.y * 1.48, MAP.x * 1.14 * size.y / maxf(1, size.x))


func level() -> float:
	return clampf(log(span/NEAREST) / log(limit()/NEAREST), 0, 1)


func target_span() -> float:
	if g.overview:
		return clampf(g.altitude, STRATEGY, limit())
	return maxf(BUILD,g.zoom) if g.started and g.planner.active() else g.zoom


func _bound() -> void:
	# На последнем делении весь остров помещается между панелями.
	var extent := Vector2.ONE * (1.0-smoothstep(limit()*0.72,limit(),span))
	var half := MAP*0.5
	var p := Vector2(g.focus.x,g.focus.z).clamp(half-half*extent,half+half*extent)
	g.focus = g.at(p*5.0)


func _on_plane(p: Vector2, height: float) -> Vector3:
	var dir: Vector3 = g.camera.project_ray_normal(p)
	var start: Vector3 = g.camera.project_ray_origin(p)
	if dir.y > -0.15:
		return g.focus
	return start+dir*((height-start.y)/dir.y)


func scroll(factor: float, p := NO_ANCHOR) -> void:
	if g.rooms.active or not is_finite(factor) or factor <= 0 or is_equal_approx(factor,1.0):
		return
	var next := clampf(target_span()*factor,NEAREST,limit())
	_anchor = NO_ANCHOR
	if next >= STRATEGY:
		# Удерживаем именно точку под указателем, в том числе при наклоне.
		if g.overview and p != NO_ANCHOR and _flight <= 0 and span >= STRATEGY:
			_anchor = p
			var i: int = g.project(p)
			_ground = _on_plane(p,g.cell(i).y if i >= 0 else g.focus.y)
		g.altitude = next
		if not g.overview:
			g.world.follow_cat = null
			g.overview = true
			g.zoom = WALK
	else:
		if g.overview:
			back()
		elif g.planner.active():
			if next >= BUILD:
				g.zoom = next
				return
			g.planner.select("hand")
		g.zoom = next


func back() -> void:
	_anchor = NO_ANCHOR
	if _flight > 0:
		g.focus = _center
		_flight = 0
	g.overview = false
	g.world.follow_cat = null
	if g.planner.active():
		g.planner.select("hand")
	g.zoom = WALK


func point_at(wp: Vector2, height: float) -> void:
	_anchor = NO_ANCHOR
	g.world.follow_cat = null
	g.focus = g.at(wp)
	g.altitude = clampf(height,STRATEGY,limit())
	g.overview = true
	_fly(g.focus)


func _fly(target: Vector3) -> void:
	# Мягкая дуга при перелёте между кварталами и возврате к мэру.
	_origin = _center
	_departure = span
	var distance := _center.distance_to(target)
	_duration = 0.38 + 0.52 * smoothstep(0,160,distance)
	_flight = _duration
	_rise = clampf(distance*0.54-maxf(span,target_span())*0.42,0,limit()*0.68)


func pan(delta: Vector3) -> void:
	_anchor = NO_ANCHOR
	if _flight > 0:
		g.focus = _center
		_flight = 0
	g.world.follow_cat = null
	g.focus += delta
	_bound()
	_center = g.focus


func drag(p: Vector2, offset: Vector2) -> void:
	pan(_on_plane(p-offset,g.focus.y)-_on_plane(p,g.focus.y))


func _wall_distance(center: Vector3, dir: Vector3, distance: float, dt: float) -> float:
	var probe := maxf(WALK,distance)
	var limit: float = g.terrain.camera_reach(center,dir,probe)
	var travel := center-_last_center
	var turn := angle_difference(_last_heading,heading)
	_last_center = center
	_last_heading = heading
	if dt <= 0.0 or g.overview or (distance > WALK and span != target_span()):
		_room = limit
		return limit
	# Начинаем приближение перед углом дома. Проверяем, где окажется
	# камера при том же шаге и повороте в ближайшие 0,4 секунды.
	var target := limit
	travel.y = 0
	if travel.length_squared() < 2.25 and (not travel.is_zero_approx() or not is_zero_approx(turn)):
		var velocity := (travel/dt).limit_length(7.0)
		var spin := clampf(turn/dt,-1.7,1.7)
		for t in [0.14,0.28,0.42]:
			var next := dir.rotated(Vector3.UP,t*spin)
			target = minf(target,g.terrain.camera_reach(center+velocity*t,next,probe))
	var speed := 15.0 if target < _room else 9.0
	var eased := lerpf(_room,target,1.0-exp(-12.0*dt))
	_room = minf(limit,move_toward(_room,eased,speed*dt))
	return _room


func frame(dt: float, subject: Vector3, close: float) -> void:
	var cam: Camera3D = g.camera
	var mix := 1.0 if dt == 0 else 1.0-exp(-12.0*dt)
	var building: bool = g.started and g.planner.active() and not g.overview
	_local_build = lerpf(_local_build,1.0 if building else 0.0,mix)
	# Камера едет вместе с вагоном. Сглаживаем только посадку и перепад
	# высоты, чтобы при переменном FPS состав не плавал вперёд-назад.
	if not g.overview and g.world.follow_cat == null and g.mobility.mode == "train" and g.mobility._rail.train != null:
		if _last_seat.distance_squared_to(subject) < 16.0 and dt > 0:
			g.focus.x += subject.x - _last_seat.x
			g.focus.z += subject.z - _last_seat.z
		_last_seat = subject
	else:
		_last_seat = Vector3.INF
	if not g.overview:
		if _anchor != NO_ANCHOR:
			_anchor = NO_ANCHOR
		if _flight <= 0 and g.focus.distance_squared_to(subject) > 16.0*16.0 and dt > 0:
			_fly(subject)
		g.focus = subject if _flight > 0 else g.focus.lerp(subject,mix)
	var desired: float = target_span() if g.overview or building else g.activity.distance()
	if dt == 0:
		_flight = 0
		_anchor = NO_ANCHOR
	if _flight > 0:
		_flight = maxf(0,_flight-dt)
		var t := smoothstep(0,1,1-_flight/_duration)
		_center = _origin.lerp(g.focus,t)
		span = lerpf(_departure,desired,t) + _rise*4*t*(1-t)
	else:
		_center = g.focus
		span = exp(lerpf(log(span),log(desired),mix))
		if absf(span-desired) < 0.001:
			span = desired
	var aerial := smoothstep(7.5,23,span)
	var north := smoothstep(13,36,span)
	var flat := smoothstep(22,112,span)
	heading = lerp_angle(g.yaw,0.0,north)
	var angle := lerpf(lerpf(g.pitch,0.91,_local_build),lerpf(1.16,1.535,flat),aerial)
	var lift := lerpf(lerpf(1.48,0.66,close),0.2,aerial)
	cam.fov = lerpf(52,36,flat)
	var distance := span*tan(deg_to_rad(26.0))/tan(deg_to_rad(cam.fov*0.5))
	cam.near = maxf(0.07,(distance-10)*0.024)
	cam.far = maxf(750,distance*1.35)
	g.env.fog_density = 0.34*(1-smoothstep(12,56,span))
	var center := _center+Vector3.UP*lift
	var dir := Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,heading)
	# У стены поднимаем камеру, сохраняя выбранные игроком zoom и pitch.
	var arm := distance
	var rise := 0.0
	if aerial < 1.0 and _local_build < 0.999:
		arm = minf(distance,_wall_distance(center,dir,distance,dt))
		# В тесном месте при отдалении сначала поднимаемся над крышей.
		var climb := maxf(0.0,distance-maxf(WALK,arm))
		var tight := maxf(0.0,1.0-arm/minf(NEAREST,distance))
		rise = maxf(3.1*tight+climb,(distance-arm)*dir.y)
	else:
		_room = distance
	cam.position = center+dir*arm+Vector3.UP*rise
	if angle < 0.9 and g.started:
		var steps := ceili(arm / 1.1)
		for j in range(1, steps+1):
			var t := float(j) / steps
			var p := center + dir * (arm*t)
			var above: float = g.terrain.height_at(g.pixel(p)) + 0.38
			if above > p.y:
				cam.position.y = maxf(cam.position.y, center.y + (above-center.y) / t)
	cam.look_at(center)
	if g.overview and _flight <= 0:
		if _anchor != NO_ANCHOR:
			g.focus += _ground-_on_plane(_anchor,_ground.y)
			if span == desired:
				_anchor = NO_ANCHOR
		_bound()
		cam.position += g.focus-_center
		_center = g.focus
