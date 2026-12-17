extends Control
## Кнопки и подсказки в координатах интерфейса, независимо от разрешения 3D.
const INK := Color("23364a")
const PAPER := Color("fff9e9")
const HONEY := Color("ffcb51")
const ORANGE := Color("ea7946")
const SHADOW := Color("24314e3e")
const Town = preload("res://scripts/island/town.gd")
const Civic = preload("res://scripts/island/civic.gd")
var game
var hits := {}
var font := FontVariation.new()
var heavy := FontVariation.new()
var hover := ""
var message := ""
var remaining := 0.0
var help := false
var unit := 1.0
var width: float
var height: float


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.5
	heavy.base_font = ThemeDB.fallback_font
	heavy.variation_embolden = 1.2


func _process(delta: float) -> void:
	if remaining>0:
		remaining -= delta
		if remaining<=0:
			message = ""
			queue_redraw()


func toast(s: String) -> void:
	message = s
	remaining = 2.15
	queue_redraw()


func hit(p: Vector2) -> String:
	for key in hits:
		if hits[key].has_point(p/unit):
			return key
	return "dismiss" if help or game.actions.panel else ""


func label(s: String, p: Vector2, pixels := 16, tint := INK, center := true, bold := false) -> void:
	var f := heavy if bold else font
	if center:
		p.x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x*0.5
	draw_string(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,tint)


func card(rect: Rect2, tint: Color, r := 22, shadow := true) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(r)
	if shadow:
		style.shadow_color = SHADOW
		style.shadow_size = 5
		style.shadow_offset = Vector2(0,4)
	draw_style_box(style,rect)


func path(p: Vector2, pts: Array, tint: Color, thick := 2.6) -> void:
	var points := PackedVector2Array()
	for v in pts:
		points.append(p+v)
	draw_polyline(points,tint,thick,true)


func icon(key: String, p: Vector2, tint := INK) -> void:
	match key:
		"paw":
			draw_circle(p+Vector2(0,4),7,tint,true,-1,true)
			for i in 4:
				var a := (i-1.5)*0.781
				draw_circle(p+Vector2(sin(a)*12,-cos(a)*11),3.49,tint,true,-1,true)
		"map":
			path(p,[Vector2(-11,-9),Vector2(-4,-12),Vector2(4,-8),Vector2(11,-11),Vector2(11,9),Vector2(4,12),Vector2(-4,8),Vector2(-11,11),Vector2(-11,-9)],tint,2.1)
			for i in [-1,1]:
				path(p,[Vector2(4*i,-10+2*i),Vector2(4*i,10+2*i)],tint,2.1)
		"night":
			if not game.night:
				draw_circle(p,10,tint,true,-1,true)
				draw_circle(p+Vector2(5,-4),8.7,HONEY if hover=="night" else PAPER,true,-1,true)
				draw_circle(p+Vector2(7,-7),2,tint,true,-1,true)
			else:
				draw_circle(p,6,ORANGE)
				for i in 8:
					var d := Vector2.RIGHT.rotated(i*PI/4)
					draw_line(p+d*8,p+d*12,ORANGE,2.4,true)
		"help": label("?",p+Vector2(0,8),23,tint,true,true)
		"music":
			draw_circle(p+Vector2(-7,7),4.6,tint,true,-1,true)
			draw_circle(p+Vector2(6,4),4.6,tint,true,-1,true)
			path(p,[Vector2(-4,7),Vector2(-4,-7),Vector2(9,-10),Vector2(9,4)],tint,3)
			draw_line(p+Vector2(-4,-4),p+Vector2(9,-7),tint,2.4,true)
			if not game.music.audible():
				draw_line(p+Vector2(-12,-12),p+Vector2(12,12),Color("e15547"),3,true)
		"build":
			path(p,[Vector2(-10,10),Vector2(5,-5)],tint,5.5)
			path(p,[Vector2(-4,-7),Vector2(1,-10),Vector2(12,1)],tint,6)
		"cancel":
			path(p,[Vector2(-7,-7),Vector2(7,7)],tint)
			path(p,[Vector2(-7,7),Vector2(7,-7)],tint)
		"undo","rotate":
			draw_arc(p,9,-2.81,PI*0.824,32,tint,2.6,true)
			path(p,[Vector2(-10,-11),Vector2(-10,-2),Vector2(-2,-4)],tint)
		"ok": path(p,[Vector2(-10,0),Vector2(-3,7),Vector2(10,-7)],tint,3.8)


