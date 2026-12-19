extends Control
## Waterfront wayfinding signs. Pixel art from the city atlas is always drawn
## at integer scale, including the small status symbols and map swatches.
const D = preload("res://scripts/defs.gd")
const SEA := Color("163d49")
const TEAL := Color("156a68")
const MINT := Color("b3ede3")
const FOAM := Color("fff7de")
const CORAL := Color("ed704a")
const SUN := Color("ffcd64")
const SHADE := Color("15354852")
var ui
var g
var w
var font: Font
var hits := []
var armed := ""
var stamp := -1
var chart: Texture2D
var chart_pos := Rect2()
var timer := 0.0


func setup(host) -> void:
	ui = host
	g = ui.stage
	w = ui.world
	font = host.ui_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(dt: float) -> void:
	timer += dt
	if timer >= 0.085:
		timer = 0
		queue_redraw()


func hit(p: Vector2) -> String:
	for button in hits:
		if button[0].has_point(p):
			return button[1]
	return ""


func _has_point(p: Vector2) -> bool:
	return hit(p) != ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			armed = hit(e.position)
		elif armed != "" and hit(e.position) == armed:
			var action := armed
			armed = ""
			ui._click()
			if action == "chart":
				var uv: Vector2 = (e.position-chart_pos.position)/chart_pos.size
				g.show_at(uv*Vector2(D.W,D.H)*16)
			else:
				ui.action(action)
		queue_redraw()
	elif e is InputEventMouseMotion:
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		armed = ""
		queue_redraw()


func panel(r: Rect2, col: Color) -> void:
	var shadow := Rect2(r.position+Vector2(1,3),r.size)
	draw_rect(shadow.grow_individual(-2,0,-2,0),SHADE)
	draw_rect(r.grow_individual(0,-3,0,-3),col)
	draw_rect(Rect2(r.position+Vector2(3,0),Vector2(r.size.x-6,3)),col)
	draw_rect(Rect2(r.position+Vector2(3,r.size.y-3),Vector2(r.size.x-6,3)),col)


func label(txt: String, p: Vector2, height: int, color: Color, width := -1.0, center := false) -> void:
	draw_string(font,p.round(),txt,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,height,color)


func art(texture: Texture2D, center: Vector2, extent: float) -> void:
	var side := texture.get_size()
	side *= extent / maxf(side.x,side.y)
	draw_texture_rect(texture,Rect2((center-side/2).round(),side.round()),false)


func key(r: Rect2, action: String, caption: String, color := SEA, icon = null, height := 15) -> void:
	hits.append([r,action])
	if r.has_point(get_local_mouse_position()):
		color = color.lightened(0.13)
	panel(r,color)
	var offset := 0
	if icon != null:
		offset = 24
		art(icon,Vector2(r.position.x+20,r.get_center().y),22)
	label(caption,Vector2(r.position.x+offset,r.get_center().y+height*0.36),height,FOAM if color.get_luminance() < 0.42 else SEA,r.size.x-offset,true)


