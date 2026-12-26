extends SceneTree
## Проверяем именно браузерный синтез. Файл настроек игрока не трогаем.
class TestMusic extends "res://scripts/harbor/music.gd":
	func _load_settings() -> void:
		pass

	func _save_audio() -> void:
		pass

var music := TestMusic.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	seed(500)
	music._web = true
	music.waiting_for_input = true
	music.hour = 10
	root.add_child(music)
	music.set_process(false)
	check(music.audible() and music._mood=="morning","Нет утренней музыки")
	music._render_chunks(5000000)
	check(not music._chunks.is_empty(),"Не создан звук для браузера")
	music._process_web()
	check(music._due<0,"Воспроизведение ушло вперёд до нажатия")
	var gesture := InputEventScreenTouch.new()
	gesture.pressed = true
	music._input(gesture)
	music._process_web()
	await create_timer(0.1).timeout
	var player: AudioStreamPlayer = music._wplayers[0]
	check(not music.waiting_for_input and player.playing,"После касания музыка не играет")
	if player.stream:
		var wav: AudioStreamWAV = player.stream
		var bytes := wav.data
		var peak := 0
		for i in range(0,bytes.size(),128):
			peak = maxi(peak,absi(bytes.decode_s16(i)))
		check(wav.stereo and wav.mix_rate==32000 and peak>128,"Вместо музыки тишина")
		print("Пиковая амплитуда стереофрагмента — ",peak)
	music.set_music(false)
	music._process_web()
	check(not player.playing and not music.audible(),"Не отключается музыка")
	music.choose("beach")
	check(music.audible() and music.track=="beach" and music._mood=="beach","Не включается пляжный трек")
	check(music._chunks.is_empty(),"Осталась очередь предыдущей композиции")
	for i in 10:
		music.adjust(-10)
	check(not music.audible() and music.music_vol==0,"Неверная нижняя граница громкости")
	music.enable()
	check(music.audible(),"Нельзя включить музыку после уменьшения громкости до нуля")
	for i in 12:
		music.adjust(10)
	check(music.music_vol==1,"Неверная верхняя граница громкости")
	music.hour = 18
	music.choose("auto")
	check(music._mood=="sunset","На закате не сменилась музыка")
	# Даём аудиопотоку время закончить остановку последнего фрагмента.
	music.queue_free()
	await create_timer(0.15).timeout
	print("Проверка музыки. Ошибок — ",failures)
	quit(1 if failures else 0)
