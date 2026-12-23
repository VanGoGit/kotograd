extends RefCounted
## Небольшие жесты поверх общей анимации котов. Реквизит живёт только до конца занятия.
const Studio = preload("res://scripts/harbor/studio.gd")
var drops: Array[MeshInstance3D] = []
var prop: MeshInstance3D
var page: MeshInstance3D


func clear(cat) -> void:
	cat.carry("")
	cat.release_grip()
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


func _attach(parent: Node3D, key: String, palette := {}) -> MeshInstance3D:
	var part := Studio.place(parent,"prop_"+key,palette)
	part.material_override = Studio.ink()
	return part


func water(scene: Node3D, at: Vector3) -> void:
	for i in 6:
		var bead := _attach(scene,"drop")
		bead.position = Vector3(at.x+0.19*sin(i*2.4),1.1,at.z+0.19*cos(i*2.4))
		drops.append(bead)


func _object(cat, action: String) -> void:
	match action:
		"book":
			prop = _attach(cat.body,"open_book")
			page = _attach(prop,"book_page")
			page.position.y = 0.044
		"tea":
			prop = _attach(cat.body,"cup",{"24847d":Color("e76374")})
		_:
			prop = _attach(cat.body,action)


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
			cat.grip(1,prop.position+Vector3(.168,.104,-.055))
			cat.arms[0].rotation.x = -0.59-0.57*sip
		_:
			if not items.has(action) and action != "hammer":
				return
			cat.carry(action)
			if action in ["hammer","balloon","music"]:
				return
			var lift := sip
			if action in ["camera","binoculars","mirror"]:
				lift = k*(0.68+0.32*beat)
			elif action in ["plush","bag","box"]:
				lift = 0.12
			cat.lift_prop(lift)
			cat.arms[0].rotation.x = -0.49-0.76*lift
			cat.head.rotation.y = beat*0.09
			cat.head.rotation.x = 0.12-0.24*lift
	if prop:
		prop.scale = Vector3.ONE*k
