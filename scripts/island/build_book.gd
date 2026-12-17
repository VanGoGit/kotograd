extends RefCounted
## Каталог открывает один отдельный 3D-вид только на время выбора постройки.
const Town = preload("res://scripts/island/town.gd")
const C = Town.Catalog
const Sprites = preload("res://scripts/sprites.gd")
const INK := Color("23364a")
const SEA := Color("177d75")
const MUTED := Color("556375")
const BUTTER := Color("ffcd59")
const CREAM := Color("fff9e9")
const MILK := Color("fffef8")
const SAND := Color("f5e8ce")
const TABS := [2,3,4,5,6,7,8,9,10,11,12,1,0]
var game
var hud
var sprites: Sprites
var search: LineEdit
var stage: SubViewport
var scene: Node3D
var sample: Node3D
var camera: Camera3D
var tab := 2
var options: Array[String] = []
var selected := "house"
var offset := 0
var count := 8
var choosing := false


func setup(owner_game) -> void:
	game = owner_game
	hud = game.hud
	search = LineEdit.new()
	search.placeholder_text = "Поиск по всем разделам"
	search.clear_button_enabled = true
	search.max_length = 36
	search.hide()
	search.add_theme_color_override("font_color",INK)
	search.add_theme_color_override("font_placeholder_color",MUTED)
	search.add_theme_color_override("caret_color",SEA)
	search.add_theme_color_override("selection_color",Color("acdcd7"))
	search.add_theme_color_override("clear_button_color",SEA)
	for key in ["normal","focus"]:
		var bg := StyleBoxFlat.new()
		bg.bg_color = MILK
		bg.border_color = SEA if key=="focus" else Color("e6d9bb")
		bg.set_border_width_all(2)
		bg.set_corner_radius_all(14)
		bg.content_margin_left = 12
		bg.content_margin_right = 10
		search.add_theme_stylebox_override(key,bg)
	hud.add_child(search)
	search.text_changed.connect(filter)
	search.text_submitted.connect(func(_value): search.release_focus())
	stage = SubViewport.new()
	stage.size = Vector2i(430,360)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage.msaa_3d = Viewport.MSAA_2X
	hud.add_child(stage)
	scene = Node3D.new()
	stage.add_child(scene)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff5ed")
	camera.environment.ambient_light_energy = 0.62
	scene.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,31,0)
	sun.light_energy = 0.46
	scene.add_child(sun)


func open() -> void:
	if not sprites:
		sprites = Sprites.new()
	game.actions.show("catalog")
	game.stop_walking()
	game.pressed = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	choosing = false
	search.show()
	filter(search.text)


func close() -> void:
	search.release_focus()
	search.hide()
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	game.actions.show("")
	game.pressed = false
	game.fingers.clear()


func filter(query: String) -> void:
	options.clear()
	offset = 0
	choosing = false
	var q := query.strip_edges().to_lower().replace("ё","е")
	for i in TABS:
		if q.is_empty() and i!=tab:
			continue
		for id in C.TABS[i].tools:
			var k := C.kind(id)
			var title: String = C.D.DEFS[id].name
			var aliases: String = {"pier_wheel":"колесо обозрения","rail":"рельсы поезд","condo":"небоскрёб",
				"blvd":"аллея славы","t_water":"пруд","pier":"рыбалка","sign":"котовуд"}.get(k,"")
			if q.is_empty() or q in (title+" "+C.title(k)+" "+aliases).to_lower().replace("ё","е"):
				options.append(k)
	if not options.is_empty():
		select(selected if selected in options else options.front())
	hud.queue_redraw()


func select(k: String) -> void:
	selected = k
	if sample:
		sample.free()
	sample = game.town.model(k,game.town.placed.size()%4,scene)
	var box := Town.bounds(sample)
	var at := box.get_center()
	camera.position = at+Vector3(5,9 if box.size.y<0.7 else 5,11)
	camera.look_at(at)
	camera.size = maxf(box.size.y*1.03+box.size.z*0.52,Vector2(box.size.x,box.size.z).length())*1.085
	hud.queue_redraw()


func tick(delta: float) -> void:
	if sample:
		sample.rotation.y -= delta*0.37


func page(step: int) -> void:
	var start := clampi(offset+step*count,0,maxi(0,options.size()-1))
	@warning_ignore("integer_division")
	offset = (start/count)*count
	if options and selected not in options.slice(offset,offset+count):
		select(options[offset])
	hud.queue_redraw()


