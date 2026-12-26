extends Control
## Waterfront signs. All geometry and input use the same local coordinates,
## including when the UI is scaled down for a phone.
const D = preload("res://scripts/defs.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const Lettering = preload("res://scripts/harbor/lettering.gd")
const Sunset = preload("res://scripts/harbor/sunset.gd")
const AUBERGINE := Color("281940")
const BERRY := Color("92205c")
const LILAC := Color("f0d9fc")
const FOAM := Color("fff1f7")
const CORAL := Color("ff508f")
const ROSE := Color("ff8cb8")
const NIGHT := Color("251538")
const PLUM := Color("4c275d")
const PEACH := Color("ffce93")
const SHADE := Color("200e3861")
const RULE := Color("86547e")
const ATLAS = preload("res://assets/hud_icons.svg")
const QUICK_ART = preload("res://assets/quick_tools.svg")
const TOOLS := ["house","road","path","palm","bench","flowers","bulldoze"]
const PRIMARY := ["build","room_menu","confirm","off","room/done"]
const SYMBOLS := [
	"mayor","coin","fish","cat","job","heart",
	"build","map","rides","guide","maps","music",
	"goal","clock","catalog","rotate","undo","confirm",
	"back","outfit","room_menu","leave","furnish","paw",
]
var ui
var g
var w
var font: Font
var sign := Lettering.sign()
var hits := []
var panels: Array[Rect2] = []
var armed := ""
var chart_start := Vector2.ZERO
var zoom_track := Rect2()
var stamp := -1
var chart: Texture2D
var chart_pos := Rect2()
var timer := 0.0
var small := false
var short := false
var margin := 0.0
var cursor := Vector2.ZERO
var hint_area := Rect2()
var indoor := preload("res://scripts/harbor/room_hud.gd").new()


static func region(id: String) -> Rect2:
	var i := SYMBOLS.find(id)
	var side := ATLAS.get_width()/6
	return Rect2((i%6)*side,(i/6)*side,side,side)


static func icon(id: String) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	texture.region = region(id)
	return texture


func setup(host) -> void:
	ui = host
	g = ui.stage
	w = ui.world
	font = host.root.theme.default_font
	indoor.setup(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
	# Don't let a click on a toolbar rim place a building underneath.
	for rect in panels:
		if rect.has_point(p):
			return true
	return hit(p) != ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if e.pressed and not g.rooms.active:
			g.controls.wheel(e,Vector2(-1,-1))
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			armed = hit(e.position)
			chart_start = e.position
			if armed == "scale":
				_slide(e.position.y)
		else:
			var action := armed
			armed = ""
			if action == "scale":
				_slide(e.position.y)
			elif action != "" and hit(e.position) == action:
				ui._click()
				if action == "chart":
					var uv: Vector2 = (e.position-chart_pos.position)/chart_pos.size
					g.show_at(uv*Vector2(D.W,D.H)*D.T,minf(g.altitude,80))
				else:
					ui.action(action)
		queue_redraw()
	elif e is InputEventMouseMotion:
		if armed == "scale":
			_slide(e.position.y)
		if armed == "chart" and e.position.distance_to(chart_start) > 6:
			armed = ""
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and armed != "scale":
		armed = ""
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		armed = ""


func _slide(y: float) -> void:
	var level := clampf((y-zoom_track.position.y)/zoom_track.size.y,0,1)
	var distance: float = g.view.NEAREST*pow(g.view.limit()/g.view.NEAREST,level)
	g.controls.scale_camera(distance/g.view.target_span())


func panel(r: Rect2, col := NIGHT, lean := 7.0) -> void:
	panels.append(r)
	var box := r
	box.size.y -= 2
	box.position.y += 4
	Sunset.ribbon(self,box,SHADE,SHADE,lean)
	box.position.y -= 2
	Sunset.ribbon(self,box,AUBERGINE,BERRY,lean)
	box.position.y -= 2
	Sunset.ribbon(self,box,col.lightened(0.1),col,lean)


func label(txt: String, p: Vector2, height: int, color: Color, width := -1.0, center := false, face: Font = font) -> void:
	if width >= 0 and _width(txt,height,face) > width:
		var line := TextLine.new()
		line.add_string(txt,face,height)
		line.width = width
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.draw(get_canvas_item(),(p-Vector2(0,line.get_line_ascent())).round(),color)
		return
	draw_string(face,p.round(),txt,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,height,color)


func art(texture: Texture2D, center: Vector2, extent: float) -> void:
	var side := texture.get_size()
	side *= extent / maxf(side.x,side.y)
	draw_texture_rect(texture,Rect2((center-side/2).round(),side.round()),false)


func badge(id: String, center: Vector2, extent: float) -> void:
	var side := Vector2.ONE*extent
	draw_texture_rect_region(ATLAS,Rect2((center-side/2).round(),side),region(id))


func _width(txt: String, height: int, face: Font = font) -> float:
	return face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x


func _content(r: Rect2, caption: String, symbol, height: int, color := AUBERGINE, extent := 26.0, face: Font = font) -> void:
	var gap := 5 if symbol != null and not caption.is_empty() else 0
	var space := extent + gap if symbol != null else 0.0
	var available := r.size.x - space - 8
	while height > 12 and available < _width(caption,height,face):
		height -= 1
	var width := minf(available,_width(caption,height,face))
	var center := r.get_center() - Vector2(0,1 if r.size.y > 32 else 0)
	var x := center.x - (width + space)/2
	if symbol != null:
		var at := Vector2(x+extent/2,center.y)
		if symbol is String:
			badge(symbol,at,extent)
		else:
			art(symbol,at,extent)
	if not caption.is_empty():
		label(caption,Vector2(x+space,center.y+height*0.35),height,color,width,false,face)


func _tint(col: Color, r: Rect2) -> Color:
	return col.lightened(0.13) if r.has_point(cursor) else col


func key(r: Rect2, action: String, caption: String, color := NIGHT, symbol = null, height := 16) -> void:
	hits.append([r,action])
	if armed == action:
		r.position.y += 2
	panel(r,_tint(color,r))
	_content(r,caption,symbol,height,FOAM if color == NIGHT else AUBERGINE,26,sign if action in ["speed","help","music"] else font)


func _brand(r: Rect2) -> void:
	hits.append([r,"menu"])
	var p := r.position
	var cy := r.get_center().y
	var start := 40 if small else 52
	var avatar := Vector2(p.x+start*0.5,cy)
	panel(r.grow_individual(-10,0,0,0),_tint(NIGHT,r),9)
	draw_circle(avatar,start*0.55,NIGHT,true,-1,true)
	draw_circle(avatar,start*0.49,ROSE,true,-1,true)
	Sunset.sun(self,avatar,start*0.42,ROSE)
	badge("mayor",avatar,start*0.89)
	var clock: float = w.hour()
	var day: String = ui.l("День ","Day ")+str(w.day)
	var time := "%02d:%02d" % [int(clock),floori(clock*6)%6*10]
	var width := r.size.x-start-34
	var title := tr(w.city_name).to_upper()
	var height := 18 if small else (21 if short else 24)
	while height > 14 and _width(title,height,sign) > width:
		height -= 1
	var baseline := Vector2(p.x+start+3,cy+1)
	label(title,baseline+Vector2(0,2),height,BERRY,width,false,sign)
	label(title,baseline,height,ROSE,width,false,sign)
	var date := day+"  ·  "+time
	label(date,baseline+Vector2(0,14),12 if small else 13,FOAM,width)
	for i in 3:
		var a := Vector2(r.end.x-24-i,cy-7+i*5)
		draw_line(a,a+Vector2(11 if i == 1 else 14,0),ROSE,2.4,true)
	Sunset.sparkle(self,avatar+Vector2(start*0.4,-start*0.36),6,FOAM)
	if not small and _width(date,13) < width-24:
		for i in 3:
			var a := Vector2(r.end.x-58+6*i,cy+8)
			draw_line(a,a+Vector2(-2,7),[PEACH,ROSE,CORAL][i],3,true)


func _divide(x: float, y: float, h: float) -> void:
	draw_line(Vector2(x+2,y),Vector2(x-2,y+h),RULE,1.3,true)


func _stats(r: Rect2) -> void:
	hits.append([r,"stats"])
	panel(r,_tint(NIGHT,r))
	var icons := ["coin","fish","cat","job","heart"]
	var amounts := ["∞" if w.unlimited else ui._fmt(w.coins),ui._fmt(w.food),
		str(w.cats.size()),str(w.economy.employed_count()),str(int(w.happy))+"%"]
	var n := 5 if r.size.x >= 374 else (3 if r.size.x >= 242 else 1)
	var cell := (r.size.x-22)/n
	var x := r.position.x
	for i in n:
		var rect := Rect2(x,r.position.y,cell+(22 if i == 0 else 0),r.size.y)
		if i:
			_divide(x,r.position.y+12,r.size.y-26)
		_content(rect,amounts[i],icons[i],17,FOAM,23 if cell < 85 else 28,sign)
		x = rect.end.x


func _goal(p: Vector2) -> void:
	var ev = w.events.active
	var goal: Dictionary = w.goals.quest()
	if ev == null and goal.is_empty():
		return
	var title := tr(ev.name if ev != null else goal.name)
	var count: String = str(ceili(ev.left))+ui.l(" ч"," h") if ev != null else "%d/%d" % [w.goals.progress(goal,w.goals.metrics()),goal.n]
	var width := minf(275,_width(title,14)+106)
	var r := Rect2(p,Vector2(width,36))
	hint_area = hint_area.grow_individual(-r.size.x-10,0,0,0)
	hits.append([r,"event" if ev != null else "goals"])
	panel(r,_tint(PLUM,r))
	badge("goal",p+Vector2(19,17),22)
	label(title,p+Vector2(35,22),14,FOAM,width-98)
	var counter := Rect2(r.end.x-55,p.y+5,48,23)
	Sunset.ribbon(self,counter,PEACH,ROSE,4,3)
	_content(counter,count,null,13)


func _header() -> float:
	var y := 10 if small or short else 14
	var h := 44 if small or short else 50
	if g.rooms.active and size.x < 850:
		var inset := h+6 if size.x > 510 else 0
		if inset:
			key(Rect2(margin,y,h,h),"menu","",NIGHT,"mayor")
			key(Rect2(size.x-margin-h,y,h,h),"speed",["II","1×","2×","3×"][w.speed],ROSE)
		indoor.tabs(Rect2(margin+inset,y,size.x-2*(margin+inset),h))
		return y+h+10
	var brand := 168 if small else 232
	var right := size.x-margin
	var speed := 56 if small else 73
	var audio := size.x >= (1050 if g.rooms.active else 930)
	_brand(Rect2(margin,y,brand,h))
	var x := margin+brand+9
	var end := right-speed-(131 if audio else 9)
	var group := minf(631 if g.rooms.active else 514,end-x)
	var pos := clampf((size.x-group)/2,x,end-group)
	if g.rooms.active:
		indoor.tabs(Rect2(pos,y,group,h))
	else:
		_stats(Rect2(pos,y,group,h))
	if audio:
		key(Rect2(right-speed-122,y,114,h),"music",ui.l("Радио","Radio") if g.music.audible() else ui.l("Тихо","Muted"),NIGHT,"music")
	key(Rect2(right-speed,y,speed,h),"speed",[ui.l("Стоп","II"),"1×","2×","3×"][w.speed],ROSE,null,16 if small else 18)
	var edge := y+h+10
	hint_area = Rect2(margin,edge+2,size.x-2*margin-184,32)
	if not ui.zen and not short and not g.rooms.active and (not small or w.info_target == null):
		_goal(Vector2(margin,edge))
	return edge


func _zoom(top: float, yy: float) -> void:
	var side := 42 if short or small else 46
	var available := yy-top-60
	var height := minf(146,maxf(side*2,available))
	var y := clampf((size.y-height)/2,top,yy-58-height)
	var r := Rect2(size.x-margin-side,y,side,height)
	panel(r,NIGHT,0)
	for i in 2:
		var action := "zoom_in" if i == 0 else "zoom_out"
		var pos := Rect2(r.position.x,y if i == 0 else r.end.y-side,side,side)
		hits.append([pos,action])
		var center := pos.get_center()+Vector2(0,1 if i == 0 else -3)
		var hot := pos.has_point(cursor)
		draw_circle(center,side/2-5,ROSE if hot else PLUM,true,-1,true)
		draw_line(center-Vector2(7,0),center+Vector2(7,0),AUBERGINE if hot else FOAM,2.6,true)
		if i == 0:
			draw_line(center-Vector2(0,7),center+Vector2(0,7),AUBERGINE if hot else FOAM,2.6,true)
	if height >= side*2+16:
		var a := Vector2(r.get_center().x,y+side)
		var b := Vector2(r.get_center().x,r.end.y-side-2)
		zoom_track = Rect2(r.position.x,a.y,side,b.y-a.y)
		hits.append([zoom_track,"scale"])
		draw_line(a,b,RULE,3,true)
		var mark := a.lerp(b,g.view_level())
		var radius := 8 if armed == "scale" or zoom_track.has_point(cursor) else 6
		draw_circle(mark,radius,AUBERGINE,true,-1,true)
		draw_circle(mark,radius-1,ROSE,true,-1,true)


func _rotate_hint(r: Rect2, caption: String) -> void:
	var cap := Rect2(r.end.x-26,r.get_center().y-11,21,22)
	if r.size.x < _width(caption,12)+35:
		# Keep the full label on its own line in narrow desktop windows.
		var center := r.get_center()
		cap = Rect2(center.x+3,center.y-18,18,18)
		badge("rotate",center-Vector2(12,9),19)
		label(caption,Vector2(r.position.x,center.y+13),12,FOAM,r.size.x,true)
	else:
		var symbol = "rotate" if r.size.x >= _width(caption,13)+58 else null
		_content(r.grow_individual(0,0,-26,0),caption,symbol,16,FOAM,19)
	Sunset.ribbon(self,cap,PEACH,ROSE,2,3)
	_content(cap,"R",null,14,AUBERGINE,0,sign)


func _dock(row: Array, yy: float, height: float) -> void:
	var width := minf(size.x-margin*2,row.size()*144+12)
	var dock := Rect2((size.x-width)/2,yy,width,height)
	var cell := (width-12)/row.size()
	panel(dock,NIGHT,10)
	draw_line(Vector2(dock.position.x+7,dock.end.y-1),dock.end-Vector2(16,1),CORAL,1.7,true)
	for i in row.size():
		var action: String = row[i][0]
		var caption: String = row[i][1]
		var symbol = row[i][2]
		var r := Rect2(dock.position.x+6+i*cell,yy+5,cell,height-13)
		hits.append([r.grow_individual(0,4,0,6),action])
		var hot := r.has_point(cursor)
		var accent := action in PRIMARY
		var active: bool = action == "map" and g.overview
		if i > 0 and not hot and not accent and not active and row[i-1][0] not in PRIMARY:
			_divide(r.position.x,yy+15,height-32)
		if armed == action:
			r.position.y += 2
		if accent or active:
			var top := Color("ffb58f") if accent else LILAC
			var base := Color("ff579d") if accent else ROSE
			Sunset.ribbon(self,r,_tint(top,r),_tint(base,r),8 if cell >= 107 else 4)
		elif hot or armed == action:
			Sunset.ribbon(self,r,PLUM,BERRY,8)
		if action == "rotate" and not w.mobile:
			_rotate_hint(r,caption)
			continue
		var use_icon := cell >= 107 or (cell >= 84 and _width(caption,14) < cell-41)
		var color := AUBERGINE if accent or active else FOAM
		if cell >= 107 and (not g.rooms.active or cell >= 133):
			_content(r.grow_individual(-4,0,-4,0),caption.to_upper(),symbol if use_icon else null,16,color,29 if cell >= 121 else 24,sign)
		else:
			_content(r,caption,symbol if use_icon else null,14,color,23)
	if not small and not short and not ui.zen and not g.rooms.active and size.x > width + 210:
		key(Rect2(margin,yy+4,50,50),"help","?",NIGHT,null,23)
		key(Rect2(size.x-margin-50,yy+4,50,50),"goals","",NIGHT,"heart")


func _hint(text: String, bottom: float, width: float, centered_x: float) -> void:
	var span := minf(width,_width(text,14)+28)
	var x := clampf(centered_x-span/2,margin,size.x-margin-span)
	var r := Rect2(x,bottom-32,span,32)
	panel(r,PLUM)
	_content(r,text,null,14,FOAM)


func _strategy_hint(text: String) -> void:
	var half := _width(text,14)*0.5+14
	if half*2 <= hint_area.size.x:
		var center := clampf(size.x*0.5,hint_area.position.x+half,hint_area.end.x-half)
		_hint(text,hint_area.end.y,half*2,center)


func _indoor(yy: float) -> Array:
	if g.rooms.editor.active:
		return indoor.editor(yy)
	var row := [["leave",ui.l("На улицу","Outside"),"leave"],["room_menu",ui.l("Занятия","Activities"),"room_menu"],
		["room/edit",ui.l("Интерьер","Decorate"),indoor.icon("edit")],["outfit",ui.l("Наряды","Outfits"),"outfit"]]
	if g.rooms.kind == "hall" and g.rooms.room_index == 0:
		row.append(["furnish",ui.l("Мебель","Furniture"),"furnish"])
	var available := size.x-2*margin
	if not w.mobile and g.rooms.selected < 0 and not ui.busy() and cursor.y > 105 and cursor.y < yy-45:
		var hovered: int = g.rooms.pick(get_viewport().get_mouse_position())
		if hovered >= 0:
			_hint(g.rooms.caption(hovered),cursor.y-8,available,cursor.x)
	if g.rooms.selected >= 0 or g.rooms.nearby() >= 0:
		var caption: String = g.rooms.prompt()
		if not w.mobile:
			caption = "E   ·   "+caption
		var length := minf(282,available)
		key(Rect2((size.x-length)*0.5,yy-50,length,42),"room_use",caption,LILAC,null,15)
	elif not short and not ui.zen:
		var tip: String = ui.l("Выберите комнату вверху или нажмите на мебель","Pick a room above or tap furniture")
		if not w.mobile and not small:
			tip = ui.l("1–4   Комнаты      G   Занятия      I   Интерьер","1–4   Rooms      G   Activities      I   Decorate")
		_hint(tip,yy-8,available,size.x/2)
	return row


func _rest(yy: float) -> void:
	var i: int = w.cats_ai.mayor_spot if g.activity.kind != "" else g.activity.nearest()
	if i < 0:
		return
	var caption: String = ui.spot_caption(i)
	if not w.mobile:
		caption = "E   ·   "+caption
	if g.mayor.resting == "bench" and not w.cats.is_empty() and w.cats_ai.can_invite(i):
		var pair := minf(360,size.x-2*margin)
		var x := (size.x-pair)/2
		key(Rect2(x,yy-50,pair*0.4-3,42),"activity",caption,LILAC,null,15)
		key(Rect2(x+pair*0.4+3,yy-50,pair*0.6-3,42),"invite",ui.l("Позвать котика","Invite a cat"),ROSE,"cat",15)
	else:
		key(Rect2((size.x-232)/2,yy-50,232,42),"activity",caption,LILAC,"paw",15)


func _construction(yy: float, map_button: Array) -> Array:
	var p = g.planner
	var drawing: bool = not p.stroke.is_empty()
	var ok: bool = p.status.get("ok",false) or drawing
	var tool_name := tr(D.def(w.tool).name)
	var cost: float = p.stroke_cost if drawing else p.status.get("cost",0)
	if drawing:
		tool_name += "  ×  "+str(p.stroke.size())
	var error: String = "" if ok else p.status.get("reason",ui.l("Выберите место","Select a site"))
	var quick: bool = g.overview and size.x >= 900 and size.y >= 570
	if quick:
		draw_shortcuts(yy+44)
	var width := minf(516,size.x-2*margin)
	var r := Rect2((size.x-width)/2,yy-(116 if quick else 45),width,39)
	if not p.brush():
		r.size.x -= 92
		key(Rect2(r.end.x+6,r.position.y,86,39),"fit",ui.l("Найти","Find"),ROSE,null,15)
	hits.append([r,"build"])
	panel(r,_tint(NIGHT,r))
	var cy := r.get_center().y-1
	if w.tool in TOOLS:
		_tool_icon(TOOLS.find(w.tool),Vector2(r.position.x+23,cy),26)
	else:
		art(Icons.tool(w.tool),Vector2(r.position.x+23,cy),25)
	var x := r.position.x+42
	var right := r.end.x-12
	var extra := error if not ok else (str(int(cost)) if cost > 0 else "")
	var side := minf(r.size.x*0.55,_width(extra,14)+(2 if not ok else 28)) if extra else 0.0
	label(tool_name,Vector2(x,cy+5),15,FOAM,right-x-side-8)
	if side > 0:
		_content(Rect2(right-side-4,cy-14,side+8,28),extra,"coin" if ok else null,14,PEACH if ok else ROSE,21)
	if not small and not short and not ui.zen and ui.tut_step < 0:
		var tip: String
		if g.overview and not w.mobile:
			tip = ui.l("Тяните ЛКМ · ПКМ двигает карту","Drag to draw · Right drag to pan") if p.brush() else ui.l("ЛКМ строит · ПКМ двигает карту","Click to build · Right drag to pan")
		else:
			tip = ui.l("Выберите клетку и нажмите «Поставить»","Choose a tile and press Place") if w.mobile else ui.l("Выберите клетку и нажмите E или щёлкните дважды","Choose a tile and press E or tap twice")
		if g.overview:
			_strategy_hint(tip)
		else:
			_hint(tip,yy-51,488,size.x/2)
	return [
		["confirm",ui.l("Снести","Remove") if w.tool=="bulldoze" else ui.l("Поставить","Place"),"confirm"],
		["rotate",ui.l("Повернуть","Rotate"),"rotate"],
		["undo",ui.l("Отмена","Undo"),"undo"],
		map_button,["back",ui.l("Выйти","Exit"),"back"]
	]


func _tool_icon(index: int, center: Vector2, width: float) -> void:
	var side := QUICK_ART.get_height()
	var box := Rect2((center-Vector2.ONE*width/2).round(),Vector2.ONE*width)
	draw_texture_rect_region(QUICK_ART,box,Rect2(index*side,0,side,side))


func draw_shortcuts(yy: float) -> void:
	var captions: Array = ["Домик","Улица","Тропа","Пальма","Лавка","Цветы","Снос","Каталог"]
	if ui.I18n.lang() == "en":
		captions = ["House","Road","Path","Palm","Bench","Flowers","Remove","All tools"]
	var width := 68.0
	var x := (size.x-width*captions.size())/2
	panel(Rect2(x-5,yy-114,width*captions.size()+10,62),NIGHT)
	for i in captions.size():
		var more := i == TOOLS.size()
		var tool: String = "" if more else TOOLS[i]
		var action := "build" if more else "tool/"+tool
		var slot := Rect2(x+i*width,yy-111,width,53)
		hits.append([slot,action])
		var hot := slot.has_point(cursor)
		var selected: bool = w.tool == tool
		var fill := ROSE if selected else (LILAC if hot or more else FOAM)
		if armed == action and hot:
			slot.position.y += 1
			fill = fill.darkened(0.1)
		if selected or hot or more:
			Sunset.ribbon(self,slot.grow(-1),fill.lightened(0.2),fill,4)
		var center := slot.get_center()-Vector2(0,8)
		var caption: String = captions[i]
		if more:
			badge("catalog",center,30)
		else:
			_tool_icon(i,center,34 if hot else 30)
			if hot and not w.unlimited and tool != "bulldoze":
				var def := D.def(tool)
				var required := int(def.get("unlock",0))
				var locked: bool = w.max_cats < required
				var value := str(required if locked else int(def.cost))
				_content(Rect2(slot.position+Vector2(0,33),Vector2(width,20)),value,"cat" if locked else "coin",14,AUBERGINE,17)
				continue
		label(caption,slot.position+Vector2(0,47),13,AUBERGINE if selected or more else FOAM,width,true)


func _outdoor(yy: float) -> Array:
	var map_button := ["map",ui.l("К мэру","Mayor") if g.overview else ui.l("Обзор","Map"),"mayor" if g.overview else "map"]
	var travel := ["rides",ui.l("Ехать","Ride"),"rides"]
	if g.planner.active():
		return _construction(yy,map_button)
	if g.mobility.mode != "":
		return [["off",ui.l("Сойти","Get off"),"leave"],["rides",ui.l("Транспорт","Rides"),"rides"],map_button]
	if w.info_target == null and w.follow_cat == null and not ui.busy():
		if not g.overview:
			_rest(yy)
		elif not short and ui.tut_step < 0:
			if size.x >= 900 and size.y >= 570:
				draw_shortcuts(yy+44)
			if not ui.zen:
				var hint: String = ui.l("Два пальца меняют масштаб","Pinch to zoom") if w.mobile else ui.l("WASD или ПКМ двигают карту · Колесо меняет масштаб","WASD or right drag to pan · Wheel to zoom")
				if small:
					_hint(hint,yy-8,size.x-margin*2,size.x/2)
				else:
					_strategy_hint(hint)
	var row := [["build",ui.l("Строить","Build"),"build"],map_button,travel]
	if not small:
		row.append(["guide",ui.l("Город","Town"),"guide"])
	row.append(["maps",ui.l("Карты","Islands"),"maps"])
	return row


func _draw() -> void:
	hits.clear()
	panels.clear()
	if ui == null or not g.started:
		return
	cursor = get_local_mouse_position() if not ui.busy() else Vector2(-1,-1)
	if ui.build_hidden:
		key(Rect2(10,size.y-52,42,42),"show","",NIGHT,"paw")
		return
	small = size.x < 740
	short = size.y < 480
	margin = 10.0 if small or short else 18.0
	var top := 0.0 if g.rooms.editor.active else _header()
	if g.controls.stick >= 0:
		var p: Vector2 = g.controls.base/ui.scale.x
		draw_circle(p,41,Color(AUBERGINE,0.42),true,-1,true)
		draw_circle(p+g.controls.pad*26,18,FOAM,true,-1,true)
	var height := 50.0 if small or short else 58.0
	var yy := size.y-height-margin
	var row := _indoor(yy) if g.rooms.active else _outdoor(yy)
	_dock(row,yy,height)
	if not g.rooms.active and w.info_target == null:
		# Reserve the map height at street level too. The slider must stay
		# under the pointer while crossing into strategy on a short window.
		if not small and not short:
			if g.overview:
				draw_map(Vector2(size.x-margin-174,top))
		_zoom(top+(141 if not small and not short else 0),yy)
		if not ui.zen and not w.mobile and not g.overview and hit(cursor) in ["map","zoom_in","zoom_out"]:
			_hint(ui.l("Колесо — к стратегии","Zoom out to plan your city"),cursor.y-8,size.x-margin*2,cursor.x)
	if w.follow_cat != null:
		key(Rect2(margin,top+44,184,39),"stop",ui.l("К мэру","Back to mayor"),ROSE,"mayor")


func draw_map(p: Vector2) -> void:
	if stamp != w.objs_version:
		chart = make_map(w.terrain,w.objs)
		stamp = w.objs_version
	panel(Rect2(p,Vector2(174,130)),NIGHT,0)
	chart_pos = Rect2(p+Vector2(6,6),Vector2(162,116))
	hits.append([chart_pos,"chart"])
	draw_texture_rect(chart,chart_pos,false)
	_view_frame()
	var point: Vector2 = chart_pos.position+g.pixel(g.mayor.position)/(Vector2(D.W,D.H)*D.T)*chart_pos.size
	draw_circle(point,5,AUBERGINE,true,-1,true)
	draw_circle(point,3,ROSE,true,-1,true)


func _view_frame() -> void:
	# Project the viewport onto the ground. During the climb the horizon
	# may still be visible, so only show the frame once all four rays hit.
	var plane := Plane(Vector3.UP,g.focus.y)
	var frame := PackedVector2Array()
	var bounds := PackedVector2Array()
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		var screen: Vector2 = get_viewport().get_visible_rect().size*corner
		var p = plane.intersects_ray(g.camera.project_ray_origin(screen),g.camera.project_ray_normal(screen))
		if p == null:
			return
		frame.append(chart_pos.position+g.pixel(p)/(Vector2(D.W,D.H)*D.T)*chart_pos.size)
		bounds.append(chart_pos.position+corner*chart_pos.size)
	for shape in Geometry2D.intersect_polygons(frame,bounds):
		shape.append(shape[0])
		draw_polyline(shape,Color(AUBERGINE,0.65),3.0,true)
		draw_polyline(shape,FOAM,1.5,true)


static func make_map(ground: PackedByteArray, objs := []) -> Texture2D:
	var colors := {D.GRASS:"90d297",D.SAND:"ffdcaf",D.HILL:"72a265",D.MOUNTAIN:"99776b",
		D.WATER:"58bcd0",D.MEADOW:"c2d770",D.DRY:"e1c174"}
	var img := Image.create_empty(D.W,D.H,false,Image.FORMAT_RGB8)
	for i in ground.size():
		var col := Color(colors[ground[i]])
		if not objs.is_empty() and objs[i] != null:
			var obj = objs[i]
			if not D.def(obj.t).get("natural",false):
				col = AUBERGINE if D.def(obj.t).get("walk",false) else CORAL
		img.set_pixel(i%D.W,i/D.W,col)
	return ImageTexture.create_from_image(img)
