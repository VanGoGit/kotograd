extends RefCounted
## Room tabs and decorator palette. Coordinates are in the HUD's logical pixels.
const Icons = preload("res://scripts/harbor/icons.gd")
const Catalog = preload("res://scripts/island/catalog.gd")
const Plan = preload("res://scripts/harbor/room_plan.gd")
const Sunset = preload("res://scripts/harbor/sunset.gd")
const ART = preload("res://assets/room_icons.svg")
const STRIP := ["kitchen","bath","wc","edit","wall","floor"]
const DIRECTIONS := [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP]
const SYMBOLS := {"lounge":"room_sofa","dressing":"room_garment","stock":"prop_box",
	"study":"room_shelves","booth":"prop_camera"}
const FURNITURE := {"desk":"room_mayor_seat","rack":"room_garment","checkout":"prop_bag",
	"display":"prop_bag","bar":"prop_cup","dining":"prop_apple","coffee_table":"prop_cup",
	"cafe_table":"room_stool","workstation":"room_computer","counter":"prop_bag","crates":"prop_box",
	"suitcase":"prop_bag","camera":"prop_camera","telescope":"prop_binoculars","cooler":"prop_water",
	"stove":"kitchen","fridge":"prop_apple","sink":"prop_water","washer":"room_garment","basket":"room_garment"}
const HUES := [
	["Исходный","Original"], ["Коралл","Coral"], ["Янтарь","Amber"], ["Мята","Mint"],
	["Лагуна","Lagoon"], ["Сирень","Lilac"], ["Пион","Peony"], ["Какао","Cocoa"]
]
const FLOORS := [
	["Исходный","Original"], ["Светлый дуб","Light oak"], ["Вишня","Cherry"], ["Мятная плитка","Mint tiles"],
	["Морская плитка","Sea tiles"], ["Сиреневая плитка","Lilac tiles"], ["Розовая плитка","Pink tiles"], ["Орех","Walnut"]
]
const NOTES := {
	"wall":["За стеной","Outside the room"], "door":["Оставьте вход свободным","Keep the entrance clear"],
	"occupied":["Здесь уже стоит мебель","This spot is occupied"], "path":["К предмету не подойти","Leave space to reach the furniture"],
	"activity":["Оставьте место для занятий","Keep the activity area clear"],
	"empty":["Пока нечего отменять","Nothing to undo yet"], "select":["Сначала выберите предмет","Select a piece of furniture first"],
	"reset":["Комната как вначале. Можно отменить","Room reset. You can undo this."],
	"full":["Не хватает свободного места","Not enough free space"],
}
var h
var ui
var rooms
var edit
var _icons := {}


func setup(hud) -> void:
	h = hud
	ui = hud.ui
	rooms = hud.g.rooms
	edit = rooms.editor


func icon(key: String) -> Texture2D:
	if not key in STRIP:
		return Icons.tool(SYMBOLS.get(key,key))
	if not _icons.has(key):
		var tex := AtlasTexture.new()
		tex.atlas = ART
		var side := ART.get_height()
		tex.region = Rect2(side*STRIP.find(key),0,side,side)
		tex.filter_clip = true
		_icons[key] = tex
	return _icons[key]


func furniture_icon(kind: String) -> Texture2D:
	var tex := icon(FURNITURE.get(kind,"room_"+kind))
	return tex if tex else (icon("bath") if kind=="bath" else h.icon("furnish"))


func _tab(r: Rect2, action: String, caption: String, symbol, active: bool) -> void:
	h.hits.append([r,"room/"+action])
	if active:
		Sunset.ribbon(h,r.grow(-3),h.PEACH,h.ROSE,6)
	elif r.has_point(h.cursor):
		Sunset.ribbon(h,r.grow(-3),h.PLUM,h.BERRY,6)
	var with_icon: bool = caption.is_empty() or r.size.x >= h._width(caption,13)+43
	h._content(r.grow(-4),caption,symbol if with_icon else null,16,
		h.AUBERGINE if active else h.FOAM,29 if r.size.x>=120 else 23)


func tabs(r: Rect2) -> void:
	h.panel(r)
	var width: float = (r.size.x-12)/rooms.room_ids.size()
	for i in rooms.room_ids.size():
		var id: String = rooms.room_ids[i]
		var tex := Icons.tool(Catalog.source(rooms.kind)) if i==0 else icon(id)
		var rect := Rect2(r.position.x+6+i*width,r.position.y,width,r.size.y-2)
		if i > 0 and rooms.room_index not in [i-1,i]:
			h._divide(rect.position.x,rect.position.y+11,rect.size.y-22)
		_tab(rect,str(i),rooms.room_title(i),tex,i == rooms.room_index)