func button(key: String, center: Vector2, active := false) -> void:
	var rect := Rect2(center-Vector2.ONE*22,Vector2.ONE*44)
	hits[key] = rect
	var tint := HONEY if active or key==hover else PAPER
	if key=="ok":
		tint = Color("7fe3aa") if game.reason.is_empty() else Color("f5ac99")
	card(rect,tint,17)
	icon(key,center)


func _draw() -> void:
	if not game or size.x<1:
		return
	hits.clear()
	unit = clampf(minf(size.x/1130.0,size.y/710.0),0.94,1.52)
	unit = minf(unit,minf(size.x/372.0,size.y/408.0))
	width = size.x/unit
	height = size.y/unit
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
	var small := width<795
	var margin := 12.0 if small else 22.0
	var center := width*0.5
	if game.actions.panel=="catalog":
		game.book.draw()
		return
	if help or game.actions.panel:
		draw_panel()
		return
	draw_header(margin,small)
	if game.item==-1:
		draw_walk(margin,small)
	else:
		draw_construction(margin)
	if not message.is_empty():
		var w := minf(384,width-16)
		var y := margin+66 if width<1160 else margin+10
		card(Rect2(center-w*0.5,y,w,38),INK,18)
		label(message,Vector2(center,y+25),14,PAPER)
	if game.stick_id>=0:
		var at: Vector2 = game.stick_center/unit
		draw_circle(at,51,Color("28496477"))
		draw_circle(at+game.joystick*36,21,PAPER)


func draw_header(margin: float, small: bool) -> void:
	var city = game.city
	var origin := Vector2(margin,margin)
	var w := 199 if small else 353
	var rect := Rect2(origin,Vector2(w,56))
	hits["city"] = rect
	card(rect,PAPER,21)
	var time := "%02d:%02d" % [int(city.hour),int(city.hour*60)%60]
	if not small:
		draw_circle(origin+Vector2(29,28),20,ORANGE,true,-1,true)
		icon("paw",origin+Vector2(29,28),PAPER)
		label(game.storage.slot_name(game.storage.slot),origin+Vector2(58,26),18,INK,false,true)
		label("День %d   ·   %s" % [city.day,time],origin+Vector2(58,44),12,Color("637085"),false)
		origin.x += 169
		draw_line(origin+Vector2(0,12),origin+Vector2(0,44),Color("eadaa9"),1.5)
	var coin := origin+Vector2(22,27)
	draw_circle(coin,12,Color("dd8828"),true,-1,true)
	draw_circle(coin,9,HONEY,true,-1,true)
	draw_line(coin-Vector2(0,5),coin+Vector2(0,5),Color("c97819"),3)
	label(str(city.money),origin+Vector2(40,31 if small else 35),18,INK,false,true)
	icon("paw",origin+Vector2(121,26),ORANGE)
	label(str(city.residents.size()),origin+Vector2(142,31 if small else 35),18,INK,false,true)
	if small:
		label("День %d   ·   %s" % [city.day,time],origin+Vector2(98,49),11)
	for i in 3:
		var key: String = ["help","night","map"][i]
		if key=="map" and game.rooms.active:
			continue
		button(key,Vector2(width-margin-22-i*50,margin+26),key=="map" and game.overview)
	if not small:
		chip("maps","Карты",width-margin-(261 if game.has_classic else 199),margin+26,94)
		if game.music:
			button("music",Vector2(width-margin-(338 if game.has_classic else 276),margin+26))
	elif message.is_empty():
		chip("maps","Карты",margin+45,margin+80,90)
		if game.music:
			button("music",Vector2(margin+120,margin+80))
	if game.has_classic and game.item<0 and not game.rooms.active and not game.transport.mode:
		if width>=440:
			chip("classic","2D",width-margin-178,margin+26,56)
		elif message.is_empty():
			chip("classic","2D",width-margin-28,margin+80,56)
	if not small and game.item<0 and not game.rooms.active and not game.transport.mode:
		var p := Vector2(margin,margin+67)
		var text := "+%d за день   ·   %d/%d рабочих мест" % [city.income(),city.workers,city.jobs]
		card(Rect2(p,Vector2(252,32)),Color("20364ad9"),14,false)
		label(text,p+Vector2(126,21),13,PAPER)


