extends Node3D
## Короткие уличные сценки классической игры. Это прохожие, они не
## прибавляются к населению, не занимают рабочие места и дома.
const Cat = preload("res://scripts/harbor/people_actor.gd")
const D = preload("res://scripts/defs.gd")
const Drawer = preload("res://scripts/drawer.gd")
const Shapes = preload("res://scripts/island/shapes.gd")
const CREAM := Color("fff4d9")
const INK := Color("3c364d")
const WOOD := Color("a96842")
const TANGERINE := Color("f56942")
const HONEY := Color("ffc244")

var world
var stage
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
			if o.build > 0.0 or o.t in Drawer.SCENES:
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
		if p.distance_squared_to(stage.focus) > 44*44 or (terrain and terrain.hidden.has(o.i)):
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
			var m := Shapes.new()
			for j in n:
				var q := Vector3((j%2)*0.433,(j/2)*0.333+0.166,0)
				m.box(q,Vector3(0.415,0.327,0.335),WOOD)
				m.box(q,Vector3(0.355,0.243,0.346),color)
				m.box(q+Vector3.UP*0.167,Vector3(0.358,0.022,0.272),color)
				m.box(q,Vector3(0.055,0.348,0.355),CREAM)
			var template := m.instance(self)
			stacks[key] = [template.mesh,template.material_override]
			template.free()
		stack.mesh = stacks[key][0]
		stack.material_override = stacks[key][1]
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
		if terrain and terrain.hidden.has(i):
			continue
		var point: Vector3 = stage.cell(i)
		if point.distance_squared_to(stage.focus) > 36*36:
			continue
		var kind: String = "builder" if o.build > 0.0 else o.t
		if kind != "builder" and not kind in Drawer.SCENES:
			continue
		if kind != "builder" and not world.drawer._scene_on(o,hour):
			continue
		if kind == "umbrella" and (hour < 9 or hour > 18):
			continue
		var yaw: float = terrain.rotation_at(i) if terrain else 0
		if terrain:
			point = terrain.position_of(i)
		elif o.w > 1:
			point += Vector3(1,0,1)*((o.w-1)*1.6)
		if kind in Drawer.SIT_OUTSIDE:
			if not world.drawer._free_tile(i%D.W,i/D.W+1):
				continue
			yaw = 0
			point = stage.cell(i+D.W)
		elif kind in ["pier","surf"]:
			var wet := false
			for dir in Drawer.DIRS:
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
		if not stage.camera.is_position_in_frustum(point+Vector3.UP*0.68):
			continue
		seen[i] = true
		if nearby.has(i) and nearby[i].kind != kind:
			nearby[i].node.free()
			nearby.erase(i)
		if not nearby.has(i):
			nearby[i] = _make(o,kind)
		var node: Node3D = nearby[i].node
		node.position = point
		node.rotation.y = yaw
	for i in nearby.keys():
		if not seen.has(i):
			nearby[i].node.free()
			nearby.erase(i)


func _person(scene: Dictionary, outfit: String, p: Vector3, yaw: float, coat := "") -> Cat:
	var actor := Cat.new()
	scene.node.add_child(actor)
	var colors := D.CAT_COLORS.keys()
	if coat == "":
		coat = colors[(scene.id*7+scene.cast.size()*13)%colors.size()]
	actor.wear(cache,coat,outfit)
	actor.position = p
	actor.rotation.y = yaw
	scene.cast.append(actor)
	return actor


