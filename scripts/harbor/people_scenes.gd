extends Node3D
## Короткие уличные сценки. Это прохожие, они не
## прибавляются к населению, не занимают рабочие места и дома.
const Cat = preload("res://scripts/harbor/people_actor.gd")
const D = preload("res://scripts/defs.gd")
const SCENES := ["tennis", "volleyball", "skatepark", "playground", "umbrella", "fountain", "domino", "cafe", "boba", "juicebar", "pier", "surf"]
const SIT_OUTSIDE := ["cafe", "boba", "juicebar"]
const Studio = preload("res://scripts/harbor/studio.gd")

var world
var stage
var winter := false
var cache: Dictionary
var nearby := {}
var places := []
var producers := []
var crates := {}
var stacks := {}
var version := -1
var next_check := 0.0


func setup(w, s, shared: Dictionary) -> void:
	world = w
	stage = s
	cache = shared


func set_winter(on: bool) -> void:
	winter = on
	for scene in nearby.values():
		for actor: Cat in scene.cast:
			actor.set_winter(on)


func sync(delta: float) -> void:
	next_check -= delta
	if version != world.objs_version:
		version = world.objs_version
		places.clear()
		producers.clear()
		for i in world.objs.size():
			var o = world.objs[i]
			if o == null or o.i != i:
				continue
			if o.build > 0.0 or o.t in SCENES:
				places.append(o)
			if D.MAKES.has(o.t):
				producers.append(o)
		next_check = 0.0
	if next_check <= 0.0:
		_refresh()
		_stock()
		next_check = 0.26
	for scene in nearby.values():
		_animate(scene,world.anim_time+scene.offset)


func _stock() -> void:
	# Четыре единицы готового товара занимают один ящик. Отгрузка
	# отражается на площадке и при неизменном списке зданий.
	var seen := {}
	var terrain = stage.get("terrain")
	for o in producers:
		var n := clampi(int(float(o.get("out",0))/4.0),0,4)
		if n == 0 or o.build > 0.0:
			continue
		var p: Vector3 = terrain.position_of(o.i) if terrain else stage.cell(o.i)
		if p.distance_squared_to(stage.focus) > 44*44:
			continue
		seen[o.i] = true
		var key: String = o.t+str(n)
		var stack: MeshInstance3D
		if crates.has(o.i):
			stack = crates[o.i]
		else:
			stack = MeshInstance3D.new()
			add_child(stack)
			crates[o.i] = stack
		if not stacks.has(key):
			var color := Color(D.GOODS[D.MAKES[o.t][0]].col)
			stacks[key] = Studio.recolor("out_stock_" + str(n), {"ef6352":color})
		stack.mesh = stacks[key]
		stack.material_override = Studio.painted()
		stack.rotation.y = terrain.rotation_at(o.i) if terrain else 0
		stack.position = p+stack.basis*Vector3(1.47*o.w-0.736,0.221 if o.t == "pier" else 0,1.343*o.w)
	for id in crates.keys():
		if not seen.has(id):
			crates[id].free()
			crates.erase(id)


func _refresh() -> void:
	var seen := {}
	var hour: float = world.hour()
	var terrain = stage.get("terrain")
	for o in places:
		var i: int = o.i
		var point: Vector3 = stage.cell(i)
		if point.distance_squared_to(stage.focus) > 36*36:
			continue
		var kind: String = "builder" if o.build > 0.0 else o.t
		if kind != "builder" and not kind in SCENES:
			continue
		var active: bool = kind == "builder" or _scene_on(o,hour)
		if not active and kind != "playground":
			continue
		if kind == "umbrella" and (hour < 9 or hour > 18):
			continue
		var yaw: float = terrain.rotation_at(i) if terrain else 0
		if terrain:
			point = terrain.position_of(i)
		elif o.w > 1:
			point += Vector3(1,0,1)*((o.w-1)*1.6)
		if kind in SIT_OUTSIDE:
			if not _free_tile(i%D.W,i/D.W+1):
				continue
			yaw = 0
			point = stage.cell(i+D.W)
		elif kind in ["pier","surf"]:
			var wet := false
			for dir in KotoWorld.DIRS:
				var x: int = i%D.W+dir.x
				var y: int = i/D.W+dir.y
				if world.in_map(x,y) and world.terrain[y*D.W+x] == D.WATER:
					wet = true
					yaw = atan2(dir.x,dir.y)
					if kind == "surf":
						point = stage.cell(y*D.W+x)
					break
			if not wet:
				continue
		# Вблизи игроки остаются на площадке, даже когда её центр
		# уже за краем кадра. Их места нужны и для обхода со спины.
		if point.distance_squared_to(stage.focus) > 7*7 and not stage.camera.is_position_in_frustum(point+Vector3.UP*0.68):
			continue
		seen[i] = true
		if nearby.has(i) and nearby[i].kind != kind:
			nearby[i].node.free()
			nearby.erase(i)
		if not nearby.has(i):
			nearby[i] = _make(o,kind)
			if kind in ["tennis","volleyball"]:
				nearby[i].node.hide()
		if kind == "playground":
			# Стойки и сиденье остаются на месте, когда котёнок уходит домой.
			nearby[i].cast[0].visible = active
		var node: Node3D = nearby[i].node
		node.position = point
		node.rotation.y = yaw
		if not node.visible:
			# В начале игрового дня мэр мог уже стоять на месте подачи.
			# Ждём свободного места только до первого розыгрыша.
			node.visible = _can_start(nearby[i].cast)
	for i in nearby.keys():
		if not seen.has(i):
			nearby[i].node.free()
			nearby.erase(i)


