extends Node3D
## Проекция персонажей KotoWorld. Не двигает симуляцию и не использует её ГСЧ.
const D = preload("res://scripts/defs.gd")
const Cat = preload("res://scripts/harbor/people_actor.gd")
const Effects = preload("res://scripts/harbor/people_effects.gd")
const Scenes = preload("res://scripts/harbor/people_scenes.gd")
const Activity = preload("res://scripts/harbor/activity.gd")
const T := D.T
const INTERIOR := ["in","drive","ride"]
const LIFT := ["mirror","binoculars","book","program","flower","cone","cup","tea","juice","water",
	"donut","loaf","slice","taco","burger","roll","popcorn","apple"]

var world
var stage
var cache := {}
var residents := {}
var visitors: Array[Cat] = []
var guest_models := {}
var effects := Effects.new()
var scenes := Scenes.new()
var space := preload("res://scripts/harbor/personal_space.gd").new()
var visible_cats := []


func setup(w, s) -> void:
	world = w
	stage = s
	space.setup(self)
	add_child(effects)
	add_child(scenes)
	effects.setup(w,s)
	scenes.setup(w,s,cache)


func actor(c: Dictionary) -> Node3D:
	if c.state in INTERIOR:
		return null
	var model: Cat = residents.get(c.id)
	return model if model and model.visible else null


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
	var side: int = world.cats_ai.seat_side(c) if kind == "bench" else 0
	var p: Vector3 = Activity.anchor(terrain,spot,kind,side) if spot >= 0 else stage.at(world.cats_ai.cat_pos(c))
	var dist := p.distance_squared_to(stage.focus)
	var follow := is_same(world.follow_cat,c)
	if not selected and not follow and (dist > 54*54 or not stage.camera.is_position_in_frustum(p+Vector3.UP*0.64)):
		if model:
			model.hide()
		return
	if not model:
		model = Cat.new()
		model.hide()
		add_child(model)
		residents[c.id] = model
	model.wear(cache,c.color,world.cats_ai.outfit_key(c),c.get("sex") == "female")
	if spot >= 0:
		var yaw := Activity.facing(terrain,spot,kind,side)
		if not model.visible or model.position.distance_squared_to(p) > 16:
			model.position = p
			model.rotation.y = yaw
			model.clock = c.anim-0.4
		model.show()
		model.use_furniture(kind,p,yaw,clampf(c.anim-model.clock,0,0.4),c.pet>0.0)
		p = model.position
		effects.furniture(model)
	else:
		var motion := Vector2.ZERO
		if c.state == "walk" and c.pi < c.path.size():
			motion = Vector2(c.path[c.pi])-Vector2(c.x,c.y)
		p = space.pass_mayor(model,p,motion,delta)
		_walker(model,c,p,delta)
		effects.shade(p)
	var wish: bool = _wish(c) and dist < 27*27 and (spot < 0 or spot != stage.activity.camera_spot())
	effects.mark(c,p,selected,wish)
	visible_cats.append([model,c,wish])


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
	model.carry(prop,world.spr.hand_props.get(prop))
	var lift := prop in LIFT and fposmod(c.anim+c.id*0.7,3.2)<0.8
	if prop == "camera":
		lift = c.prop_left < 2.6 and c.prop_left > 0.8
	model.pose(c.anim,walk,sit,c.state == "sleep",false,c.pet>0.0,lift)


func _visitors(delta: float) -> void:
	var event = world.events.active
	var dance: bool = event != null and event.kind in ["game","beach"]
	var index := 0
	guest_models.clear()
	for id in world.events.visitors.size():
		var v: Dictionary = world.events.visitors[id]
		var p: Vector3 = stage.at(Vector2(v.x*T+8,v.y*T+14))
		if p.distance_squared_to(stage.focus) > 46*46 or not stage.camera.is_position_in_frustum(p+Vector3.UP*0.64):
			continue
		if index >= visitors.size():
			var guest := Cat.new()
			guest.hide()
			add_child(guest)
			visitors.append(guest)
		var model := visitors[index]
		guest_models[id] = model
		index += 1
		model.wear(cache,v.color,v.outfit)
		var motion := Vector2(v.nx-v.x,v.ny-v.y) if v.walking else Vector2.ZERO
		p = space.pass_mayor(model,p,motion,delta)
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
	visible_cats.clear()
	var seen := {}
	var target = world.info_target.get("cat") if world.info_target != null else null
	for c in world.cats:
		seen[c.id] = true
		_resident(c,delta,is_same(target,c))
	for id in residents.keys():
		if not seen.has(id):
			residents[id].free()
			residents.erase(id)
	_visitors(delta)
	scenes.sync(delta)
	effects.finish()