func _make(o: Dictionary, kind: String) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var scene := {"kind":kind,"id":o.i,"cast":[],"node":node,"offset":world.hashf(o.i,3)*10.0}
	var m := Shapes.new()
	match kind:
		"builder":
			var coat: String = ["ginger","gray","tabby","cream"][int(o.v)%4]
			var actor := _person(scene,"builder",Vector3(0.905*o.w,0,1.52*o.w),-2.046,coat)
			actor.carry("hammer")
		"tennis","volleyball":
			var tennis := kind == "tennis"
			var d := 2.201 if tennis else 1.305
			var h := 0.211 if tennis else 0.149
			for s in [-1,1]:
				var actor := _person(scene,"trainer" if tennis else ("surfer" if s < 0 else "casual2"),Vector3(s*d,h,0),-s*PI/2)
				if tennis:
					var racket := Shapes.new()
					racket.disk(0,-0.049,0,0.023,0.36,WOOD)
					racket.rod(Vector3(-0.027,0.422,0),Vector3(0.027,0.422,0),0.207,TANGERINE)
					racket.rod(Vector3(-0.029,0.422,0),Vector3(0.029,0.422,0),0.169,CREAM)
					racket.instance(actor.body).position = Vector3(0.256,0.545,0.412)
			m.ball(Vector3.ZERO,Vector3.ONE*(0.084 if tennis else 0.156),Color("e7ed5b") if tennis else CREAM,8,5)
			if not tennis:
				m.disk(0,-0.035,0,0.157,0.07,TANGERINE)
			scene.ball = m.instance(node)
		"skatepark","surf":
			var surf := kind == "surf"
			var actor := _person(scene,"surfer" if surf else "casual4",Vector3.ZERO,0)
			m.ball(Vector3.ZERO,Vector3(0.897 if surf else 0.496,0.065,0.258 if surf else 0.199),HONEY if surf else INK,10,4)
			for s in [-1,1]:
				if surf:
					m.box(Vector3(s*0.191,0.042,0),Vector3(0.079,0.046,0.398),TANGERINE)
				else:
					m.rod(Vector3(s*0.275,-0.059,-0.155),Vector3(s*0.275,-0.059,0.155),0.067,HONEY)
			scene.board = m.instance(node)
			actor.rotation.y = 0.63
		"playground":
			# Второе сиденье рядом со стационарным из модели площадки.
			var pivot := Vector3(-1.478,2.658,1.327)
			for s in [-1,1]:
				for d in [-1,1]:
					m.rod(pivot+Vector3(s*0.951,0,0),pivot+Vector3(s*0.951,-2.5,d*0.923),0.09,Color("108981"))
			m.box(pivot,Vector3(2.218,0.159,0.166),TANGERINE)
			m.instance(node)
			m = Shapes.new()
			m.box(Vector3(0,-1.882,0),Vector3(1.035,0.076,0.413),TANGERINE)
			for s in [-1,1]:
				m.disk(s*0.502,-1.884,0,0.023,1.884,WOOD)
			scene.swing = m.instance(node)
			scene.swing.position = pivot
			var actor := _person(scene,"casual1",Vector3(0,-1.839,0),0)
			actor.reparent(scene.swing,false)
			actor.scale *= 0.845
		"umbrella":
			_person(scene,"surfer",Vector3(0,0.098,0.359),0)
		"fountain":
			_person(scene,"casual3",Vector3(-1.343,0,0.587),1.727)
		"domino":
			for s in [-1,1]:
				var actor := _person(scene,"casual%d"%((o.i+1+s)%6),Vector3(0.595*s,0.54,0),-s*PI/2)
				actor.scale *= 0.853
			m.box(Vector3.ZERO,Vector3(0.139,0.039,0.082),CREAM)
			m.box(Vector3(0.033,0.017,0),Vector3.ONE*0.023,INK)
			scene.tile = m.instance(node)
		"cafe","boba","juicebar":
			m.disk(0,0,0,0.112,0.642,WOOD)
			m.disk(0,0,0,0.319,0.078,WOOD)
			m.disk(0,0.615,0,0.556,0.087,CREAM)
			for s in [-1,1]:
				_person(scene,"casual%d"%((o.i+(3 if s>0 else 0))%6),Vector3(0.895*s,0,0),-s*PI/2)
				m.disk(0.321*s,0.697,0,0.078,0.172,Color("c393dd") if kind != "cafe" else Color.WHITE,0.103)
				m.disk(0.321*s,0.869,0,0.089,0.009,Color("734637"))
			m.instance(node)
			if kind == "cafe":
				scene.steam = []
				m = Shapes.new()
				m.ball(Vector3.ZERO,Vector3.ONE*0.046,CREAM,6,3)
				for s in [-1,1]:
					scene.steam.append(m.instance(node))
		"pier":
			_person(scene,"fisher",Vector3(0,0.219,1.065),0)
			m.rod(Vector3(0.245,0.687,1.105),Vector3(0.325,1.781,2.563),0.037,WOOD,0.017)
			m.disk(0.325,-0.117,2.563,0.008,1.886,CREAM,-1,4)
			m.instance(node)
			m = Shapes.new()
			m.ball(Vector3.ZERO,Vector3(0.079,0.127,0.079),TANGERINE,7,5)
			m.disk(0,-0.039,0,0.081,0.074,CREAM)
			scene.cork = m.instance(node)
	return scene


func _animate(s: Dictionary, t: float) -> void:
	var a: Cat = s.cast[0]
	match s.kind:
		"tennis","volleyball":
			var tennis: bool = s.kind == "tennis"
			var k := fposmod(t*(0.9 if tennis else 0.7),2)
			var x := 1.897 if tennis else 0.934
			var y := 0.891 if tennis else 1.436
			s.ball.position = Vector3((1-2*absf(1-k))*x,y+absf(sin(k*PI))*(0.912 if tennis else 1.169),-0.174)
			for i in 2:
				var cat: Cat = s.cast[i]
				var strike := maxf(0,1-minf(absf(k-i),2-absf(k-i))*4.79)
				cat.pose(t)
				cat.arms[1].rotation.x = -1.136-1.189*strike
				if not tennis:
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
			s.swing.rotation.x = sin(t*2.2)*0.607
			a.pose(t,false,true)
			a.arms[0].rotation.z = -0.812
			a.arms[1].rotation.z = 0.812
		"domino":
			var turn := fposmod(t,6)
			var k := smoothstep(0.7,1.2,fposmod(turn,3))
			s.tile.position = Vector3((0.351-0.237*k)*(-1 if turn < 3 else 1),0.851,0.078)
			for i in 2:
				var cat: Cat = s.cast[i]
				cat.pose(t+i,false,true)
				if int(turn/3.0) == i:
					cat.arms[1].rotation.x -= sin(k*PI)*0.908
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
