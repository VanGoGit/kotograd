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
		"0":
			draw_rect(Rect2(p+Vector2(-10,-3),Vector2(20,15)),Color("ffc46e"))
			draw_colored_polygon([p+Vector2(-15,-2),p+Vector2(0,-15),p+Vector2(15,-2)],Color("ee5c40"))
			draw_rect(Rect2(p+Vector2(-3,3),Vector2(6,9)),Color("854838"))
		"1":
			path(p,[Vector2(-3,13),Vector2(1,2),Vector2(1,-7)],Color("aa6436"),4.5)
			for i in 5:
				var d := Vector2.RIGHT.rotated(1.0+i*1.08)
				path(p,[Vector2(1,-5),Vector2(1,-5)+8*d,Vector2(0,1)+15*d],Color("299958"),4.5)
		"2":
			for i in [-1,1]:
				draw_line(p+Vector2(i*9,-6),p+Vector2(i*9,12),INK,3)
			for y in [-7,0,6]:
				draw_line(p+Vector2(-14,y),p+Vector2(14,y),Color("bf6637"),4.4)
		"3":
			draw_line(p,p+Vector2(0,13),Color("2da765"),4)
			for i in 6:
				draw_circle(p+Vector2(0,-3)+Vector2.RIGHT.rotated(i*PI/3)*8,5.5,Color("f45e79"),true,-1,true)
			draw_circle(p+Vector2(0,-3),5,HONEY)
		"4","5":
			draw_rect(Rect2(p+Vector2(-13,-8),Vector2(26,21)),Color("fdcb80"))
			draw_rect(Rect2(p+Vector2(-9,0),Vector2(18,9)),Color("2d6079"))
			for j in 5:
				var c := Color("158777") if key=="4" else Color("f24e4c")
				draw_rect(Rect2(p+Vector2(-15+6*j,-12),Vector2(6,11)),c if j%2==0 else PAPER)
		"6":
			draw_rect(Rect2(p+Vector2(-12,-14),Vector2(24,28)),Color("686f84"))
			for j in 3:
				draw_rect(Rect2(p+Vector2(-2,-13+j*10),Vector2(4,6)),PAPER)
		"7","8":
			for j in 2:
				var offset := 1-j*5 if key=="7" else 7-j*2
				draw_circle(p+Vector2(j*13-6,offset),10,Color("439350") if key=="7" else Color("e4a03e"))
			if key=="8":
				draw_circle(p+Vector2(7,-7),6,Color("f37944"))
		"9":
			draw_colored_polygon([p+Vector2(-16,-4),p+Vector2(0,-14),p+Vector2(16,-4)],Color("427eab"))
			for i in [-1,0,1]:
				draw_rect(Rect2(p+Vector2(i*10-2,-3),Vector2(4,13)),INK)
			draw_line(p+Vector2(-15,11),p+Vector2(15,11),INK,3)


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
	if help or game.actions.panel:
		draw_panel()
		return
	draw_header(margin,small)
	if game.item==-1:
		draw_walk(margin,small)
	else:
		draw_construction(margin,small)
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
		card(Rect2(center-86,margin+67,172,40),INK,17)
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
		chip("meet","Поговорить",center-(84 if has_door else 0),y-62,155,true)
	if has_door:
		chip("enter","Войти · "+Town.TITLES[act.building.kind],center+(81 if has_cat else 0),y-62,160,true,14)


func draw_construction(margin: float,small: bool) -> void:
	var center := width*0.5
	var total: int = game.town.item_count()
	var cols := 5 if small else total
	var gap := minf((width-20)/cols,81)
	var y := height-margin-36
	var row0 := y-(72 if small else 0)
	card(Rect2(center-gap*cols/2-4,row0-38,gap*cols+8,y-row0+76),PAPER,19)
	for i in total:
		var count := total-5 if small and i>=5 else cols
		var p := Vector2(center+gap*(i%cols-(count-1)*0.5),row0+floori(float(i)/cols)*72)
		var rect := Rect2(p-Vector2(gap*0.5-1,34),Vector2(gap-2,68))
		hits[str(i)] = rect
		if game.item==i or hover==str(i):
			card(rect,HONEY if game.item==i else Color("fae3c2"),13,false)
		draw_set_transform((p-Vector2(0,15))*unit,0,Vector2.ONE*unit*0.82)
		icon(str(i),Vector2.ZERO)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
		label(Town.NAMES[i],p+Vector2(0,12),11 if small else 12,INK,true,true)
		label(str(Town.PRICES[i])+" м.",p+Vector2(0,27),11,Color("70512d"))
	var hint := "Место — «+» или стрелки.  R — поворот" if small else "Выберите «+» или двигайте проект стрелками"
	var detail: String = game.reason if game.reason else ("Галочка — построить" if small else "R   Повернуть      E   Построить      Esc   Выйти")
	if game.town.markers.multimesh.visible_instance_count==0:
		hint = "Рядом нет свободного участка"
		detail = "Нажмите крестик и подойдите к газону" if small else "Нажмите Esc и подойдите к свободному газону"
	var w := 334 if small else 424
	var yy := row0-(148 if small else 109)
	card(Rect2(center-w/2,yy,w,55),Color("23364af2"),17,false)
	label(hint,Vector2(center,yy+22),13 if small else 14,PAPER)
	label(detail,Vector2(center,yy+42),13,HONEY if not game.reason else Color("ffac93"))
	for i in 4:
		var key: String = ["cancel","undo","rotate","ok"][i]
		if key=="undo" and game.town.placed.size()<=game.city.locked:
			continue
		var pos := Vector2(center+gap*(i-1.5),row0-66) if small else Vector2(
			center+signf(i-1.5)*(w/2+34+(52 if i in [0,3] else 0)),row0-80)
		button(key,pos)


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
				"E — войти или поговорить, F — к котику","B — стройка, 1–9 — выбрать объект",
				"WASD двигает проект, R — поворот","E — построить, Z — отменить, Esc — выйти",
				"Нажмите на казну, чтобы узнать доход"]
		"city":
			lines = ["День %d   ·   %d монет   ·   %d жителей" % [city.day,city.money,city.residents.size()],
				"Налоги +%d через %d с   ·   Вакансий %d" % [city.income(),ceili(city.DAY-city.tax_time),city.jobs-city.workers],
				"2 за жителя и 4 за рабочее место с сотрудником",
				"Сохранение недоступно" if game.storage.failed or game.storage.blocked else "Автосохранение в этом браузере"]
		"rides": lines = ["WASD — управление. Катер идёт по кругу."] if game.town.blank else ["WASD — управление. В автобусе и катере","можно просто любоваться островом."]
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
	label(title,box.position+Vector2(w*0.5,40),21,INK,true,true)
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
		label(row[1],rect.position+Vector2(14,26),14,INK,false,true)
		var text_w := font.get_string_size(row[2],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		label(row[2],rect.position+Vector2(rect.size.x-14-text_w,26),13,Color("48605e"),false)
		y += row_height
