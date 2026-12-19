extends RefCounted
## Небольшие жесты поверх общей анимации котов. Реквизит живёт только до конца занятия.
const Shapes = preload("res://scripts/island/shapes.gd")
const CREAM := Color("fff3d4")
const TEAL := Color("12847d")
const GOLD := Color("ffbf4a")
var drops: Array[MeshInstance3D] = []
var prop: MeshInstance3D
var page: MeshInstance3D


func clear(cat) -> void:
	cat.carry("")
	if cat.held:
		cat.held.rotation = Vector3.ZERO
		cat.held.scale = Vector3.ONE
	if prop:
		prop.queue_free()
		prop = null
		page = null
	for drop in drops:
		drop.queue_free()
	drops.clear()


func water(scene: Node3D, at: Vector3) -> void:
	var shape := Shapes.new()
	shape.ball(Vector3.ZERO,Vector3(0.048,0.072,0.048),Color("54d4fd"),7,4)
	for i in 6:
		var bead := shape.instance(scene) if i == 0 else MeshInstance3D.new()
		if i > 0:
			bead.mesh = drops[0].mesh
			bead.material_override = drops[0].material_override
			scene.add_child(bead)
		bead.position = Vector3(at.x+0.19*sin(i*2.4),1.1,at.z+0.19*cos(i*2.4))
		drops.append(bead)


func _object(cat, action: String) -> void:
	var mesh := Shapes.new()
	match action:
		"book":
			for s in [-1,1]:
				var tilt := Basis(Vector3.BACK,s*0.19)
				mesh.box(Vector3(s*0.16,0,0),Vector3(0.32,0.043,0.37),TEAL,tilt)
				mesh.box(Vector3(s*0.16,0.042,0),Vector3(0.297,0.052,0.343),CREAM,tilt)
				mesh.box(Vector3(s*0.16,0,0.186),Vector3(0.23,0.022,0.012),GOLD,tilt)
		"water_plant":
			mesh.disk(0,0,0,0.18,0.27,TEAL,0.19)
			mesh.rod(Vector3(0,0.067,0),Vector3(0,0.26,0.41),0.065,TEAL,0.042)
			mesh.ball(Vector3(0,0.26,0.41),Vector3(0.083,0.066,0.05),GOLD)
			mesh.rod(Vector3(0,0.04,-0.13),Vector3(0,0.164,-0.261),0.028,GOLD)
			mesh.rod(Vector3(0,0.164,-0.261),Vector3(0,0.24,-0.12),0.028,GOLD)
		_:
			var tint := TEAL if action=="cup" else Color("e76374")
			mesh.disk(0,0,0,0.137,0.245,tint,0.16)
			mesh.disk(0,0.232,0,0.165,0.026,CREAM)
			mesh.disk(0,0.258,0,0.133,0.008,Color("824437"))
			for i in 9:
				var a := i*PI/9
				var b := (i+1)*PI/9
				mesh.rod(Vector3(0.141+0.098*sin(a),0.128+0.089*cos(a),0),
						Vector3(0.141+0.098*sin(b),0.128+0.089*cos(b),0),0.026,tint)
			mesh.rod(Vector3(0,0.12,0.14),Vector3(0,0.12,0.159),0.049,GOLD)
	prop = mesh.instance(cat.body,cat.cache.paint)
	if action=="book":
		var paper := Shapes.new()
		paper.box(Vector3(0.143,0,0),Vector3(0.287,0.007,0.334),CREAM)
		for i in 4:
			paper.box(Vector3(0.14,0.004,-0.109+i*0.057),Vector3(0.18,0.01,0.012),TEAL)
		page = paper.instance(prop,cat.cache.paint)
		page.position.y = 0.044


func play(cat, action: String, time: float, items: Dictionary) -> void:
	var k := smoothstep(0,0.3,time)
	var beat := sin(time*3.1)
	var sip := smoothstep(0.32,0.96,sin(time*2.43))*k
	if action in ["book","cup","tea","water_plant"] and prop == null:
		_object(cat,action)
	match action:
		"sit","sleep": return
		"dance":
			cat.body.rotation.z = 0.13*beat
			cat.arms[0].rotation.x += 0.63*beat
			cat.arms[1].rotation.x -= 0.63*beat
		"work":
			cat.head.rotation.x = 0.24+0.04*beat
			for i in 2:
				cat.arms[i].rotation.x = -1.33+0.2*sin(12*time+PI*i)
		"stretch":
			cat.body.rotation.z = 0.21*beat
			for i in 2:
				cat.arms[i].rotation.z = (i*2-1)*(1.77+0.73*sin(2*time))*k
		"globe":
			cat.arms[1].rotation = Vector3(-1.6*k,1.08*beat,0)
		"book":
			prop.position = Vector3(0,0.59+0.023*beat,0.468)
			prop.rotation.x = -0.37
			page.rotation.z = lerpf(0.19,PI-0.19,smoothstep(0.52,0.93,fposmod(time,2.1)))
			cat.head.rotation = Vector3(0.21,beat*0.115,0)
			for arm in cat.arms:
				arm.rotation.x = -1.24*k
		"water_plant":
			prop.position = Vector3(0.175,0.62,0.46)
			prop.rotation.x = 0.46+0.18*beat
			cat.arms[1].rotation.x = -1.44
			for i in drops.size():
				var t := fposmod(time*1.65+i/float(drops.size()),1)
				drops[i].position.y = 1.53-0.92*t*t
				drops[i].scale = Vector3.ONE*sin(PI*t)*k
		"cup","tea":
			prop.position = Vector3(0.19-0.138*sip,0.5+0.22*sip,0.456+0.16*sip)
			prop.rotation.x = -0.49*sip
			cat.head.rotation = Vector3(-0.15*sip,0.03*beat,0)
			cat.arms[1].rotation.x = -1.29-0.71*sip
			cat.arms[0].rotation.x = -0.59-0.57*sip
		_:
			if not items.has(action) and action != "hammer":
				return
			cat.carry(action,items.get(action))
			if action in ["hammer","balloon","music"]:
				return
			var lift := sip
			if action in ["camera","binoculars","mirror"]:
				lift = k*(0.68+0.32*beat)
			elif action in ["plush","bag","box"]:
				lift = 0.12
			cat.held.position = Vector3(0.22-0.18*lift,0.43+0.29*lift,0.45+0.24*lift)
			cat.held.rotation.x = -0.21*lift
			cat.arms[1].rotation.x = -1.21-0.83*lift
			cat.arms[0].rotation.x = -0.49-0.76*lift
			cat.head.rotation.y = beat*0.09
			cat.head.rotation.x = 0.12-0.24*lift
	if prop:
		prop.scale = Vector3.ONE*k
