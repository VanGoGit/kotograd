extends Node
## Личные просьбы к мэру. Желания и дружбу между самими жителями по-прежнему
## ведёт social.gd. В архив попадают только данные профиля, без ссылок на город.
const D = preload("res://scripts/defs.gd")
const I18n = preload("res://scripts/i18n.gd")
const REWARD := 25
const KINDS := ["flowers","bench","palm","road","cafe","shop","house","t_sand","t_hill"]
const WORDS := [
	["Под окном пусто. Разобьёте клумбу?", "Could you plant a flower bed under my window?"],
	["По пути на пляж негде присесть. Поставите скамейку?", "Could we have a bench on the way to the beach?"],
	["В полдень хочется тени. Посадите пальму?", "A palm tree would give us some shade at noon."],
	["Давайте проложим ещё одну улицу.", "Can we have another street?"],
	["Мечтаю о молочном латте. Откроете котокафе?", "I'd love a milk latte. Could we have a cat café?"],
	["Мне нужен новый клубок. Откроете магазин?", "I need more yarn. Could you open a shop?"],
	["Друзья с материка ищут жильё. Построите домик?", "My mainland friends need a place to live. Could you build a house?"],
	["Котята хотят лепить замки. Насыпьте песка!", "The kittens want to build castles. Could you add some sand?"],
	["С холма было бы видно море. Насыплете холм?", "I'd like to see the sea from a hill. Could you make one?"],
]
enum { OFFER, ACTIVE, READY, DONE }

var stage
var world
var ui
var records := {}
var previous := {}
var last_stroke = null
var completed_by := {}


func setup(game) -> void:
	stage = game
	world = stage.world
	ui = stage.ui
	var saved = world.profile.get("requests")
	records = {}
	world.profile["requests"] = records
	for c in world.cats:
		var id := str(c.id)
		if saved is Dictionary and saved.has(id):
			records[id] = _clean(c,saved[id])
	previous = _snapshot()
	check()


func _number(value, fallback: int, maximum: int) -> int:
	if typeof(value) in [TYPE_INT,TYPE_FLOAT] and value >= 0 and value <= maximum:
		return int(value)
	return fallback


func _clean(c: Dictionary, data) -> Dictionary:
	var source: Dictionary = data if data is Dictionary else {}
	return {
		"love":_number(source.get("love"),0,3),
		"talk_day":_number(source.get("talk_day"),0,world.day),
		"pet_day":_number(source.get("pet_day"),0,world.day),
		"wish":_number(source.get("wish"),posmod(int(c.id)-1,KINDS.size()),KINDS.size()-1),
		"quest":_number(source.get("quest"),OFFER,DONE),
		"site":_number(source.get("site"),-1,D.W*D.H-1)
	}


func _record(c: Dictionary) -> Dictionary:
	var id := str(c.id)
	if not records.has(id):
		records[id] = _clean(c,{})
	return records[id]


func _bond(c: Dictionary, field: String) -> void:
	var r := _record(c)
	if r[field] != world.day:
		r[field] = world.day
		r.love = mini(3,r.love+1)


func meet(c: Dictionary) -> void:
	# Поглаживание уже сделал cats_ai.pet_cat, второй раз его не считаем.
	_bond(c,"pet_day")


func talk(c: Dictionary) -> void:
	_bond(c,"talk_day")


func _snapshot() -> Dictionary:
	# Запоминаем только нужные типы, один раз на все одинаковые просьбы.
	var tiles := {}
	for c in world.cats:
		var r = records.get(str(c.id))
		if r != null and r.quest in [ACTIVE,READY]:
			tiles[KINDS[r.wish]] = {}
	if tiles.is_empty():
		return tiles
	var sand := tiles.has("t_sand")
	var hill := tiles.has("t_hill")
	for i in world.objs.size():
		var o = world.objs[i]
		if o != null and o.i == i:
			if tiles.has(o.t):
				tiles[o.t][i] = true
			if o.has("decor") and tiles.has(o.decor):
				tiles[o.decor][i] = true
		if sand and world.terrain[i] == D.SAND:
			tiles.t_sand[i] = true
		if hill and world.terrain[i] == D.HILL:
			tiles.t_hill[i] = true
	return tiles


