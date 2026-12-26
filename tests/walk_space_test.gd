extends SceneTree
## Корт у зоопарка, проход между качелями и горкой, стойки переезда.
## Используем действующую сцену и временный квартал без сохранения.
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
const W := D.W
const PARK := 31*W+37
const COURT := PARK+5
const CROSS := PARK+6*W
const STREET := CROSS+4
var errors := Monitor.new()
var checks := 0
var g
var w


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func _build() -> void:
	for c in w.cats:
		c.state = "in"
	for z in range(-4,12):
		for x in range(-5,15):
			var i := PARK+z*W+x
			w.objs[i] = null
			w.terrain[i] = D.GRASS
	w.place_obj(PARK,"playground",0,0)
	w.place_obj(COURT,"tennis",0,0)
	for x in range(-2,3):
		w.place_obj(CROSS+x,"rail" if x else "crossing",0,0)
		if x:
			w.place_obj(CROSS+x*W,"road",0,0)
		w.place_obj(STREET+x*W,"road",0,0)
	w.place_obj(STREET-1,"road",0,0)
	w.place_obj(STREET+1,"road",0,0)
	w.place_obj(STREET+3,"path",0,0).decor = "lantern"
	w.recalc()
	w.time = 0.25
	w.workers[COURT] = [w.cats[0]]
	g.terrain.rebuild()
	g.mobility.sync(0)


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)


func _walk(p: Vector3, direction: Vector3, steps: int) -> void:
	g.mayor.position = g.at(g.pixel(p))
	g.yaw = 0
	g.controls.pad = _xz(direction)
	var legal := true
	for j in steps:
		var old: Vector3 = g.mayor.position
		g.move(0.1)
		legal = legal and g.terrain.walk.clear_line(_xz(old),_xz(g.mayor.position))
	g.controls.pad = Vector2.ZERO
	check(legal,"Stay outside obstacles over the entire step")


func _playground() -> void:
	var p: Vector3 = g.terrain.position_of(PARK)
	for turn in 4:
		w.objs[PARK].turn = turn
		w.objs_version += 1
		g.terrain.sync(0)
		var right := Vector3.RIGHT.rotated(Vector3.UP,turn*PI/2)
		var back := Vector3.BACK.rotated(Vector3.UP,turn*PI/2)
		check(g.walkable(p) and not g.walkable(p+right*1.34),"Slide and centre aisle "+str(turn))
		check(not g.walkable(p-right*1.478-back*0.913),"Swing "+str(turn))
		_walk(p+right*1.34+back*3.7,-back,9)
		check((g.mayor.position-p).dot(back)>2.94,"Cannot walk through slide "+str(turn))
		_walk(p+back*3.5,-back,14)
		check((g.mayor.position-p).dot(back)<-3,"Cross between swing and slide "+str(turn))
		check(is_equal_approx(g.at(g.pixel(p)).y,p.y+0.165),"Paws on play surface")
		_walk(p+right*2.9+back*1.9,(-right-back).normalized(),7)
		check((g.mayor.position-p).dot(back)<0 and (g.mayor.position-p).dot(right)>2.36,
				"Slide along the edge without stopping")
		g.mayor.position = p+right*1.34
		g.after_edit()
		check(g.walkable(g.mayor.position) and g.mayor.position.distance_to(p+right*1.34)<1.6,"Safe after editing or loading")
	w.objs[PARK].turn = 0
	w.objs_version += 1
	g.terrain.sync(0)
	g.focus = p
	w.time = 0.7
	g.people.scenes.sync(0.3)
	var night = g.people.scenes.nearby.get(PARK)
	check(night != null and not night.cast[0].visible and night.swing.visible and is_zero_approx(night.swing.rotation.x),
		"Empty swing stays in place at night")
	w.time = 0.25
	w.workers[PARK] = [w.cats[0]]
	g.people.scenes.sync(0.3)
	check(g.people.scenes.nearby[PARK].cast[0].visible,"Swing has a rider during the day")
	g.mayor.position = g.cell(PARK+W*2+1)
	check(g.travel(PARK-W+1),"Set course across slide")
	_finish(PARK-W+1)


func _finish(i: int) -> void:
	var clear := true
	for j in 160:
		var start: Vector3 = g.mayor.position
		g.move(0.05)
		clear = clear and g.terrain.walk.clear_line(_xz(start),_xz(g.mayor.position))
		if g.route.is_empty():
			break
	check(clear and g.route.is_empty() and g.index(g.mayor.position)==i,
		"Reach tile by walking around equipment "+str(i)+" at "+str(g.mayor.position)+" route "+str(g.route))