func handle(key: String) -> void:
	if key=="cancel":
		close()
	elif key=="sections":
		choosing = not choosing
		search.release_focus()
	elif key.begins_with("cat_"):
		tab = int(key.trim_prefix("cat_"))
		search.text = ""
		filter("")
	elif key.begins_with("pick_"):
		select(key.trim_prefix("pick_"))
	elif key=="place" and options:
		if (selected=="hall" or C.data(selected).has("wonder")) and game.town.has_venue(selected):
			return
		close()
		game.select(Town.ITEMS.find(selected))
	elif key in ["back","next"]:
		page(1 if key=="next" else -1)
	hud.queue_redraw()


func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:
			handle("cancel")
		elif not search.has_focus():
			match event.physical_keycode:
				KEY_B: handle("cancel")
				KEY_ENTER,KEY_E: handle("place")
				KEY_RIGHT,KEY_DOWN: page(1)
				KEY_LEFT,KEY_UP: page(-1)
		return
	if event is InputEventMouseButton and event.pressed and not choosing:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	if event is InputEventMouseMotion:
		game.motion(event.position,event.relative)
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION or search.get_global_rect().has_point(event.position):
			return
		var point: Vector2 = event.position
		if event.pressed:
			game.start = point
			game.pressed = true
		elif game.pressed:
			game.pressed = false
			var shift: Vector2 = point-game.start
			if shift.length()<12:
				handle(hud.hit(point))
			elif absf(shift.y)>48 and not choosing:
				page(1 if shift.y<0 else -1)


func fit(s: String, p: Vector2, width: float, pixels: int, tint: Color, bold := false, center := true) -> void:
	var f: Font = hud.heavy if bold else hud.font
	while pixels>10 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>width:
		pixels -= 1
	hud.label(s,p,pixels,tint,center,bold)


func picture(id: String, p: Vector2, pixels: float) -> void:
	var tex := sprites.tool_texture(id)
	if not tex:
		return
	var size := tex.get_size()
	size *= pixels/maxf(size.x,size.y)
	hud.draw_texture_rect(tex,Rect2(p-size*0.5,size),false)


func keycap(key: String, box: Rect2, tint: Color, text: String, pixels := 14, color := INK) -> void:
	hud.hits[key] = box
	hud.card(box,tint.darkened(0.06) if hud.hover==key else tint,12,false)
	fit(text,box.get_center()+Vector2(0,pixels*0.34),box.size.x-12,pixels,color,true)


func sections(box: Rect2, compact: bool) -> void:
	var cols := 2 if compact else 1
	var rows := ceili(float(TABS.size())/cols)
	var h := minf(54,box.size.y/rows)
	for j in TABS.size():
		var i: int = TABS[j]
		var t: Dictionary = C.TABS[i]
		var w := box.size.x/cols
		var p := box.position+Vector2((j%cols)*w,floori(float(j)/cols)*h)
		var r := Rect2(p,Vector2(w-5,h-3))
		var key := "cat_"+str(i)
		var active := tab==i and search.text.is_empty()
		hud.hits[key] = r
		if active or hud.hover==key or compact:
			hud.card(r,SEA if active else SAND,11,false)
		picture(t.icon,Vector2(p.x+21,r.get_center().y),minf(24,h-6))
		fit(t.name,Vector2(p.x+40,r.get_center().y+5),w-52,14,MILK if active else INK,true,false)