func _draw() -> void:
	if ui == null or not g.started:
		return
	hits.clear()
	if ui.build_hidden:
		key(Rect2(10,size.y-52,42,42),"show","",SEA,ui.spr.icons.paw)
		return
	var small := size.x < 740
	var short := size.y < 480
	var left := 10.0 if small else 18.0
	var right := size.x-left
	var y := 10.0 if small else 16.0
	var h := 40.0 if small else 48.0
	var time: float = w.hour()
	var day: String = ui.l("День ","Day ")+str(w.day)
	var clock := "%02d:%02d" % [int(time),floori(time*6)%6*10]
	var brand := 144.0 if small else 196.0
	var r := Rect2(left,y,brand,h)
	hits.append([r,"menu"])
	panel(r,SEA)
	for i in 3:
		draw_rect(Rect2(left+12,y+h/2-7+i*6,16 if i != 1 else 12,2),FOAM)
	label(tr(w.city_name),Vector2(left+40,y+h/2-2),15 if small else 18,FOAM,brand-44)
	label(day+"   "+clock,Vector2(left+40,y+h/2+14),12,MINT,brand-42)
	key(Rect2(right-50,y,50,h),"speed",[ui.l("Стоп","II"),"1×","2×","3×"][w.speed],SUN)
	var vals := ["∞" if w.unlimited else ui._fmt(w.coins),ui._fmt(w.food),str(w.cats.size()),str(w.economy.employed_count()),str(int(w.happy))+"%"]
	var icons: Dictionary = ui.spr.icons
	var marks := [icons.coin,icons.fish,icons.cat,icons.briefcase,icons.heart]
	var group := minf(520.0,right-left-brand-68)
	var x := left+brand+7
	if small:
		key(Rect2(x,y,group,h),"stats",vals[0],FOAM,icons.coin)
	else:
		var col := group/5
		panel(Rect2(x,y,group,h),FOAM)
		hits.append([Rect2(x,y,group,h),"stats"])
		for i in 5:
			var xx := x+i*col
			if i:
				draw_rect(Rect2(xx,y+11,1,h-22),Color("decfae"))
			art(marks[i],Vector2(xx+17,y+h/2),19)
			label(vals[i],Vector2(xx+32,y+h/2+5),14,SEA,col-33)
		if right-50-(x+group) >= 136:
			key(Rect2(right-180,y,124,h),"music",ui.l("Радио","Radio") if g.music.audible() else ui.l("Тихо","Muted"),TEAL,icons.paw)
	if not ui.zen and not short and not g.rooms.active and (not small or w.info_target == null):
		var ev = w.events.active
		var goal: Dictionary = w.goals.quest()
		if ev != null or not goal.is_empty():
			var event := ev != null
			var line := tr(ev.name if event else goal.name)
			var count : String = str(ceili(ev.left))+ui.l(" ч"," h") if event else "%d/%d" % [w.goals.progress(goal,w.goals.metrics()),goal.n]
			var tag := Rect2(left,y+h+7,minf(279,size.x-2*left),33)
			panel(tag,TEAL)
			hits.append([tag,"event" if event else "goals"])
			art(ui.spr.small.star,tag.position+Vector2(16,16),15)
			label(line,tag.position+Vector2(30,22),13,FOAM,tag.size.x-84)
			label(count,tag.end-Vector2(49,11),12,SUN,45,true)
	if g.overview and not small and not short and w.info_target == null:
		draw_map(Vector2(right-170,y+h+9))
	if g.controls.stick >= 0:
		var p: Vector2 = g.controls.base/ui.scale.x
		draw_circle(p,41,Color(SEA,0.42))
		draw_circle(p+g.controls.pad*26,18,FOAM)
	var height := 44.0 if small else 50.0
	var yy := size.y-height-left
	var row := []
	if g.rooms.active:
		row = [["leave",ui.l("На улицу","Outside"),SEA],["room_menu",ui.l("Занятия","Activities"),SUN],["outfit",ui.l("Наряды","Outfits"),SEA]]
		if g.rooms.kind == "hall":
			row.append(["furnish",ui.l("Мебель","Furniture"),TEAL])
		if not w.mobile and g.rooms.selected < 0 and not ui.busy():
			var mouse := get_local_mouse_position()
			var hovered: int = g.rooms.pick(get_viewport().get_mouse_position())
			if hovered >= 0 and mouse.y > y+h and mouse.y < yy-45:
				var tip: String = g.rooms.caption(hovered)
				var length := minf(size.x-2*left,font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+28)
				var at := Vector2(clampf(mouse.x-length/2,left,right-length),maxf(y+h+3,mouse.y-43))
				panel(Rect2(at,Vector2(length,30)),SEA)
				label(tip,at+Vector2(0,20),14,FOAM,length,true)
		var use: bool = g.rooms.selected >= 0 or g.rooms.nearby() >= 0
		if use:
			var caption: String = g.rooms.prompt()
			if not w.mobile:
				caption = "E   ·   "+caption
			var length := minf(282,size.x-2*left)
			key(Rect2((size.x-length)*0.5,yy-47,length,40),"room_use",caption,TEAL,null,14)
		elif not short:
			var length := minf(354,size.x-2*left)
			var hint := Rect2((size.x-length)*0.5,yy-39,length,31)
			panel(hint,FOAM)
			label(ui.l("Нажмите на мебель или выберите занятие","Tap furniture or choose an activity"),hint.position+Vector2(0,21),14,SEA,length,true)
	elif g.planner.active():
		var p = g.planner
		row = [["confirm",ui.l("Снести","Remove") if w.tool=="bulldoze" else ui.l("Поставить","Place"),SUN],["rotate",ui.l("Повернуть","Rotate"),TEAL],["undo",ui.l("Отмена","Undo"),SEA],["back",ui.l("Выйти","Exit"),SEA]]
		var info := tr(D.def(w.tool).name)
		if p.status.get("ok",false):
			if p.status.get("cost",0)>0:
				info += "   ·   "+str(p.status.cost)
		else:
			info += "   ·   "+str(p.status.get("reason",ui.l("Выберите место","Select a site")))
		var width := minf(525,size.x-2*left)
		var bar := Rect2((size.x-width)/2,yy-43,width,36)
		if not p.status.get("ok",false) and not p.brush():
			bar.size.x -= 90
			key(Rect2(bar.end.x+4,bar.position.y,86,36),"fit",ui.l("Найти","Find"),TEAL,null,14)
		panel(bar,FOAM)
		hits.append([bar,"build"])
		art(ui.spr.tool_texture(w.tool),bar.position+Vector2(22,18),26)
		label(info,bar.position+Vector2(42,23),14,SEA,bar.size.x-52)
	elif g.mobility.mode != "":
		row = [["off",ui.l("Сойти","Get off"),SUN],["rides",ui.l("Транспорт","Rides"),SEA],["map",ui.l("Обзор","Map"),TEAL]]
	else:
		row = [["build",ui.l("Строить","Build"),SUN],["map",ui.l("К мэру","Mayor") if g.overview else ui.l("Обзор","Map"),SEA],["rides",ui.l("Ехать","Ride"),SEA]]
		if w.info_target == null and not g.overview and w.follow_cat == null:
			var i: int = w.cats_ai.mayor_spot if g.activity.kind != "" else g.activity.nearest()
			if i >= 0:
				var caption: String = ui.spot_caption(i)
				if not w.mobile:
					caption = "E   ·   "+caption
				if g.mayor.resting == "bench" and not w.cats.is_empty() and w.cats_ai.can_invite(i):
					var pair := minf(316,size.x-2*left)
					var bx := (size.x-pair)/2
					key(Rect2(bx,yy-49,pair*0.4-2,42),"activity",caption,TEAL,null,14)
					key(Rect2(bx+pair*0.4+2,yy-49,pair*0.6-2,42),"invite",ui.l("Позвать котика","Invite a cat"),SUN,icons.cat,14)
				else:
					key(Rect2((size.x-232)/2,yy-49,232,42),"activity",caption,TEAL,ui.spr.tool_texture(w.cats_ai.spot_kind(i)))
		if not small:
			row.append(["guide",ui.l("Город","Town"),SEA])
		row.append(["maps",ui.l("Карты","Islands"),TEAL])
	var width := minf(size.x-left*2,row.size()*116)
	var xx := (size.x-width)/2
	for entry in row:
		var cw := width/row.size()
		var art_icon = null
		if not small:
			match entry[0]:
				"build": art_icon = ui.spr.tool_texture("house")
				"map": art_icon = ui.spr.tool_texture("t_hill")
				"rides": art_icon = ui.spr.vehicle("car","ff8661").side[0]
				"guide": art_icon = icons.cat
				"maps": art_icon = ui.spr.tool_texture("t_water")
		key(Rect2(xx,yy,cw-3,height),entry[0],entry[1],entry[2],art_icon,14 if small else 16)
		xx += cw
	if not small and not short and not ui.zen and not g.rooms.active:
		if g.planner.active() and ui.tut_step < 0:
			panel(Rect2(size.x/2-225,yy-72,450,27),TEAL)
			label(ui.l("Выберите клетку и нажмите E или щёлкните дважды","Choose a tile and press E or tap twice"),Vector2(size.x/2-225,yy-54),14,FOAM,450,true)
		if size.x > width + 210:
			key(Rect2(left,yy,48,height),"help","?",FOAM)
			key(Rect2(right-48,yy,48,height),"goals","",FOAM,icons.heart)
	if w.follow_cat != null:
		key(Rect2(left,y+h+46,184,34),"stop",ui.l("К мэру","Back to mayor"),SUN,icons.cat)