func _court() -> void:
	var p: Vector3 = g.terrain.position_of(COURT)
	g.mayor.position = p+Vector3(-1.35,0,1.1)
	g.yaw = -1.95
	g.position_camera(0)
	g.terrain.sync(0.1)
	g.people.sync(0.3)
	check(g.terrain.blocks[COURT].node.visible,"Court stays in shot")
	check(g.people.scenes.nearby.has(COURT) and g.people.scenes.nearby[COURT].cast.size()==2,"Both players stay in shot")
	var serve: Vector3 = g.people.scenes.nearby[COURT].cast[0].global_position
	w.time = 0.7
	g.people.sync(0.3)
	g.mayor.position = serve
	w.time = 0.25
	g.people.sync(0.3)
	check(g.terrain.blocks[COURT].node.visible and not g.people.scenes.nearby[COURT].cast[0].is_visible_in_tree(),
		"New match waits for the mayor to clear the serving spot")
	_walk(serve,Vector3.BACK,3)
	g.people.sync(0.3)
	check(g.people.scenes.nearby[COURT].cast[0].is_visible_in_tree(),"Start match once the spot is free")
	check(not g.walkable(p) and g.walkable(p+Vector3.RIGHT),"Net blocks, playing surface open")
	_walk(p+Vector3(-1.85,0,1.45),Vector3.RIGHT,7)
	check(g.mayor.position.x < p.x-0.42 and is_equal_approx(g.mayor.position.y,p.y+0.211),"Net stops mayor above deck")
	_walk(p+Vector3(-1.5,0,2.95),Vector3.RIGHT,6)
	check(g.mayor.position.x > p.x+1.4,"Walk around post")
	g.mayor.position = g.cell(COURT)
	check(g.travel(COURT+1),"Automatic route across net")
	_finish(COURT+1)
	w.objs[COURT].turn = 1
	w.objs_version += 1
	g.terrain.sync(0)
	check(g.walkable(p+Vector3.BACK) and not g.walkable(p+Vector3.RIGHT),"Net rotates with court")
	w.remove_obj(w.objs[COURT])
	g.after_edit()
	check(g.walkable(p) and is_equal_approx(g.at(g.pixel(p)).y,p.y),"Removed model releases net and floor")


func _posts() -> void:
	var signals = g.mobility._signals
	check(signals._gates.size()>=2,"Crossing in district")
	for data in signals._gates:
		if data[1] == CROSS:
			var post: Vector3 = data[0].origin
			check(not g.walkable(post),"Crossbuck has a footprint")
			_walk(post-Vector3.RIGHT*1.2,Vector3.RIGHT,6)
			check(g.mayor.position.x < post.x-0.55,"Post stops a direct approach")
	check(g.walkable(g.cell(CROSS)),"Road across rails stays open")
	var lights := 0
	for data in signals._signals:
		if data[1] == STREET:
			lights += 1
			check(not g.walkable(data[0].origin),"Solid traffic light")
	check(lights == 4,"Four real traffic lights")
	var lamp: Vector3 = g.terrain.position_of(STREET+3)
	check(not g.walkable(lamp),"Path decoration")
	w.objs[STREET+3].erase("decor")
	w.objs_version += 1
	g.after_edit()
	check(g.walkable(lamp),"No invisible lamp after removal")


func _bench() -> void:
	w.place_obj(COURT,"bench",0,0)
	g.terrain.sync(0)
	var p: Vector3 = g.terrain.position_of(COURT)
	g.mayor.position = g.cell(COURT+W)
	g.yaw = 0
	g.position_camera(0)
	var a: Dictionary = w.cats[0]
	var b: Dictionary = w.cats[1]
	for c in [a,b]:
		c.state = "idle"
		c.x = float(COURT%W)
		c.y = float(COURT/W)
	b.seat = -1
	g.people.sync(0.3)
	var newcomer = g.people.actor(a)
	var seated = g.people.actor(b)
	a.seat = -1
	var side: int = w.cats_ai.seat_side(a)
	newcomer.position = p+Vector3(-1.85*side,0,0.12)
	var closest := INF
	for frame in 44:
		a.anim += 0.05
		b.anim += 0.05
		g.people.sync(0.05)
		closest = minf(closest,_xz(newcomer.position).distance_to(_xz(seated.position)))
	check(closest > 0.90,"No crossing the first sitter to reach the far seat, gap="+str(closest))
	check(newcomer.resting == "bench" and newcomer.settle == 1 and seated.settle == 1,
		"Both residents settle on their own seats")


func _busy_crossing() -> void:
	# Полоса между стойкой и мэром проходима только по диагонали.
	for x in [-1,1]:
		for z in [-1,1]:
			w.place_obj(CROSS+x+z*W,"house",0,0)
	g.terrain.sync(0)
	var p: Vector3 = g.cell(CROSS)
	g.mayor.position = p
	var passer = preload("res://scripts/harbor/people_actor.gd").new()
	passer.hide()
	var safe := true
	var stride := 0.0
	for frame in 48:
		var before: Vector3 = passer.position
		g.people.space.begin()
		var aim := p+Vector3(-1.2,0,-3.3+frame*0.176)
		passer.position = g.people.space.place(passer,aim,Vector2.DOWN,0.05,42)
		if frame > 0:
			stride = maxf(stride,_xz(before).distance_to(_xz(passer.position)))
			safe = safe and g.terrain.walk.clear_line(_xz(before),_xz(passer.position))
		safe = safe and _xz(passer.position).distance_to(_xz(p)) > 0.90
		passer.show()
	check(safe and stride < 0.56,"Pass between gate and mayor without clipping or jumping")
	check(passer.position.z > p.z+3.0,"Keep walking after a narrow crossing")
	passer.free()