func _can_start(players: Array) -> bool:
	var mayor = stage.get("mayor")
	if mayor and mayor.visible:
		const GAP := preload("res://scripts/harbor/personal_space.gd").GAP
		for player in players:
			var d: Vector3 = player.global_position-mayor.global_position
			if Vector2(d.x,d.z).length_squared() < GAP*GAP:
				return false
	return true


func _person(scene: Dictionary, outfit: String, p: Vector3, yaw: float, coat := "") -> Cat:
	var actor := Cat.new()
	scene.node.add_child(actor)
	var colors := D.CAT_COLORS.keys()
	if coat == "":
		coat = colors[(scene.id*7+scene.cast.size()*13)%colors.size()]
	actor.set_winter(winter)
	actor.wear(cache,coat,outfit)
	actor.position = p
	actor.rotation.y = yaw
	scene.cast.append(actor)
	return actor


func _make(o: Dictionary, kind: String) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var scene := {"kind":kind,"id":o.i,"cast":[],"node":node,"offset":world.hashf(o.i,3)*10.0}
	match kind:
		"builder":
			var coat: String = ["ginger","gray","tabby","cream"][int(o.v)%4]
			var actor := _person(scene,"builder",Vector3(0.905*o.w,0,1.52*o.w),-2.046,coat)
			actor.carry("hammer")
		"tennis","volleyball":
			var tennis := kind == "tennis"
			var d := 2.201 if tennis else 1.305
			var h := 0.211 if tennis else 0.149
			if tennis:
				scene.rackets = []
			for s in [-1,1]:
				var actor := _person(scene,"trainer" if tennis else ("surfer" if s < 0 else "casual2"),Vector3(s*d,h,0),-s*PI/2)
				if tennis:
					var racket := Studio.place(actor.body, "out_racket")
					scene.rackets.append(racket)
			scene.ball = Studio.place(node, "out_tennis_ball" if tennis else "out_volleyball")
		"skatepark","surf":
			var surf := kind == "surf"
			var actor := _person(scene,"surfer" if surf else "casual4",Vector3.ZERO,0)
			scene.board = Studio.place(node, "out_surf" if surf else "out_skate")
			actor.rotation.y = 0.63
		"playground":
			var pivot := Vector3(-1.478,2.658,1.327)
			Studio.place(node, "out_swing_frame").position = pivot
			scene.swing = Studio.place(node, "out_swing")
			scene.swing.position = pivot
			var actor := _person(scene,"casual1",Vector3(0,-1.842,0),0)
			actor.reparent(scene.swing,false)
		"umbrella":
			_person(scene,"surfer",Vector3(0,0.098,0.359),0)
		"fountain":
			_person(scene,"casual3",Vector3(-1.343,0,0.587),1.727)
		"domino":
			for s in [-1,1]:
				_person(scene,"casual%d"%((o.i+1+s)%6),Vector3(0.69*s,0.543,0),-s*PI/2)
			scene.tile = Studio.place(node, "out_domino")
		"cafe","boba","juicebar":
			Studio.place(node, "out_table", {"c393dd":Color.WHITE} if kind == "cafe" else {})
			for s in [-1,1]:
				_person(scene,"casual%d"%((o.i+(3 if s>0 else 0))%6),Vector3(0.895*s,0,0),-s*PI/2)
			if kind == "cafe":
				scene.steam = [Studio.place(node, "out_steam"), Studio.place(node, "out_steam")]
		"pier":
			_person(scene,"fisher",Vector3(0,0.219,1.065),0)
			Studio.place(node, "out_fishing")
			scene.cork = Studio.place(node, "out_bobber")
	return scene


