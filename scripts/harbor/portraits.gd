extends SubViewport
## Тот же кот, что гуляет по городу. Примерочная независима от ночного света.
## Все неподвижные портреты используют одну камеру и обновляются одним кадром.
const Actor = preload("res://scripts/harbor/people_actor.gd")
const Studio = preload("res://scripts/harbor/studio.gd")
const Icons = preload("res://scripts/harbor/icons.gd")
const CELL := 1.65
const SIZE := 96
var camera := Camera3D.new()
var paint := {"paint": Studio.painted(preload("res://scripts/harbor/ink.gdshader"))}
var entries := {}
var dirty := false


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	gui_disable_input = true
	render_target_update_mode = UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_2X
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 5
	camera.far = 10.
	Studio.outline(camera,1.)
	add_child(camera)


func portrait(coat: String, key: String, female: bool, mayor := -1, show_accessory := false, winter := false) -> AtlasTexture:
	# В списке и карточке всегда видно мордочку. Повернуть котика только
	# для примерки, если выбранный предмет скрывается за спиной.
	var angle := .07
	if show_accessory:
		if "+pack:" in key:
			angle = -2.63
		elif "+satchel:" in key:
			angle = -.48
	var id := [coat,key,female,mayor,angle,winter]
	if entries.has(id):
		var current: AtlasTexture = entries[id].ref.get_ref()
		if current:
			return current
		entries[id].actor.free()
	var texture := AtlasTexture.new()
	texture.atlas = get_texture()
	texture.region = Rect2(0,0,SIZE,SIZE)
	texture.filter_clip = true
	var cat := Actor.new()
	cat.set_winter(winter)
	if mayor >= 0:
		cat.dress(paint,coat,Actor.JACKETS[mayor],mayor)
	else:
		cat.wear(paint,coat,key,female)
	cat.rotation = Vector3(.045,angle,0.)
	cat.pose(.34)
	add_child(cat)
	entries[id] = {"actor":cat,"ref":weakref(texture)}
	refresh()
	return texture


func refresh() -> void:
	if not dirty:
		dirty = true
		_layout.call_deferred()


func _layout() -> void:
	dirty = false
	for key in entries.keys():
		# Освободить место закрытых списков и предыдущего наряда.
		if not entries[key].ref.get_ref():
			entries[key].actor.free()
			entries.erase(key)
	if entries.is_empty():
		size = Vector2i(2,2)
		return
	var cols := ceili(sqrt(entries.size()))
	var rows := ceili(float(entries.size())/cols)
	var side := mini(SIZE,4096/cols)
	var dimensions := Vector2i(cols,rows)*side
	var changed_size := size != dimensions
	size = dimensions
	camera.size = CELL*rows
	var i := 0
	for entry in entries.values():
		var p := Vector2i(i%cols,i/cols)
		var texture: AtlasTexture = entry.ref.get_ref()
		var region := Rect2(p*side,Vector2i.ONE*side)
		if texture.region != region:
			texture.region = region
		elif changed_size:
			# Даже в прежней ячейке после смены размера меняются UV.
			texture.emit_changed()
		entry.actor.position = Vector3(p.x+.5-cols*.5,rows*.5-p.y-.945,0)*CELL
		i += 1
	render_target_update_mode = UPDATE_ONCE
	# При закрытии списка WebGL пересоздаёт буфер. Обновить его ещё
	# один раз после переноса камеры и моделей в меньший атлас.
	if changed_size and not RenderingServer.frame_post_draw.is_connected(_repaint):
		RenderingServer.frame_post_draw.connect(_repaint,CONNECT_ONE_SHOT)


func _repaint() -> void:
	render_target_update_mode = UPDATE_ONCE


## Два ракурса с общей фазой шага. При закрытии гардероба рендер останавливается.
class Fitting extends Control:
	var view := SubViewport.new()
	var camera := Camera3D.new()
	var models: Array[Actor] = []
	var canvas := TextureRect.new()
	var shadow: Texture2D = Icons.effects().halo
	var host
	var clock := .24
	var angle := -1.32

	func setup(ui, c: Dictionary, key: String, paint: Dictionary) -> void:
		host = ui
		if "+pack:" in key:
			angle = -2.62
		elif "+satchel:" in key:
			angle = -.85
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.own_world_3d = true
		view.transparent_bg = true
		view.gui_disable_input = true
		view.msaa_3d = Viewport.MSAA_2X
		view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		add_child(view)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = CELL
		camera.far = 10.
		camera.position = Vector3(0,.733,5)
		Studio.outline(camera,2.)
		view.add_child(camera)
		for i in 2:
			var model := Actor.new()
			model.wear(paint,c.color,key,c.sex == "female")
			view.add_child(model)
			models.append(model)
		canvas.texture = view.get_texture()
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(canvas)
		resized.connect(_fit)
		_fit()

	func _fit() -> void:
		view.size = Vector2i(size*2).maxi(2)

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or size.y < 1:
			return
		clock += delta
		var distance := size.x/size.y*CELL*.228
		var walk: bool = host.fitting_walk
		for i in 2:
			var cat := models[i]
			cat.position.x = (-distance if i == 0 else distance)
			cat.rotation = Vector3(.055,.11 if i == 0 else angle+.19*sin(clock*.93),0)
			cat.pose(clock,walk)

	func _draw() -> void:
		var footprint := Vector2(123,19)
		for fraction in [.272,.728]:
			var center := Vector2(size.x*fraction,size.y-10.)
			draw_texture_rect(shadow,Rect2(center-footprint*.5,footprint),false,Color("77385a55"))
