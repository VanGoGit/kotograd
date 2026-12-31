extends Node3D
## Проекция персонажей KotoWorld. Не двигает симуляцию и не использует её ГСЧ.
const D = preload("res://scripts/defs.gd")
const Cat = preload("res://scripts/harbor/people_actor.gd")
const Effects = preload("res://scripts/harbor/people_effects.gd")
const Scenes = preload("res://scripts/harbor/people_scenes.gd")
const Activity = preload("res://scripts/harbor/activity.gd")
const T := D.T
const VIEW_RADIUS := 54.0
const TILE_SIZE := T * 0.2
const INTERIOR := ["in","drive","ride"]
const LIFT := ["mirror","binoculars","book","program","flower","cone","cup","tea","juice","water",
	"donut","loaf","slice","taco","burger","roll","popcorn","apple"]

var world
var stage
var winter := false
var cache := {}
var residents := {}
var visitors: Array[Cat] = []
var guest_models := {}
var effects := Effects.new()
var scenes := Scenes.new()
var space := preload("res://scripts/harbor/personal_space.gd").new()
var visible_cats := []
var _seated := []
var _tracked: Cat
var _silhouette := ShaderMaterial.new()


func setup(w, s) -> void:
	world = w
	stage = s
	space.setup(self)
	_silhouette.shader = preload("res://scripts/harbor/people_silhouette.gdshader")
	_silhouette.render_priority = -80
	add_child(effects)
	add_child(scenes)
	effects.setup(w,s)
	scenes.setup(w,s,cache)


func set_winter(on: bool) -> void:
	if winter == on:
		return
	winter = on
	effects.winter = on
	# В большом городе здесь остаются и сотни давно ушедших из кадра котов.
	# Их переоденем при следующем появлении.
	for model: Cat in residents.values():
		if model.visible:
			model.set_winter(on)
	for guest in visitors:
		guest.set_winter(on)
	scenes.set_winter(on)


func actor(c: Dictionary) -> Node3D:
	if c.state in INTERIOR:
		return null
	var model: Cat = residents.get(c.id)
	return model if model and model.visible else null


func _track(cat: Cat) -> void:
	if _tracked != cat:
		if is_instance_valid(_tracked):
			for part in _tracked.find_children("*","MeshInstance3D",true,false):
				part.material_overlay = null
		_tracked = cat
		if cat:
			for part in cat.find_children("*","MeshInstance3D",true,false):
				part.material_overlay = _silhouette
	if cat:
		var camera: Camera3D = stage.camera
		var center := cat.position+Vector3.UP*0.68
		var depth := (camera.position-center).dot(camera.basis.z)
		_silhouette.set_shader_parameter("front",depth-0.64-0.19*absf(camera.basis.z.y))


func pick(screen: Vector2) -> Variant:
	var camera: Camera3D = stage.camera
	var nearest := INF
	var result = null
	var location := Vector3.ZERO
	for hit in visible_cats:
		var cat: Cat = hit[0]
		var point := cat.position+Vector3.UP*0.68
		if camera.is_position_behind(point):
			continue
		var center := camera.unproject_position(point)
		var radius := maxf(10.0,center.distance_to(camera.unproject_position(point+camera.basis.x*0.499)))
		var head := camera.unproject_position(point+Vector3.UP*(1.189 if hit[2] else 0.248))
		var foot := camera.unproject_position(point-Vector3.UP*0.437)
		var dist := screen.distance_to(Geometry2D.get_closest_point_to_segment(screen,head,foot))
		if dist > radius:
			continue
		var score := dist/radius+camera.position.distance_to(point)*0.012
		if score < nearest:
			nearest = score
			result = hit[1]
			location = point
	# Нельзя погладить жителя за стеной, если клик пришёлся по дому.
	var terrain = stage.get("terrain")
	if result != null and terrain:
		var i: int = terrain.pick(screen)
		if i >= 0 and not world.walkable_idx(i):
			var bounds: AABB = terrain.bounds(i)
			if not bounds.has_point(location) and bounds.intersects_segment(camera.position,location) != null:
				return null
	return result


func _wish(c: Dictionary) -> bool:
	return c.get("wish") != null and not (world.ui and world.ui.zen)


