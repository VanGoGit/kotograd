extends RefCounted
## Мимика на тех же двух сетках, что и у неподвижной мордочки.
## Используем часы персонажа, чтобы на паузе замирали и движения ушей.
const INK = preload("res://scripts/harbor/people_face.gdshader")

var _eyes: MeshInstance3D
var _paint: ShaderMaterial
var _face := preload("res://scripts/harbor/studio.gd").painted(INK)
var _tempo: float


func _init(head: MeshInstance3D, eyes: MeshInstance3D) -> void:
	_eyes = eyes
	_paint = eyes.material_override
	head.material_override = _face
	eyes.material_override = _face
	# Два собеседника не моргают в такт. ГСЧ симуляции не трогаем.
	_tempo = 0.88 + 0.24 * fposmod((eyes.get_instance_id() % 997) * 0.618034,1.0)


static func _pulse(t: float, start: float, duration: float) -> float:
	var k := (t-start)/duration
	return smoothstep(0.0,0.3,k) * (1.0-smoothstep(0.5,1.0,k))


func animate(clock: float, step: float, joy: float, sleep := false, sit := false, scratch := false) -> void:
	var t := fposmod(clock*_tempo,11.0)
	var breath := sin(clock*2.9)
	var blink := _pulse(t,2.1,0.27) + _pulse(t,5.6,0.22) + _pulse(t,5.93,0.23) + _pulse(t,9.7,0.33)
	var left := _pulse(t,1.2,0.4) - 0.26*_pulse(t,1.52,0.28)
	var right := _pulse(t,7.5,0.32) + 0.64*_pulse(t,7.93,0.4)
	var whiskers := 0.17*breath + 0.48*(left+right)
	# Персик на миг прикрывает рот, а затем беззвучно произносит «мяу».
	var mew := _pulse(t,3.8,0.81)
	var width := 1.0 - 0.44*mew
	var opening := 0.92 + 0.08*breath - 0.67*_pulse(t,1.94,1.18) + 0.28*mew
	if sleep:
		blink = 1.0
		left = 0.52
		right = 0.52
		width = 0.47
		opening = 0.41 + 0.19*breath
		whiskers -= 0.5
	elif scratch:
		var pull := step*step
		blink = 0.22 + 0.52*pull
		left = 0.28 + 0.37*step
		right = 0.28 - 0.37*step
		width = 1.09
		opening = 0.44 + 0.51*pull
		whiskers = 0.18 + 0.74*pull
	elif sit:
		blink = maxf(blink,_pulse(t,2.95,1.6))
		opening = 0.52 + 0.28*breath
		whiskers -= 0.2
	# Во время поглаживания и взмаха лапой улыбка всегда читается.
	blink *= 1.0-joy
	width = lerpf(width,1.14,joy)
	opening = lerpf(opening,1.19 + 0.12*sin(clock*13.0),joy)
	whiskers = lerpf(whiskers,0.88,joy)
	var height := lerpf(1.0 + 0.085*step*step + 0.29*joy,0.095,blink)
	_eyes.scale.y = height
	_eyes.position.y = 0.015 - 0.016*blink + 0.012*joy
	# WebGL Compatibility не требует параметров на экземплярах и костей.
	var night = _paint.get_shader_parameter(&"night")
	_face.set_shader_parameter(&"muzzle",Vector4(width,opening,whiskers,joy))
	_face.set_shader_parameter(&"expression",Vector4(maxf(1.0,0.78/height),
			left-0.31*joy,right-0.31*joy,night if night != null else 0.0))