func chip(key: String, title: String, x: float, y: float, w: float, main := false, pixels := 15) -> void:
	var rect := Rect2(x-w/2,y-22,w,44)
	hits[key] = rect
	card(rect,HONEY if main or hover==key else PAPER,16)
	if key=="jump":
		path(Vector2(x,y),[Vector2(-9,-1),Vector2(0,-10),Vector2(9,-1)],INK,3)
		draw_line(Vector2(x,y-10),Vector2(x,y+7),INK,3,true)
		draw_line(Vector2(x-8,y+11),Vector2(x+8,y+11),INK,2,true)
	else:
		label(title,Vector2(x,y+5),pixels,INK,true,main)


func draw_walk(margin: float, small: bool) -> void:
	var center := width*0.5
	var y := height-margin-23
	var act = game.actions
	if game.rooms.active:
		var room: String = game.rooms.kind
		card(Rect2(center-161,margin+67,322,40),INK,17)
		label(Town.TITLES[room],Vector2(center,margin+94),19,PAPER,true,true)
		if room in ["hall","shop"]:
			chip("exit","На улицу",center-92,y,130)
			chip("decor" if room=="hall" else "wardrobe","Обставить" if room=="hall" else "Гардероб",center+71,y,177,true)
		else:
			chip("exit","На улицу",center,y,151,true)
		return
	if game.transport.mode:
		chip("walk","Выйти  ·  "+game.actions.RIDES[game.transport.mode],center,y,236,true)
		return
	if small:
		chip("guide","Куда",center-143,y,60,false,13)
		chip("rides","Ехать",center-75,y,66,false,13)
		chip("build","Строить",center+9,y,92,true,14)
		chip("tasks","Дела",center+93,y,62,false,13)
		chip("jump","",center+153,y,44)
	else:
		chip("guide","Куда пойти",center-236,y,139)
		chip("rides","Транспорт",center-96,y,126)
		var rect := Rect2(center-22,y-26,161,52)
		hits["build"] = rect
		card(rect,Color("ffdf80") if hover=="build" else HONEY,19)
		icon("build",rect.position+Vector2(28,27))
		label("Строить",rect.position+Vector2(52,33),19,INK,false,true)
		chip("tasks","Просьбы",center+207,y,115)
		chip("jump","",center+299,y,49)
	if game.overview:
		return
	if game.city.orders.size()>0:
		chip("pier","Встретить на причале",center,y-116,212,true,14)
	var has_cat: bool = act.nearby>=0
	var has_door: bool = not act.building.is_empty()
	if game.city.residents.is_empty() and game.city.orders.is_empty() and not has_door:
		chip("first_house","Построить первый дом  ·  65",center,y-62,260,true,14)
	if has_cat:
		chip("meet","Поговорить",center-((84 if small else 133) if has_door else 0),y-62,155,true)
	if has_door:
		var name_text: String = Town.TITLES[act.building.kind]
		var prefix := "" if act.building.built else "Войти · "
		var label_w := (164 if has_cat else 302) if small else 300
		var text_size := 15
		while heavy.get_string_size(prefix+name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x>label_w-10 and text_size>10:
			text_size -= 1
		chip("enter",prefix+name_text,center+((81 if small else 104) if has_cat else 0),y-62,label_w,true,text_size)


func draw_construction(margin: float) -> void:
	var small := width<950
	var center := width*0.5
	var kind: String = Town.ITEMS[game.item]
	var yy := height-margin-23
	var w := 344 if small else 440
	var y := yy-99 if small else yy-39
	var title: String = "%s   ·   %d монет" % [Town.NAMES[game.item],Town.PRICES[game.item]]
	var detail: String = game.reason
	if detail.is_empty():
		detail = "Нажмите «+», затем галочку" if small else "Выберите «+» или двигайте стрелками   ·   R поворот   ·   E строить"
	if game.town.markers.multimesh.visible_instance_count==0:
		var note := Town.Catalog.requirement(kind)
		if Town.Catalog.data(kind).has("need_water") and not (Town.Catalog.data(kind).has("wonder") and game.town.has_venue(kind)):
			chip("coast","К свободному берегу",center,y-30,209,true)
			detail = "Нужен участок у моря или пруда"
		elif note and not game.reason.begins_with("Уже") and not game.reason.begins_with("Мэрия"):
			detail = note+"   ·   Esc — выйти"
		elif not detail:
			detail = "Здесь нет места, подойдите ближе"
	hud_hint(title,detail,center,y,w)
	chip("build","Каталог",center-120 if small else center-w/2-67,yy,104,true)
	for i in 4:
		var key: String = ["cancel","undo","rotate","ok"][i]
		if key=="undo" and game.town.placed.size()<=game.city.locked:
			continue
		var x := center-38+i*59 if small else center+w/2+32+(i-2)*51
		if not small and i<2:
			x = center-w/2-153-(1-i)*51
		button(key,Vector2(x,yy))


func hud_hint(title: String, detail: String, center: float, y: float, w: int) -> void:
	card(Rect2(center-w/2,y,w,68),Color("23364af2"),17,false)
	var pixels := 17
	while heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>w-16:
		pixels -= 1
	label(title,Vector2(center,y+28),pixels,PAPER,true,true)
	pixels = 13
	while font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>w-14:
		pixels -= 1
	label(detail,Vector2(center,y+51),pixels,HONEY if not game.reason else Color("ffac93"))


func draw_panel() -> void:
	var act = game.actions
	var city = game.city
	var panel: String = "help" if help else act.panel
	var titles := {"help":"Как играть","chat":"","city":"Городская казна","rides":"Транспорт",
		"guide":"Куда пойти","tasks":"Просьбы жителей","wardrobe":"Гардероб","decor":"Кабинет мэра","music":"Музыка","tracks":"Выбор трека"}
	var title: String = titles.get(panel,"Котоград")
	var lines := []
	var rows: Array = [] if help else act.rows()
	match panel:
		"music":
			var track: String = "По времени суток" if game.music.track=="auto" else game.music.track_name()
			lines = [track, "Громкость  %d%%" % roundi(game.music.music_vol*100)]
		"maps":
			title = "Мои карты"
			lines = ["На новом острове будут только мэр и причал.","Каждая карта сохраняется отдельно."]
		"classic":
			title = "Котоград в 2D"
			lines = ["У каждой версии свой город и свои сохранения."]
		"help":
			lines = ["WASD, стрелки или клик по земле — идти","Shift — ускорение, пробел — прыжок",
				"Тяните для поворота, колесо — масштаб","На телефоне ведите пальцем внизу слева",
				"K — мои карты, M — обзор, N — свет, P — музыка","G — маршруты, T — транспорт, J — просьбы",
				"E — войти или поговорить, F — к котику","B — каталог, 1–9 и 0 — быстрая стройка",
				"WASD двигает проект, R — поворот","E — построить, Z — отменить, Esc — выйти",
				"Нажмите на казну, чтобы узнать доход"]
		"city":
			lines = ["День %d   ·   %d монет   ·   %d жителей" % [city.day,city.money,city.residents.size()],
				"Налоги +%d через %d с   ·   Вакансий %d" % [city.income(),ceili(city.DAY-city.tax_time),city.jobs-city.workers],
				"2 за жителя, 4 за работу и %d за здания" % city.bonus,
				"Сохранение недоступно" if game.storage.failed or game.storage.blocked else "Автосохранение в этом браузере"]
		"rides": lines = ["WASD — управление. Катер идёт по кругу."] if game.town.blank else ["WASD — управление. В автобусе и катере","можно просто любоваться островом."]
		"places","stops":
			title = "Куда едем?" if panel=="stops" else "Адреса острова"
			lines = ["Справа указаны координаты участка"]
		"venue":
			var v: Dictionary = act.inspected
			title = Town.TITLES[v.kind]
			var features := Town.Catalog.features(v.kind,v.level)
			if features:
				lines.append(features)
			if Town.Catalog.next_cost(v.kind,v.level):
				var extra := "место для жильца" if Town.Catalog.housing(v.kind) else ("рабочее место" if Town.Catalog.positions(v.kind) else "")
				lines.append("Улучшение даёт +2 монеты в день"+(" и "+extra if extra else ""))
			if v.kind in ["station","platform"] and not act.stops:
				lines.append("Соедините две остановки рельсами")
			if v.kind in ["metro","airport","helipad","boatdock","marina"] and not act.stops:
				lines.append("Для поездок нужен второй пункт")
			lines.append("В казне %d монет" % city.money)
		"guide": lines = ["Персик сам дойдёт до выбранного места."]
		"chat":
			var r = city.residents[act.person]
			title = r.title
			lines = [r.job+("   ·   Друг" if r.love>=3 else "")]
			if r.quest in [0,1]:
				lines.append(Civic.WISHES[r.wish])
			elif r.quest==2:
				lines.append("Как здорово получилось! Вот ваша награда.")
			else:
				lines.append("Спасибо, мэр! Приятно видеть вас снова.")
		"tasks": lines = ["Жители приплывают после постройки дома."] if city.residents.is_empty() else ["Выберите жителя, чтобы подойти к нему."]
		"wardrobe","decor": lines = ["В казне %d монет" % city.money]
	if act.notice and not help:
		lines.append(act.notice)
	var w := minf(456,width-20)
	var row_height := minf(48.0,(height-90-lines.size()*25)/maxi(rows.size(),1))
	var h := 82+lines.size()*25+rows.size()*row_height
	var box := Rect2((width-w)*0.5,(height-h)*0.5,w,h)
	draw_rect(Rect2(0,0,width,height),Color("142d4f77"))
	card(box,PAPER,25)
	button("cancel",box.position+Vector2(w-33,32))
	var title_size := 21
	while heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>w-104:
		title_size -= 1
	label(title,box.position+Vector2(w*0.5,40),title_size,INK,true,true)
	var y := box.position.y+73
	for s in lines:
		var pixels := 15 if w>405 else 13
		while font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>w-22 and pixels>10:
			pixels -= 1
		label(s,Vector2(width*0.5,y),pixels,Color("415773"))
		y += 25
	for row in rows:
		var rect := Rect2(box.position.x+17,y-5,w-34,row_height-6)
		hits[row[0]] = rect
		card(rect,HONEY if hover==row[0] or row[0]=="new_map" else Color("f6e8cd"),13,false)
		var text_w := font.get_string_size(row[2],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		var px := 14
		while heavy.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x-34-text_w and px>10:
			px -= 1
		var baseline := rect.size.y*0.5+5
		label(row[1],rect.position+Vector2(14,baseline),px,INK,false,true)
		label(row[2],rect.position+Vector2(rect.size.x-14-text_w,baseline),13,Color("48605e"),false)
		y += row_height