func _heading(cat: Cat, point: Vector3, dir: int, walk: bool, delta: float) -> void:
	var v := point-cat.position
	if walk and v.length_squared() > 0.000001 and v.length_squared() < 7:
		cat.heading = atan2(v.x,v.z)
	elif not walk or not cat.visible:
		cat.heading = dir*1.135
	cat.rotation.y = lerp_angle(cat.rotation.y,cat.heading,1.0-exp(-14.0*delta)) if cat.visible else cat.heading
	cat.position = point
	cat.show()


func _resident(c: Dictionary, delta: float, selected: bool) -> void:
	var model: Cat = residents.get(c.id)
	if model:
		space.release(model)
	if c.state in INTERIOR:
		if model:
			model.hide()
		if selected and c.state in ["drive","ride"]:
			var mobility = stage.get("mobility")
			var p = mobility.vehicle_pos(c) if mobility else null
			var anchor: Vector3 = p if p != null else stage.at(world.cats_ai.cat_pos(c))
			if c.state == "drive":
				anchor.y += 0.34  # Сердечко должно быть выше крыши и мигалок.
			effects.mark(c,anchor,true,false)
		return
	var terrain = stage.get("terrain")
	var spot: int = world.cats_ai.spot(c) if terrain else -1
	var kind: String = world.cats_ai.spot_kind(spot) if spot >= 0 else ""
	var side: int = world.cats_ai.seat_side(c,_seated) if kind == "bench" else 0
	var p: Vector3 = Activity.anchor(terrain,spot,kind,side) if spot >= 0 else stage.at(world.cats_ai.cat_pos(c))
	var dist := p.distance_squared_to(stage.focus)
	var follow := is_same(world.follow_cat,c)
	if not selected and not follow and (dist > VIEW_RADIUS*VIEW_RADIUS or not stage.camera.is_position_in_frustum(p+Vector3.UP*0.64)):
		if model:
			model.hide()
		return
	if not model:
		model = Cat.new()
		model.hide()
		add_child(model)
		residents[c.id] = model
	if not model.visible:
		model.set_winter(winter)
	model.wear(cache,c.color,world.cats_ai.outfit_key(c),c.get("sex") == "female")
	if kind == "bench" and _approach_seat(model,c,p,spot,delta):
		p = model.position
		effects.shade(p)
	elif spot >= 0:
		var yaw := Activity.facing(terrain,spot,kind,side)
		if not model.visible or model.position.distance_squared_to(p) > 16:
			model.position = p
			model.rotation.y = yaw
			model.clock = c.anim-0.4
		model.show()
		model.use_furniture(kind,p,yaw,clampf(c.anim-model.clock,0,0.4),c.pet>0.0)
		p = model.position
		space.reserve(p)
		effects.furniture(model)
	else:
		var motion := Vector2.ZERO
		if c.state == "walk" and c.pi < c.path.size():
			motion = Vector2(c.path[c.pi])-Vector2(c.x,c.y)
		p = space.place(model,p,motion,delta,c.id)
		_walker(model,c,p,delta)
		effects.shade(p)
	var wish: bool = _wish(c) and dist < 27*27 and (spot < 0 or spot != stage.activity.camera_spot())
	effects.mark(c,p,selected,wish)
	visible_cats.append([model,c,wish])


func _approach_seat(model: Cat, c: Dictionary, seat: Vector3, spot: int, delta: float) -> bool:
	if not model.visible or model.resting != "":
		return false
	# Сначала выйти к своему краю лавочки, потом запрыгнуть на него.
	# Прямой подход к дальнему месту прошёл бы сквозь сидящего соседа.
	var front := seat+Vector3.BACK.rotated(Vector3.UP,stage.terrain.rotation_at(spot))*0.56
	var gap := Vector2(front.x-model.position.x,front.z-model.position.z)
	if gap.length_squared() < 0.0025 or not stage.walkable(front):
		return false
	var point := space.place(model,front,Vector2.ZERO,delta,c.id)
	_heading(model,point,c.dir,true,delta)
	model.pose(c.anim,true)
	return true


func _walker(model: Cat, c: Dictionary, p: Vector3, delta: float) -> void:
	var sit: bool = c.has("seat") and c.state == "idle" and not stage.get("terrain")
	var walk: bool = c.state == "walk"
	var before := model.position
	var rising := model.resting != "" and model.visible and before.distance_squared_to(p) < 10
	_heading(model,p,c.dir,walk,delta)
	if rising:
		model.stand()
		model.step_off(before)
	var prop: String = c.get("prop","") if walk or c.state == "idle" else ""
	model.carry(prop)
	var lift := prop in LIFT and fposmod(c.anim+c.id*0.7,3.2)<0.8
	if prop == "camera":
		lift = c.prop_left < 2.6 and c.prop_left > 0.8
	model.pose(c.anim,walk,sit,c.state == "sleep",false,c.pet>0.0,lift)