func draw() -> void:
	var w := minf(1040,hud.width-18)
	var h := minf(650,hud.height-16)
	var x: float = (hud.width-w)/2
	var y: float = (hud.height-h)/2
	var compact := w<836 or h<530
	var narrow := w<620
	var top := 64 if not compact else 58
	var col := 0 if compact else 208
	var edge := 12 if compact else 18
	hud.draw_rect(Rect2(0,0,hud.width,hud.height),Color("142d4f97"))
	hud.card(Rect2(x,y,w,h),CREAM,22)
	if compact:
		keycap("sections",Rect2(x+10,y+10,100,38),BUTTER,"К списку" if choosing else "Разделы",14)
	else:
		hud.icon("build",Vector2(x+34,y+33),SEA)
		hud.label("Строительство",Vector2(x+58,y+39),18,INK,false,true)
	var field := Rect2(x+(118 if compact else 226),y+10,w-(174 if compact else 492),40)
	if not compact:
		hud.label("%d монет" % game.city.money,Vector2(x+w-148,y+38),16,SEA,true,true)
	search.add_theme_font_size_override("font_size",roundi((13 if narrow else 15)*hud.unit))
	search.position = (field.position*hud.unit).round()
	search.size = (field.size*hud.unit).round()
	search.placeholder_text = "Поиск" if narrow else "Поиск по всем разделам"
	hud.button("cancel",Vector2(x+w-29,y+30))
	var body := Rect2(x+edge,y+top,w-2*edge,h-top-edge)
	if choosing and compact:
		sections(body,true)
		return
	if not compact:
		sections(Rect2(body.position,Vector2(col-4,body.size.y)),false)
		body.position.x += col
		body.size.x -= col
	var preview := body
	var list := body
	if narrow:
		preview.size.y = clampf(body.size.y*0.42,144,238)
		preview.position.y = body.end.y-preview.size.y
		list.size.y -= preview.size.y+6
	else:
		preview.size.x = minf(322,body.size.x*0.43)
		preview.position.x = body.end.x-preview.size.x
		list.size.x -= preview.size.x+12
	hud.card(list,SAND,16,false)
	var title: String = C.TABS[tab].name if search.text.is_empty() else "Результаты"
	fit("%s  ·  %d" % [title,options.size()],list.position+Vector2(12,24),list.size.x-116,15,INK,true,false)
	var rows := clampi(floori((list.size.y-44)/(49 if narrow else 73)),2,6)
	var cols := 2 if list.size.x>=312 else 1
	count = cols*rows
	@warning_ignore("integer_division")
	offset = (maxi(0,options.find(selected))/count)*count
	if options.size()>count:
		keycap("back",Rect2(list.end.x-89,list.position.y+4,37,29),MILK,"‹",21)
		keycap("next",Rect2(list.end.x-46,list.position.y+4,37,29),MILK,"›",21)
	if options.is_empty():
		hud.label("Ничего не найдено",list.get_center(),14,MUTED)
		return
	var dx := (list.size.x-10)/cols
	var dy := (list.size.y-40)/rows
	for j in mini(count,options.size()-offset):
		var k := options[offset+j]
		var at := list.position+Vector2(7+(j%cols)*dx,38+floori(float(j)/cols)*dy)
		var r := Rect2(at,Vector2(dx-5,dy-5))
		var key := "pick_"+k
		hud.hits[key] = r
		hud.card(r,BUTTER if selected==k else (Color("fff3cf") if hud.hover==key else MILK),11,false)
		var price := C.cost(k)
		var amount := "%d м." % price if price else "Бесплатно"
		if dy<78:
			picture(C.source(k),Vector2(at.x+21,r.get_center().y),minf(dy-13,30))
			fit(C.title(k),Vector2(at.x+41,r.get_center().y-1),dx-52,14,INK,true,false)
			fit(amount,Vector2(at.x+41,r.get_center().y+14),dx-52,12,MUTED,false,false)
		else:
			var size := minf(dy-46,48)
			picture(C.source(k),r.get_center()-Vector2(0,16),size-5)
			fit(C.title(k),Vector2(r.get_center().x,r.end.y-22),dx-14,14,INK,true)
			hud.label(amount,Vector2(r.get_center().x,r.end.y-7),12,MUTED)
	detail(preview,narrow)


func detail(box: Rect2, narrow: bool) -> void:
	var h := box.size.y
	var w := box.size.x
	var at := box.position
	var center := box.get_center().x
	var k := selected
	var desc := C.description(k)
	var needs := C.requirement(k)
	var info := C.features(k)
	var dims := "1 × 1" if Town.radius_of(k)==0 else "3 × 3"
	var price := C.cost(k)
	var taken: bool = (k=="hall" or C.data(k).has("wonder")) and game.town.has_venue(k)
	hud.card(box,Color("d9f3ea"),17,false)
	var scale := minf(w-12,h-200) if not narrow else minf(w*0.36,h-50)
	var left := at.x+12
	var content := w-24
	var title_y := at.y+scale*0.837+24
	var mid := center
	var model_center := Vector2(center,at.y+scale*0.42+8)
	if narrow:
		model_center.x = left+scale*0.5
		title_y = at.y+24
		content -= scale+6
		mid += scale*0.5+3
	var size := Vector2(scale,scale*360/430.0)
	hud.draw_texture_rect(stage.get_texture(),Rect2(model_center-size/2,size),false)
	fit(C.title(k),Vector2(mid,title_y),content,18 if narrow else 21,INK,true)
	fit(dims+("   ·   "+info if info else ""),Vector2(mid,title_y+22),content,13,SEA,true)
	var line := title_y+45
	if needs:
		fit(needs,Vector2(mid,line),content,14,INK,true)
		line += 20
	var row := ""
	for word in desc.split(" "):
		var next := (row+" "+word).strip_edges()
		if hud.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>content:
			if line<box.end.y-57:
				hud.label(row,Vector2(mid,line),13,MUTED)
			line += 17
			row = word
		else:
			row = next
	if line<box.end.y-55:
		hud.label(row,Vector2(mid,line),13,MUTED)
	var text := "Выбрать место  ·  "+("%d монет" % price if price else "бесплатно")
	if taken:
		text = "Уже есть на острове"
	keycap("taken" if taken else "place",Rect2(at.x+9,box.end.y-50,w-18,42),SAND if taken else BUTTER,text,16)
