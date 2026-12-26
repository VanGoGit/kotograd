extends Node
## Симуляция без сцены и рендера. Тесты сами задают KOTO_SAVE и двигают время.
const World = preload("res://scripts/harbor/simulation.gd")
const Sound = preload("res://scripts/sound.gd")


class SimulationUI extends "res://scripts/harbor/ui.gd":
	func bind(city, audio) -> void:
		world = city
		sound = audio
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
		add_child(hud)
		add_child(portraits)
		world.setup(sound, self)
		world.set_process(false)


var world := World.new()


func _ready() -> void:
	assert(OS.has_environment("KOTO_SAVE"))
	var sound := Sound.new()
	var ui := SimulationUI.new()
	add_child(world)
	add_child(sound)
	add_child(ui)
	ui.bind(world, sound)
