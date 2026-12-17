extends Control
## Кнопки и подсказки в координатах интерфейса, независимо от разрешения 3D.
const INK := Color("23364a")
const PAPER := Color("fff9e9")
const HONEY := Color("ffcb51")
const ORANGE := Color("ea7946")
const SHADOW := Color("24314e3e")
const LABELS := ["Домик","Пальма","Скамейка","Клумба"]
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
	return "dismiss" if help else ""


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
	unit = minf(unit,minf(size.x/366.0,size.y/340.0))
	width = size.x/unit
	height = size.y/unit
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
	var small := width<710
	var margin := 12.0 if small else 24.0
	var center := width*0.5
	var corner := Vector2(margin,margin)
	card(Rect2(corner,Vector2(173,57)),PAPER,23)
	draw_circle(corner+Vector2(29,28),20,ORANGE,true,-1,true)
	icon("paw",corner+Vector2(29,28),PAPER)
	label("Котоград",corner+Vector2(57,27),20,INK,false,true)
	label("Мэр Персик",corner+Vector2(58,44),12,Color("657586"),false)
	var right := width-margin-22
	if not help:
		for i in 3:
			var key: String = ["help","night","map"][i]
			button(key,Vector2(right-i*53,margin+23),key=="map" and game.overview)
		if game.item==-1:
			var rect := Rect2(center-87,height-margin-55,174,55)
			hits["build"] = rect
			card(rect,Color("ffdc79") if hover=="build" else HONEY,21)
			icon("build",rect.position+Vector2(30,28))
			label("Строить",rect.position+Vector2(54,35),20,INK,false,true)
			if not small:
				var p := Vector2(margin,height-margin-40)
				card(Rect2(p,Vector2(232,40)),Color("1e3244cf"),17,false)
				label("WASD  ·  Бег     ЛКМ  ·  Идти",p+Vector2(116,25),14,PAPER)
				p.x = width-margin-219
				card(Rect2(p,Vector2(219,40)),Color("1e3244cf"),17,false)
				label("Тяните для поворота камеры",p+Vector2(109,25),13,PAPER)
		else:
			var gap := 65.0 if small else 82.0
			var y := height-margin-34
			card(Rect2(center-gap*2-5,y-37,gap*4+10,74),PAPER,20)
			for i in 4:
				var pos := Vector2(center+gap*(i-1.5),y)
				var rect := Rect2(pos-Vector2(gap*0.5-2,32),Vector2(gap-4,64))
				hits[str(i)] = rect
				if game.item==i or hover==str(i):
					card(rect,HONEY if game.item==i else Color("fae3c2"),16,false)
				icon(str(i),pos-Vector2(0,8))
				label(LABELS[i],pos+Vector2(0,22),11 if small else 13)
			for i in 4:
				var key: String = ["cancel","undo","rotate","ok"][i]
				var pos := Vector2(center+gap*(i-1.5),y-70) if small else Vector2(
					center+signf(i-1.5)*(gap*2+37+(54 if i in [0,3] else 0)),y)
				if key!="undo" or not game.town.placed.is_empty():
					button(key,pos)
			var hint := "Нажмите на + или двигайте стрелками" if small else "Щёлкните по земле или двигайте постройку клавишами WASD и стрелками"
			var detail: String = game.reason if game.reason else ("Нажмите ✓, чтобы построить" if small else "R  Повернуть      E  Построить      Esc  Выйти")
			var w := 324 if small else 590
			var yy := y-157 if small else y-108
			card(Rect2(center-w*0.5,yy,w,57),Color("23364af2"),17,false)
			label(hint,Vector2(center,yy+22),13 if small else 14,PAPER)
			label(detail,Vector2(center,yy+43),14,HONEY if not game.reason else Color("ffac93"))
		if not message.is_empty():
			var w := minf(328,width-16)
			card(Rect2(center-w/2,margin+66 if small else margin,w,38),INK,18)
			label(message,Vector2(center,margin+(91 if small else 25)),15,PAPER)
	else:
		draw_rect(Rect2(0,0,width,height),Color("17344f77"))
		var p := Vector2(center,height*0.5)
		var w := minf(480,width-18)
		card(Rect2(p-Vector2(w/2,157),Vector2(w,314)),PAPER,27)
		button("cancel",p+Vector2(w/2-32,-124))
		label("Как играть",p-Vector2(0,107),24,INK,true,true)
		var lines := ["WASD или стрелки — бежать", "Нажмите на землю, чтобы идти", "Тяните для поворота, колесо — масштаб", "M — обзор острова, N — смена света", "B — стройка, 1–4 — выбор, R — поворот", "В стройке WASD и стрелки двигают проект", "Нажмите на + и подтвердите ✓ или E", "Z — отмена постройки, Esc — выход"]
		for i in lines.size():
			label(lines[i],p+Vector2(0,i*28-64),14 if small else 16)
