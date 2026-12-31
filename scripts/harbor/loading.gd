extends Control
## Статическая картинка движка появляется до чтения настроек. Сначала
## выводим выбранную открытку, затем загружаем тяжёлые ресурсы города.
var winter := false
var postcard: Texture2D


static func new_year(config: ConfigFile) -> bool:
	if OS.has_feature("web"):
		# При быстрой перезагрузке страницы IndexedDB может ещё хранить
		# прежний файл. Заставка уже прочитала свежий выбор из localStorage.
		var mirrored = JavaScriptBridge.get_interface("window").kotogradWinter
		if mirrored is bool:
			return mirrored
	var selected = config.get_value("game","new_year",true)
	return selected if selected is bool else true


static func web_season(on: bool) -> void:
	if OS.has_feature("web"):
		# Оболочка читает эту копию до монтирования user://.
		JavaScriptBridge.eval("window.kotogradSeason?.(%s)" % str(on))


func _ready() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kotogradLoading?.()")
	elif DisplayServer.get_name() != "headless":
		var config := ConfigFile.new()
		config.load("user://settings.cfg")
		winter = new_year(config)
		postcard = load("res://splash_winter.png" if winter else "res://splash.png")
		resized.connect(queue_redraw)
		await RenderingServer.frame_post_draw
	get_tree().change_scene_to_file.call_deferred("res://scenes/harbor.tscn")


func _draw() -> void:
	if not postcard:
		return
	# В портретном окне сохраняем вывеску целиком, в широком — уши и колпак.
	var height := minf(maxf(size.y,size.x*.625),minf(size.x*1.1875,size.y*1.275))
	var extent := postcard.get_size() * height / postcard.get_height()
	draw_rect(Rect2(Vector2.ZERO,size),Color("12163c") if winter else Color("292452"))
	draw_rect(Rect2(0,0,size.x,size.y*.5),Color("161648") if winter else Color("4c398b"))
	draw_texture_rect(postcard,Rect2((size-extent)*.5,extent),false)