func check() -> void:
	var history: Array = stage.planner.history
	var top = null if history.is_empty() else history.back()
	# При отмене сноса вернулось старое здание. Новую просьбу оно не закрывает.
	var undo := last_stroke != null and not is_same(last_stroke,top) and not history.any(func(s): return is_same(s,last_stroke))
	last_stroke = top
	var now := _snapshot()
	for c in world.cats:
		var id := str(c.id)
		var r = records.get(id)
		if r == null or r.quest not in [ACTIVE,READY]:
			continue
		var kind: String = KINDS[r.wish]
		var current: Dictionary = now[kind]
		if r.quest == READY:
			if current.has(r.site):
				continue
			r.quest = ACTIVE
			r.site = -1
			completed_by.erase(id)
		if undo:
			continue
		var old: Dictionary = previous.get(kind,{})
		for i in current:
			if not old.has(i):
				r.quest = READY
				r.site = i
				if top != null:
					completed_by[id] = top
				ui.toast(ui.l("Вернитесь за наградой • %s","Ready to collect • %s")%I18n.cat(c.name))
				break
	previous = now


func caption(c: Dictionary) -> String:
	var r := _record(c)
	match r.quest:
		OFFER: return ui.l("Принять просьбу","Accept request")
		ACTIVE: return ui.l("Построить","Build")+" · "+tr(D.def(KINDS[r.wish]).name)
		READY: return ui.l("Получить %d монет","Collect %d coins")%REWARD
	return ui.l("Выполнено","Complete")


func details(c: Dictionary) -> String:
	var r := _record(c)
	var words: Array = WORDS[r.wish]
	var relation: String = ui.l("Дружба с мэром %d/3","Mayor friendship %d/3")%r.love
	var message: String = ui.l(words[0],words[1])
	match r.quest:
		ACTIVE: message += " "+ui.l("Жду новостей!","Let me know when it's ready!")
		READY: message = ui.l("Получилось! Спасибо за помощь.","It's ready! Thanks for helping.")
		DONE: message = ui.l("Спасибо, мэр!","Thank you, Mayor!")
	return relation+"\n"+message


func accept(c: Dictionary) -> void:
	if not world.cats.any(func(other): return is_same(c,other)):
		return
	var r := _record(c)
	match r.quest:
		OFFER:
			r.quest = ACTIVE
			previous = _snapshot()
			ui.toast(ui.l("Просьба принята","Request accepted"))
		ACTIVE:
			ui.choose(KINDS[r.wish])
		READY:
			check()
			if r.quest != READY:
				return
			r.quest = DONE
			r.love = mini(3,r.love+2)
			world.coins += REWARD
			# Как в Civic, нельзя получить и награду, и возврат за постройку.
			# Более поздние несвязанные правки остаются в истории.
			var id := str(c.id)
			if completed_by.has(id):
				var history: Array = stage.planner.history
				for i in history.size():
					if is_same(history[i],completed_by[id]):
						for j in i+1:
							history.pop_front()
						break
				completed_by.erase(id)
				last_stroke = null if history.is_empty() else history.back()
			world.hearts_at(world.cats_ai.cat_pos(c)+Vector2(0,-12),4)
			world.sound.play("chime")
			ui.toast(ui.l("Спасибо от %s!  +%d монет","%s says thanks!  +%d coins")%[I18n.cat(c.name),REWARD])


func _act(c: Dictionary) -> void:
	var building: bool = _record(c).quest == ACTIVE
	accept(c)
	if not building:
		open()


func open() -> void:
	var box: VBoxContainer = ui.sheet(ui.l("Просьбы жителей","Resident requests"),394.0)
	if world.cats.is_empty():
		box.add_child(ui._label(ui.l("Постройте домик, чтобы приехали первые соседи.","Build a house to welcome your first neighbours."),16,true))
		return
	box.add_child(ui._label(ui.l("За каждую просьбу мэр получает %d монет. Начинайте стройку после принятия просьбы.","Earn %d coins for each request. Accept a request before building.")%REWARD,15,true))
	for state in [READY,ACTIVE,OFFER,DONE]:
		for c in world.cats:
			var r := _record(c)
			if r.quest != state:
				continue
			box.add_child(HSeparator.new())
			box.add_child(ui._label(I18n.cat(c.name),17,true))
			box.add_child(ui._label(details(c),15,true))
			if state != DONE:
				box.add_child(ui._btn(caption(c),_act.bind(c)))