func _street_camera() -> void:
	# Дома по сторонам переезда из _busy_crossing.
	var p: Vector3 = g.cell(CROSS+W)
	g.mayor.position = p
	g.yaw = 0.0
	g.pitch = 0.18
	g.zoom = g.view.WALK
	g.position_camera(0)
	g.people.sync(0.1)
	var open: Transform3D = g.camera.transform
	var head: Vector3 = p+Vector3.UP*0.68
	check(g.mayor.head.material_overlay != null,"The mayor can be seen behind a narrow prop")
	check(is_equal_approx(open.origin.distance_to(p+Vector3.UP*1.48),g.zoom),"Open street keeps the chosen zoom")
	var safe := true
	var step := 0.0
	for j in 360:
		var before: Vector3 = g.camera.basis.z
		g.yaw += PI/180.0
		g.position_camera(1.0/60)
		step = maxf(step,before.angle_to(g.camera.basis.z))
		safe = safe and g.camera.is_position_in_frustum(p) and g.camera.is_position_in_frustum(head+Vector3.UP*0.72)
		for i in [CROSS+W+1,CROSS+W-1,CROSS-W+1,CROSS-W-1]:
			safe = safe and g.terrain.bounds(i).grow(0.07).intersects_segment(head,g.camera.position) == null
	check(safe and step < 0.18,"Turn past walls without clipping or snapping, max step "+str(step))
	g.yaw = PI/2
	g.position_camera(0)
	var tight: Transform3D = g.camera.transform
	var house = g.terrain.blocks[CROSS+W+1].node
	check(house.visible and house.get_child(0).get_child(0).material_override == g.terrain.library.paint,
		"Ordinary house keeps its paint beside the camera")
	check(g.mayor.position == p and g.zoom == g.view.WALK and g.pitch == 0.18,
		"Avoiding the wall preserves the mayor and camera controls")
	g.view.point_at(g.pixel(p),g.view.DISTRICT)
	g.position_camera(0)
	g.people.sync(0.1)
	check(g.mayor.head.material_overlay == null and house.visible,"No silhouette or missing house in overview")
	g.view.back()
	for j in 90:
		g.position_camera(1.0/60)
	check(g.camera.position.distance_to(tight.origin)<0.02,"Return from overview beside the same wall")
	g.yaw = 0.0
	for j in 90:
		g.position_camera(1.0/60)
	check(g.camera.position.distance_to(open.origin)<0.02,"Restore the original street view")


func _waterfront() -> void:
	var i := COURT+5
	w.place_obj(i,"boatdock",0,0)
	w.place_obj(i+2,"cushion",0,0)
	g.terrain.sync(0)
	check(not g.walkable(g.terrain.position_of(i+2)),"Walk around raised bed")
	var p: Vector3 = g.terrain.position_of(i)
	for turn in 4:
		w.objs[i].turn = turn
		w.objs_version += 1
		g.terrain.sync(0)
		var right := Vector3.RIGHT.rotated(Vector3.UP,turn*PI/2)
		var front := Vector3.BACK.rotated(Vector3.UP,turn*PI/2)
		var deck := p+right*0.55+front*0.9
		check(g.walkable(deck) and is_equal_approx(g.at(g.pixel(deck)).y,p.y+0.3335),"Stand on planks "+str(turn))
		check(not g.walkable(p+right*1.302+front*1.268) and not g.walkable(p+right*0.678-front*0.516),
			"Boat and mooring post "+str(turn))
	var center := Vector2(COURT%W,COURT/W-2)
	w.events.active = {"kind":"market","pos":center}
	g.terrain.sync(0)
	g.people.effects._party()
	var origin: Vector3 = g.people.effects.flags.position
	check(g.walkable(origin),"Pass underneath market flags")
	for side in [-1,1]:
		check(not g.walkable(origin+Vector3.RIGHT*6.8*side),"Temporary flag post")
	w.events.active = null
	g.terrain.sync(0)
	g.people.effects._party()
	check(not g.people.effects.flags.visible and g.walkable(origin+Vector3.RIGHT*6.8),"Market ends and post releases path")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(errors)
	g = Game.instantiate()
	g.music.ready.connect(func(): g.music._sfx.clear())
	root.add_child(g)
	await process_frame
	g.set_process(false)
	w = g.world
	_build()
	_playground()
	_court()
	_posts()
	_waterfront()
	_busy_crossing()
	_street_camera()
	_bench()
	g.free()
	await process_frame
	OS.remove_logger(errors)
	print("walk_space_test checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
