extends SceneTree
## Exercise street collision response in a real town without advancing the simulation.
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
var errors := Monitor.new()
var checks := 0
var g


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func clearing() -> int:
	for i in range(D.W*3,D.W*(D.H-3)):
		if i%D.W < 3 or i%D.W > D.W-4:
			continue
		var ok := true
		for row in range(-2,3):
			for col in range(-2,3):
				var j := i+row*D.W+col
				if not g.world.walkable_idx(j) or g.world.objs[j] != null:
					ok = false
					break
			if not ok:
				break
		if ok:
			return i
	return -1


func horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()


func pass_by(p: Vector3, jumping := false) -> void:
	g.yaw = 0
	g.mayor.position = p-Vector3.RIGHT*2.15
	g.controls.pad = Vector2.RIGHT
	var closest := INF
	var stays_on_land := true
	if jumping:
		g.controls.key(KEY_SPACE)
	for step in 13:
		var old: Vector3 = g.mayor.position
		g.move(0.1)
		stays_on_land = stays_on_land and g.walkable(g.mayor.position)
		var midpoint: Vector3 = old.lerp(g.mayor.position,0.5)
		closest = minf(closest,minf(horizontal_dist(p,g.mayor.position),horizontal_dist(p,midpoint)))
	check(closest > 0.88,"Walk around, including the swept segment: "+str(closest))
	check(g.mayor.position.x > p.x+1.5,"Do not stick in a head-on encounter")
	check(stays_on_land,"Pass on the walkable side")
	check(g.jump == 0,"Land after passing")
	g.controls.pad = Vector2.ZERO


func jump_downhill(tile: int, p: Vector3) -> void:
	# Reproduce the downhill encounter even on a flat random island.
	var land = g.terrain.land
	var saved: PackedFloat32Array = land.corners.duplicate()
	var corner := tile+tile/D.W
	for z in range(-1,3):
		for x in range(-1,3):
			land.corners[corner+z*(D.W+1)+x] = p.y+(0.5-x)*1.4
	pass_by(p,true)
	land.corners = saved