func _palette(r: Rect2) -> void:
	h.panel(r)
	var current: int = edit.shade()
	if current < 0:
		h._content(r,ui.l("Выберите предмет в комнате","Choose an item in the room"),null,15,h.FOAM)
		return
	var colors := Plan.FLOOR if edit.surface=="floor" else Plan.PAINT
	var width := (r.size.x-12)/colors.size()
	for i in colors.size():
		var rect := Rect2(r.position.x+6+i*width,r.position.y,width,r.size.y)
		h.hits.append([rect,"room/paint/"+str(i)])
		var center := rect.get_center()-Vector2(0,1)
		var radius := minf(16.0,minf(width,r.size.y)*0.34)
		var hot := rect.has_point(h.cursor)
		h.draw_circle(center,radius+(4 if current==i else 2),h.FOAM if current==i or hot else h.RULE,true,-1,true)
		h.draw_circle(center,radius+1,h.AUBERGINE,true,-1,true)
		h.draw_circle(center,radius,colors[i] if i else h.PLUM,true,-1,true)
		if not i:
			h.badge("paw",center,radius*1.63)
		elif current == i:
			var tick := PackedVector2Array([center+Vector2(-6,0),center+Vector2(-2,4),center+Vector2(6,-5)])
			h.draw_polyline(tick,h.AUBERGINE,5,true)
			h.draw_polyline(tick,h.FOAM,2.7,true)


func _toolbar() -> void:
	var w: float = h.size.x
	var y := 10.0 if h.short or h.small else 14.0
	var narrow: bool = w < 790 and not h.short
	var compact: bool = w < 685 and h.short
	var height := 44.0 if h.short or h.small else 50.0
	var width := minf(w-h.margin*2,435 if narrow else 842)
	var tabs_width := width if narrow else (maxf(126,width-362) if compact else width*0.52)
	var r := Rect2((w-width)*0.5,y,tabs_width,height)
	h.panel(r)
	var cell := (tabs_width-12)/(3.0 if compact else 3.45)
	var at := r.position.x+6
	for field in ["items","wall","floor"]:
		var part := Rect2(at,y,cell*(1.45 if field=="items" and not compact else 1.0),height-2)
		var title: String
		var tex: Texture2D
		match field:
			"items":
				title = ui.l("Предметы","Furniture")
				tex = h.icon("furnish")
			"wall":
				title = ui.l("Стены","Walls")
				tex = icon("wall")
			"floor":
				title = ui.l("Пол","Floor")
				tex = icon("floor")
		_tab(part,field,"" if compact else title,tex,edit.surface==field)
		at = part.end.x
	var panel := Rect2(r.position.x,r.end.y+4,width,40) if narrow else Rect2(r.end.x+8,y,width-tabs_width-8,height)
	_palette(panel)
	if w > width+2*h.margin+274:
		var title: String = rooms.room_title(rooms.room_index)
		var name := Rect2(h.margin,y,(w-width)/2-h.margin-12,height)
		name.size.x = minf(name.size.x,218)
		h.panel(name)
		h._content(name,title,icon("edit"),17,h.FOAM,29,h.sign)
		h.key(Rect2(w-h.margin-height,y,height,height),"help","?",h.NIGHT,null,22)
		if edit.surface == "items" and name.size.x >= height+123:
			_add_button(Rect2(w-h.margin-name.size.x,y,name.size.x-height-6,height))


func _add_button(rect: Rect2) -> void:
	h.key(rect,"room/add",ui.l("Добавить","Add furniture"),h.NIGHT,"catalog",15)


func _fine_controls(yy: float) -> void:
	if edit.surface != "items" or not (h.small or h.short or h.w.mobile):
		return
	# In portrait the free area is below the dollhouse. In landscape the
	# same keys can sit beside it. Leave all of the actual floor draggable.
	var scale: Vector2 = edit.plan().scale
	var camera: Camera3D = h.g.camera
	var base: Vector2 = camera.unproject_position(rooms.ORIGIN+Vector3(0,-0.56,3.54*scale.y))/ui.scale.x
	var side: Vector2 = camera.unproject_position(rooms.ORIGIN+Vector3(4.95*scale.x,1.1,3.54*scale.y))/ui.scale.x
	var center: Vector2 = h.size/2
	var offset: float
	var spacing := 45.0
	var below := yy-base.y > 156
	if below:
		center.y = (base.y+yy-44)*0.5
		offset = 85.0
	elif h.size.x-side.x >= 134:
		offset = side.x*0.5
		spacing = minf(spacing,(h.size.x-side.x-11)/3)
	else:
		return
	if not h.hits.any(func(hit):return hit[1]=="room/add"):
		var left := center if below and not edit.item() else center-Vector2(offset,0)
		_add_button(Rect2(left-Vector2(62,23),Vector2(124,46)))
	if not edit.item():
		return
	var origin := center+Vector2(offset,spacing*0.5)
	var size := Vector2.ONE*(spacing-3)
	for i in DIRECTIONS.size():
		var direction: Vector2 = DIRECTIONS[i]
		var at := origin+Vector2((i-1)*spacing,0) if i<3 else origin-Vector2(0,spacing)
		h.key(Rect2(at-size/2,size),"room/step/"+str(i),"")
		var d := direction*8
		h.draw_line(at-d,at+d,h.FOAM,3,true)
		h.draw_polyline(PackedVector2Array([at+d.orthogonal(),at+d,at-d.orthogonal()]),h.FOAM,3,true)