func _visitors(delta: float) -> void:
	var event = world.events.active
	var dance: bool = event != null and event.kind in ["game","beach"]
	var index := 0
	var previous := guest_models
	guest_models = {}
	for id in world.events.visitors.size():
		var v: Dictionary = world.events.visitors[id]
		var p: Vector3 = stage.at(Vector2(v.x*T+8,v.y*T+14))
		if p.distance_squared_to(stage.focus) > 46*46 or not stage.camera.is_position_in_frustum(p+Vector3.UP*0.64):
			continue
		if index >= visitors.size():
			var guest := Cat.new()
			guest.set_winter(winter)
			guest.hide()
			add_child(guest)
			visitors.append(guest)
		var model := visitors[index]
		space.release(model)
		if previous.get(id) != model:
			model.hide()
		guest_models[id] = model
		index += 1
		model.wear(cache,v.color,v.outfit)
		var motion := Vector2(v.nx-v.x,v.ny-v.y) if v.walking else Vector2.ZERO
		p = space.place(model,p,motion,delta,-1-id)
		_heading(model,p,v.dir,v.walking,delta)
		model.scale = Vector3.ONE*Cat.SIZE*maxf(0.01,smoothstep(0.0,1.0,v.fade))
		model.pose(v.anim,v.walking,false,false,dance and not v.walking)
		effects.shade(p,model.scale.x/Cat.SIZE)
	for i in range(index,visitors.size()):
		visitors[i].hide()


func sync(delta: float) -> void:
	effects.begin()
	var mayor = stage.get("mayor")
	var mobility = stage.get("mobility")
	var rooms = stage.get("rooms")
	if mayor and mayor.visible and (not mobility or mobility.mode == "") and (not rooms or not rooms.active):
		var jump: float = stage.get("jump") if stage.get("jump") != null else 0.0
		if mayor.resting != "":
			effects.furniture(mayor)
		else:
			effects.shade(mayor.position-Vector3.UP*jump,1.0/(1.0+jump*0.45))
	scenes.sync(delta)
	space.begin()
	visible_cats.clear()
	var missing := residents.duplicate()
	var target = world.info_target.get("cat") if world.info_target != null else null
	var focus := Vector2(stage.focus.x,stage.focus.z)/TILE_SIZE-Vector2(0.5,0.5)
	# Оставляем запас на тротуар и мебель. Точную высоту, место на
	# скамье и попадание в кадр проверяем только у ближайших прохожих.
	const RANGE := VIEW_RADIUS/TILE_SIZE+2.0
	# Сначала занимаем кресла и лавочки, затем расставляем отдыхающих.
	# Прохожие и гости уступают им дорогу, не меняя маршруты симуляции.
	var arriving := []
	var resting := []
	_seated.clear()
	var idle := []
	var walkers := []
	for c: Dictionary in world.cats:
		missing.erase(c.id)
		if c.has("seat"):
			_seated.append(c)
		if not is_same(target,c) and (c.state in INTERIOR or (
				not is_same(world.follow_cat,c) and Vector2(c.x,c.y).distance_squared_to(focus) > RANGE*RANGE)):
			var model: Cat = residents.get(c.id)
			if model and model.visible:
				space.release(model)
				model.hide()
			continue
		if c.state == "walk":
			walkers.append(c)
		elif c.has("seat") and residents.has(c.id) and residents[c.id].visible and residents[c.id].resting == "":
			arriving.append(c)
		elif c.state not in INTERIOR and not c.has("resting") and not c.has("seat"):
			idle.append(c)
		else:
			resting.append(c)
	for c in resting:
		_resident(c,delta,is_same(target,c))
	for c in arriving:
		_resident(c,delta,is_same(target,c))
	for c in idle:
		_resident(c,delta,is_same(target,c))
	for c in walkers:
		_resident(c,delta,is_same(target,c))
	for id in missing:
		missing[id].free()
		residents.erase(id)
	_visitors(delta)
	var tracked = actor(world.follow_cat) if world.follow_cat != null else mayor
	_track(tracked if visible and not stage.overview and (not mobility or mobility.mode == "") else null)
	effects.finish()