func _animate(s: Dictionary, t: float) -> void:
	var a: Cat = s.cast[0]
	match s.kind:
		"tennis","volleyball":
			var tennis: bool = s.kind == "tennis"
			var k := fposmod(t*(0.9 if tennis else 0.7),2)
			var x := 1.826 if tennis else 0.934
			var y := 0.973 if tennis else 1.436
			s.ball.position = Vector3((1-2*absf(1-k))*x,y+absf(sin(k*PI))*(0.912 if tennis else 1.169),-0.239)
			for i in 2:
				var cat: Cat = s.cast[i]
				var strike := maxf(0,1-minf(absf(k-i),2-absf(k-i))*4.79)
				cat.pose(t)
				var arm: MeshInstance3D = cat.arms[1-i]
				if tennis:
					arm.rotation.x = -0.79 - 0.58*strike
					var racket: MeshInstance3D = s.rackets[i]
					racket.position = arm.transform * Vector3(0,-0.309,0.042)
					racket.rotation = Vector3(0,PI/2,0.64-0.48*strike)
				else:
					arm.rotation.x = -1.136-1.189*strike
					cat.position.y = 0.149+0.407*strike
		"skatepark":
			var k := sin(t*1.4)
			var ramp := maxf(0,absf(k)*1.219-0.281)
			var y := (1.137-sqrt(1-ramp*ramp))*1.44+0.132
			s.board.position = Vector3(k*2.438,y,-1.044)
			s.board.rotation.z = atan2(1.44*ramp,2*sqrt(1-ramp*ramp))*signf(k)
			a.position = s.board.position+Vector3.UP*0.055
			a.rotation.z = s.board.rotation.z*0.688
			a.pose(t)
			a.arms[0].rotation.z = -1.216
			a.arms[1].rotation.z = 1.216
		"surf":
			s.board.position = Vector3(sin(t*0.5)*0.8,0.138+sin(t*2)*0.064,0)
			s.board.rotation.z = sin(t)*0.144
			a.position = s.board.position+Vector3.UP*0.037
			a.rotation.z = s.board.rotation.z
			a.pose(t)
		"playground":
			if not a.visible:
				s.swing.rotation.x = 0
				return
			s.swing.rotation.x = sin(t*2.2)*0.607
			a.pose(t,false,true)
			for i in 2:
				a.arms[i].rotation = Vector3(-0.38,0,1.24 * (2*i-1))
		"domino":
			var turn := fposmod(t,6)
			var k := smoothstep(0.7,1.2,fposmod(turn,3))
			s.tile.position = Vector3((0.397-0.19*k)*(-1 if turn < 3 else 1),0.832,0.11)
			for i in 2:
				var cat: Cat = s.cast[i]
				cat.pose(t+i,false,true)
				var side := 2*i - 1
				cat.head.rotation.y = side*(0.39+0.12*sin(t*1.45))
				cat.head.rotation.x += 0.17
				var reach := sin(k*PI) if int(turn/3.0) == i else 0.0
				cat.body.position.z = 0.117 * reach
				for arm in cat.arms:
					arm.rotation.x = -1.56
				cat.arms[i].rotation.y = -side * 0.45
				cat.arms[i].rotation.x -= reach * 0.15
		"cafe","boba","juicebar":
			for i in 2:
				s.cast[i].pose(t+i)
				if s.has("steam"):
					var k := fposmod(t*0.8+i*0.5,1.0)
					s.steam[i].position = Vector3(0.321*(2*i-1)+0.051*sin(k*TAU),0.918+0.492*k,0)
					s.steam[i].scale = Vector3.ONE*maxf(0.01,sin(k*PI))
		"pier":
			a.pose(t)
			a.arms[1].rotation.x = -1.284
			s.cork.position = Vector3(0.325,0.016+sin(t*3)*0.065,2.563)
		_:
			a.pose(t,false,false,s.kind == "umbrella")


func _scene_on(o: Dictionary, h: float) -> bool:
	if o.build > 0.0 or h < 8.0 or h > (21.5 if SIT_OUTSIDE.has(o.t) else 19.5):
		return false
	var d := D.def(o.t)
	return not d.has("jobs") or not world.workers.get(o.i, []).is_empty()


func _free_tile(x: int, y: int) -> bool:
	return world.in_map(x, y) and world.objs[y * D.W + x] == null and world.terrain[y * D.W + x] != D.WATER