func _marker(piece: Plan.Piece, hovered: bool) -> void:
	var rect := piece.footprint().grow(0.06)
	var polygon := PackedVector2Array()
	var tint := Color("78ffcf") if edit.blocked.is_empty() else Color("ff617d")
	if hovered:
		tint = h.FOAM
	for p in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
		var screen: Vector2 = h.g.camera.unproject_position(rooms.ORIGIN+Vector3(p.x,0.07,p.y))
		polygon.append(screen/ui.scale.x)
	h.draw_colored_polygon(polygon,Color(tint,0.08 if hovered else 0.145))
	polygon.append(polygon[0])
	h.draw_polyline(polygon,Color(h.NIGHT,0.83),3.7 if hovered else 5.2,true)
	h.draw_polyline(polygon,tint,1.8 if hovered else 2.8,true)
	if hovered:
		return
	for i in 4:
		h.draw_circle(polygon[i],5,h.NIGHT,true,-1,true)
		h.draw_circle(polygon[i],3.5,tint,true,-1,true)
	# Mark the front of a seat, including armchairs facing the cinema screen.
	if piece.kind in ["sofa","chair","cinema_seat","stool","desk"]:
		var edge := posmod((0 if piece.kind=="cinema_seat" else 2)-piece.turn,4)
		var mid := (polygon[edge]+polygon[edge+1])*0.5
		var out := (polygon[edge+1]-polygon[edge]).orthogonal().normalized()
		var wing := out.orthogonal()*7
		var arrow := PackedVector2Array([mid+wing,mid+out*10,mid-wing,mid+wing])
		h.draw_polyline(arrow,h.NIGHT,4.0,true)
		h.draw_colored_polygon(arrow.slice(0,3),tint)


func _tip(hovered: String) -> String:
	var status: String = edit.status()
	if NOTES.has(status):
		return ui.l(NOTES[status][0],NOTES[status][1])
	var hit: String = h.hit(h.cursor)
	if hit.begins_with("room/paint/") and not h.w.mobile:
		var i := hit.get_slice("/",2).to_int()
		var name: Array = FLOORS[i] if edit.surface=="floor" else HUES[i]
		return ui.l(name[0],name[1])
	if edit.surface == "wall":
		return ui.l("Выберите цвет стен и штор","Choose a wall and curtain colour")
	if edit.surface == "floor":
		return ui.l("Выберите паркет или плитку","Choose wood or tile flooring")
	if hovered != "":
		return edit.title(hovered)
	if edit.selected == "":
		return ui.l("Перетащите мебель или откройте «Предметы»","Drag furniture or open the list")
	var name: String = edit.title(edit.selected)
	if h.w.mobile or h.small:
		return name+"  ·  "+ui.l("Нажмите на пол","Tap the floor")
	return name+"  ·  "+ui.l("Стрелки двигают, R поворачивает, Z отменяет шаг","Arrows move, R rotates, Z undoes")


func editor(yy: float) -> Array:
	_toolbar()
	_fine_controls(yy)
	var hover := ""
	if not h.w.mobile and not edit.dragging and not ui.busy() and h.cursor.y < yy-38 and h.hit(h.cursor)=="":
		hover = edit.pick(h.get_viewport().get_mouse_position())
		if hover != "" and hover != edit.selected:
			_marker(edit.plan().pieces[hover],true)
	if edit.surface == "items" and edit.item():
		_marker(edit.item(),false)
	var tip := _tip(hover)
	if not h.short or edit.status() != "":
		h._hint(tip,yy-9,h.size.x-h.margin*2,h.size.x/2)
	var row := [["room/done",ui.l("Готово","Done"),"confirm"]]
	if edit.selected != "" and edit.surface == "items":
		row.append(["room/turn",ui.l("Поворот" if h.small else "Повернуть","Rotate"),"rotate"])
	row.append(["room/undo",ui.l("Назад" if h.small else "Шаг назад","Undo"),"undo"])
	row.append(["room/reset",ui.l("Сброс" if h.small else "Сбросить","Reset"),"clock"])
	row.append(["room/cancel",ui.l("Отмена","Cancel"),"back"])
	return row