func draw_map(p: Vector2) -> void:
	if stamp != w.objs_version:
		chart = make_map(w.terrain,w.objs)
		stamp = w.objs_version
	panel(Rect2(p,Vector2(170,126)),FOAM)
	chart_pos = Rect2(p+Vector2(4,5),Vector2(162,116))
	hits.append([chart_pos,"chart"])
	draw_texture_rect(chart,chart_pos,false)
	var point: Vector2 = chart_pos.position+g.pixel(g.mayor.position)/(Vector2(D.W,D.H)*D.T)*chart_pos.size
	draw_circle(point,5,SEA)
	draw_circle(point,3,SUN)
	draw_arc(chart_pos.position+g.pixel(g.focus)/(Vector2(D.W,D.H)*D.T)*chart_pos.size,7,0,TAU,18,Color.WHITE,1.5)


static func make_map(ground: PackedByteArray, objs := []) -> Texture2D:
	var colors := {D.GRASS:"93c476",D.SAND:"ffe0a6",D.HILL:"72a265",D.MOUNTAIN:"99776b",
		D.WATER:"4faebd",D.MEADOW:"c2d770",D.DRY:"e1c174"}
	var img := Image.create_empty(D.W,D.H,false,Image.FORMAT_RGB8)
	for i in ground.size():
		var col := Color(colors[ground[i]])
		if not objs.is_empty() and objs[i] != null:
			var obj = objs[i]
			if not D.def(obj.t).get("natural",false):
				col = SEA if D.def(obj.t).get("walk",false) else CORAL
		img.set_pixel(i%D.W,i/D.W,col)
	return ImageTexture.create_from_image(img)
