extends SceneTree
## Проверка с настоящим планировщиком, отменой, архивом и симуляцией.
const Requests = preload("res://scripts/harbor/requests.gd")
const Planner = preload("res://scripts/harbor/planner.gd")
const Archive = preload("res://scripts/harbor/archive.gd")
const Test = preload("res://tests/people_test.gd")
const D = Test.D

class TestPanel extends Node:
	var chosen := ""
	var content: VBoxContainer

	func l(ru: String, _en: String) -> String:
		return ru

	func toast(_text: String) -> void:
		pass

	func choose(kind: String) -> void:
		chosen = kind

	func sheet(_title: String, _width: float) -> VBoxContainer:
		if content:
			content.free()
		content = VBoxContainer.new()
		add_child(content)
		return content

	func _btn(text: String, callback: Callable) -> Button:
		var b := Button.new()
		b.text = text
		b.pressed.connect(callback)
		return b

	func _label(text: String, _size: int, _wrap: bool) -> Label:
		var l := Label.new()
		l.text = text
		return l

class Town extends Node:
	var ui := TestPanel.new()
	var world := Test.World.new()
	var planner := Planner.new()
	var requests := Requests.new()

	func after_edit() -> void:
		requests.check()


var town := Town.new()
var checks := 0
var errors := Test.Errors.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		push_error(msg)


func _place(kind: String, i: int) -> void:
	town.world.tool = kind
	_check(town.planner.apply(i),"Tool "+kind)
	town.planner.finish()
	town.world.tool = "hand"


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.set_environment("KOTO_SAVE","user://requests_test_unwritten.json")
	OS.add_logger(errors)
	seed(15473)
	root.add_child(town)
	var world := town.world
	var q := town.requests
	var sound := Test.Sound.new()
	var ui := Test.UI.new()
	var cam := Camera2D.new()
	for n in [sound,ui,world,town.planner,q,town.ui]:
		town.add_child(n)
	sound._sfx.clear()
	world.add_child(cam)
	world.setup(Test.Sprites.new(),sound,ui,cam)
	ui.build(world,world.spr,sound)
	world.inhabited = true
	world.new_game()
	town.planner.setup(town)
	q.setup(town)
	var c: Dictionary = world.cats[0]
	var r := q._record(c)
	q.talk(c)
	q.meet(c)
	q.talk(c)
	q.meet(c)
	_check(r.love == 2,"One conversation and one pet per day")
	world.day += 1
	q.meet(c)
	_check(r.love == 3,"Friendship on second day")
	_check(Requests.KINDS[r.wish] == "flowers","First task")
	q.accept(c)
	q.check()
	_check(r.quest == Requests.ACTIVE,"Old flower beds do not count")
	q.accept(c)
	_check(town.ui.chosen == "flowers","Open the right tool")
	var pos := Vector2i(world.mapgen.start_spot())
	var i := pos.y*D.W+pos.x
	# Пустой участок для настоящего размещения и отмены.
	for j in range(i,i+6):
		if world.objs[j] != null:
			world.remove_obj(world.objs[j])
		world.terrain[j] = D.GRASS
	world.recalc()
	_place("road",i)
	_place("flowers",i)
	_check(r.quest == Requests.READY,"Street decor counts")
	town.planner.undo()
	_check(r.quest == Requests.ACTIVE,"Undo cancels reward")
	_place("flowers",i)
	_place("road",i+1)
	var before: float = world.coins
	q.accept(c)
	q.accept(c)
	_check(r.quest == Requests.DONE and world.coins == before+25,"One reward")
	_check(town.planner.history.size() == 1,"Only paid edits locked")
	town.planner.undo()
	_check(world.objs[i+1] == null and world.objs[i].decor == "flowers","Undo preserves paid request")
	var other: Dictionary = world.cats[1]
	var second := q._record(other)
	second.wish = Requests.KINDS.find("t_sand")
	q.accept(other)
	_place("t_sand",i+2)
	_check(second.quest == Requests.READY,"Terrain request")
	q.open()
	_check(town.ui.content.get_child_count() > world.cats.size(),"Resident list")
	var archive := Archive.new(world)
	var doc: Dictionary = JSON.parse_string(archive.serialize())
	world.profile = doc.mayor
	var restored := Requests.new()
	town.add_child(restored)
	restored.setup(town)
	_check(restored._record(c).quest == Requests.DONE,"Settled request survives JSON")
	_check(restored._record(other).quest == Requests.READY,"Ready request survives JSON")
	before = world.coins
	restored.accept(other)
	_check(world.coins == before+25,"Saved reward collected")
	var names := Requests.KINDS
	for key in names:
		_check(D.DEFS.has(key),"Tool exists "+key)
	OS.remove_logger(errors)
	print("requests_test checks=",checks," errors=",errors.count)
	quit(1 if errors.count else 0)