func crowd(tile: int) -> void:
	var w = g.world
	var p: Vector3 = g.cell(tile)
	g.mayor.position = g.cell(tile+D.W)
	g.position_camera(0)
	var x := float(tile%D.W)
	var y := float(tile/D.W)-0.375
	for c in w.cats:
		c.state = "idle"
		c.x = x
		c.y = y
		c.erase("seat")
		c.erase("resting")
	for n in 2:
		w.events.visitors.append({"x":x,"y":y,"nx":x,"ny":y,"dir":1,"walking":false,
			"color":"gray","outfit":"casual0","anim":0.0,"fade":1.0})
	var last := []
	var min_gap := INF
	var drift := 0.0
	for frame in 15:
		g.people.sync(0.05)
		var placed := [g.mayor.position]
		for hit in g.people.visible_cats:
			placed.append(hit[0].position)
		for model in g.people.guest_models.values():
			placed.append(model.position)
		for i in placed.size():
			for j in i:
				min_gap = minf(min_gap,horizontal_dist(placed[i],placed[j]))
			if frame >= 10:
				drift = maxf(drift,horizontal_dist(placed[i],last[i]))
		last = placed
	check(last.size()==w.cats.size()+3 and min_gap>0.90,"Separate residents, visitors and mayor at one address: "+str(min_gap))
	check(drift<0.01,"Resting crowd stays still: "+str(drift))
	check(w.cats.all(func(c): return c.x == x and c.y == y),"No edits to simulation positions")
	w.events.visitors.clear()
	for c in w.cats:
		c.state = "in"
	var a: Dictionary = w.cats[0]
	var b: Dictionary = w.cats[1]
	for c in [a,b]:
		c.state = "walk"
		c.path = [Vector2i(tile%D.W+(1 if is_same(c,a) else -1),tile/D.W)]
		c.pi = 0
		g.people.residents[c.id].hide()
	min_gap = INF
	var stride := 0.0
	for n in range(-16,17):
		a.x = x+n*0.05
		b.x = x-n*0.05
		g.people.sync(0.05)
		var current := [g.people.actor(a).position,g.people.actor(b).position]
		min_gap = minf(min_gap,horizontal_dist(current[0],current[1]))
		if n > -16:
			for j in 2:
				stride = maxf(stride,horizontal_dist(current[j],last[j]))
		last = current
	check(min_gap>0.90 and stride<0.60 and last[0].x>p.x+2 and last[1].x<p.x-2,
			"Head-on walkers pass smoothly: gap="+str(min_gap)+" stride="+str(stride))
	a.state = "in"
	b.state = "in"
	g.people.sync(0.05)


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(errors)
	g = Game.instantiate()
	g.music.ready.connect(func(): g.music._sfx.clear())
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var w = g.world
	var tile := clearing()
	check(tile > 0,"Find empty lawn")
	crowd(tile)
	var p: Vector3 = g.cell(tile)
	for other in w.cats:
		other.state = "in"
	var c: Dictionary = w.cats[0]
	c.state = "idle"
	c.x = float(tile%D.W)
	c.y = float(tile/D.W)-0.375
	var original := Vector2(c.x,c.y)
	g.mayor.position = g.cell(tile-1)
	g.position_camera(0)
	g.people.sync(0.05)
	check(g.people.actor(c) != null,"Project resident")
	pass_by(p)
	pass_by(p,true)
	jump_downhill(tile,p)
	g.people.actor(c).hide()
	pass_by(p)
	check(Vector2(c.x,c.y) == original,"No change to the simulated resident")
	g.mayor.position = g.cell(tile-1)
	check(g.travel(tile+1),"Start automatic route through occupied cell")
	var closest := INF
	for step in 60:
		g.move(0.05)
		closest = minf(closest,horizontal_dist(p,g.mayor.position))
	check(closest > 0.88 and g.route.is_empty() and g.index(g.mayor.position) == tile+1,"Walk past a blocked waypoint")
	check(g.travel(tile),"Approach occupied destination")
	for step in 40:
		g.move(0.05)
	check(g.route.is_empty() and g.index(g.mayor.position) == tile and horizontal_dist(p,g.mayor.position)>0.88,"Stop beside the resident")

	# A walking resident gives way even when the mayor stands still.
	g.mayor.position = p
	g.position_camera(0)
	c.state = "walk"
	c.path = [Vector2i(tile%D.W+1,tile/D.W)]
	c.pi = 0
	closest = INF
	var stride := 0.0
	var prev := Vector3.ZERO
	for n in range(-16,17):
		c.x = original.x+float(n)/20.0
		g.people.sync(0.05)
		var current: Vector3 = g.people.actor(c).position
		closest = minf(closest,horizontal_dist(current,p))
		if n > -16:
			stride = maxf(stride,horizontal_dist(prev,current))
		prev = current
	check(closest > 0.88 and stride < 0.6 and prev.x > p.x+2,"Continuous sidestep around stationary mayor")
	c.state = "ride"
	g.mayor.position = p-Vector3.RIGHT
	g.controls.pad = Vector2.RIGHT
	for n in 4:
		g.move(0.1)
	check(absf(g.mayor.position.z-p.z)<0.001,"No ghost collisions with riders")
	g.controls.pad = Vector2.ZERO
	w.events.visitors.append({"x":original.x,"y":original.y,"fade":1.0})
	pass_by(p)
	# Two static street café cats leave too little room to walk between them.
	w.events.visitors[0].y -= 0.895/g.TILE
	w.events.visitors.append({"x":original.x,"y":original.y+0.895/g.TILE,"fade":1.0})
	g.mayor.position = g.cell(tile-1)
	check(g.travel(tile+1),"Start automatic route through a crowd")
	for step in 90:
		g.move(0.05)
	check(g.route.is_empty() and g.index(g.mayor.position) == tile+1,"Walk around a pair of guests")
	w.events.visitors.clear()
	# Only the inside tangent is clear beside a wall.
	w.place_obj(tile+D.W,"house",0,0.0)
	w.events.visitors.append({"x":original.x,"y":original.y+1.45/g.TILE,"fade":1.0})
	pass_by(p+Vector3.BACK*1.45)
	w.events.visitors.clear()
	c.state = "idle"
	var bench: int = w.objs.find_custom(func(o): return o != null and o.t == "bench")
	c.x = float(bench%D.W)
	c.y = float(bench/D.W)
	c.seat = -1
	c.resting = "bench"
	g.people.residents[c.id].hide()
	var seat: Vector3 = g.activity.anchor(g.terrain,bench,"bench",0)
	g.mayor.position = seat+Vector3.BACK*0.99
	var next: Vector3 = g.people.space.slide(g.mayor.position,seat)
	check(horizontal_dist(next,seat)>0.88,"Seated resident collides at the 3D anchor")
	for n in 8:
		g.mayor.position = seat+Vector3.BACK.rotated(Vector3.UP,n*TAU/8.0)*2.1
		if not g.walkable(g.mayor.position):
			continue
		g.activity.toggle(bench)
		for step in 90:
			g.move(0.05)
		check(g.mayor.resting == "bench","Walk into second seat from direction "+str(n))
		g.activity.stop()
	g.free()
	await process_frame
	OS.remove_logger(errors)
	print("personal_space_test checks=",checks," errors=",errors.faults)
	quit(1 if errors.faults else 0)
