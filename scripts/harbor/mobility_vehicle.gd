extends Node3D
## Транспорт мэра с отдельными осями колёс и педалей.
const HONEY := Color("ffbe37")

var kind: String
var wheels: Array[Node3D] = []
var wheel_radius := 0.177
var rider: Node3D
var seat := Vector3.ZERO
var crank: Node3D
var phase := 0.0
const Models = preload("res://scripts/harbor/mobility_models.gd")
const Actor = preload("res://scripts/harbor/people_actor.gd")


func build(type: String, paint: Color, coat := "") -> void:
	kind = type
	if kind == "boat":
		seat = Vector3(0, 0.238, -0.17)
		Models.attach(self, "boat", paint).scale = Vector3.ONE * 1.13
	else:
		Models.attach(self, "ride_" + kind, paint)
		if kind == "bike":
			seat = Vector3(0, 0.236, -0.073)
			wheel_radius = 0.224
			for z in [-0.41, 0.41]:
				var ring := Models.attach(self, "rim")
				ring.position = Vector3(0, wheel_radius, z)
				wheels.append(ring)
			crank = Models.attach(self, "crank")
			crank.position = Vector3(0, 0.298, 0.012)
		else:
			var bus := kind == "bus"
			wheel_radius = 0.205 if bus else 0.177
			seat = Vector3(0, 0.117, -0.48) if bus else Vector3(0, 0.158, -0.076)
			for s in [-1, 1]:
				for t in [-1, 1]:
					var tyre := Models.attach(self, "wheel")
					tyre.scale = Vector3.ONE * (wheel_radius / 0.177)
					tyre.position = Vector3(s * (0.455 if bus else 0.425), wheel_radius, t * (0.738 if bus else 0.516))
					wheels.append(tyre)
			if bus:
				passenger("gray", Vector3(0, 0.113, 0.61))
	if not coat.is_empty():
		passenger(coat, seat)


func passenger(coat: String, at: Vector3) -> void:
	var cat := Actor.new()
	add_child(cat)
	cat.setup(coat, HONEY)
	cat.position = at
	rider = cat
	pose(cat)


func pose(cat: Node3D) -> void:
	cat.tail.visible = kind=="bike"
	for i in 2:
		cat.arms[i].rotation.x = -1.27 if kind!="bus" else -0.5
		cat.feet[i].rotation.x = 0.0
		if kind=="bike":
			cat.feet[i].rotation.x = -0.46+cos(phase)*(0.71 if i else -0.71)


func roll(distance: float) -> void:
	phase = fposmod(phase+distance/wheel_radius,TAU)
	for w in wheels:
		w.rotation.x = phase
	if crank:
		crank.rotation.x = phase
	if rider and kind=="bike":
		pose(rider)
