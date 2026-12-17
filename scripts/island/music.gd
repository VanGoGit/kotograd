extends "res://scripts/sound.gd"
## Один и тот же проигрыватель живёт между перезагрузками островов.
var waiting_for_input := OS.has_feature("web")


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			waiting_for_input = false
			set_process_input(false)


func _process_web() -> void:
	# Пока браузер ждёт первого нажатия, можно подготовить звук, но не запускать таймер.
	if waiting_for_input:
		if music_on:
			_lpa = 1.0-exp(-TAU*_lp_cut/SR)
			_render_chunks(4000)
		return
	super()


func audible() -> bool:
	return music_on and music_vol>0.001


func enable() -> void:
	if music_vol<=0.001:
		set_volume("music",0.5)
	if not music_on:
		set_music(true)


func adjust(step: int) -> void:
	var volume := clampi(roundi(music_vol*100)+step,0,100)
	set_volume("music",volume/100.0)
	if volume>0 and not music_on:
		set_music(true)


func choose(id: String) -> void:
	enable()
	if track==id:
		return
	# В браузере не доигрываем очередь из двух шестисекундных фрагментов старого трека.
	if _web:
		_chunks.clear()
		_chunk.clear()
		_ov_head.clear()
		_voices.clear()
		_due = -1.0
		for player in _wplayers:
			player.stop()
	set_track(id)
