extends SceneTree
## Browser main scene, including the actual UI and round trips through city JSON v5.
const Game = preload("res://scenes/harbor.tscn")
const D = preload("res://scripts/defs.gd")
const CitySave = preload("res://scripts/saves.gd")
const Monitor = preload("res://tests/harbor_life_test.gd").Monitor
var errors := Monitor.new()
var checks := 0
var folder := ""
var g
var w
var ui


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)


func start() -> void:
	g = Game.instantiate()
	g.storage = folder
	root.add_child(g)
	await process_frame
	g.set_process(false)
	w = g.world
	ui = g.ui
	expect(g.started and not w.is_processing(), "One simulation clock")


func menus() -> void:
	for open in [ui.menu,ui.stats,ui.help,ui.handbook,ui.music_panel,ui.night_view,ui.maps,
			ui.found.bind(false),ui.found.bind(true),ui._open_goals,g.requests.open,ui.directory.bind(true),
			ui.directory.bind(false),ui.outfits.bind(false),ui.outfits.bind(true),ui.open_modal.bind(ui.settings_modal)]:
		open.call()
		await process_frame
		await process_frame
		expect(ui.busy(),"Missing modal "+open.get_method())
		ui.back()
		expect(not ui.busy(),"Modal did not close")
	ui.ride("bike")
	expect(g.mobility.mode=="bike","Bike")
	ui.ride("bike")
	expect(g.mobility.mode=="","Dismount")
	var cat: Dictionary = w.cats[0]
	ui.pet(cat)
	expect(ui.window.visible and w.pets_total > 0,"Pet and inspect")
	ui._toggle_wardrobe()
	await process_frame
	expect(ui.wardrobe.visible and not ui.window.visible,"No cards over dressing room")
	ui._pick_look(cat,"cloth","tee")
	ui._pick_look(cat,"acc","bow")
	ui.close_modals()
	ui._toggle_follow()
	g.position_camera(0)
	expect(is_same(w.follow_cat,cat),"Track resident")
	ui._toggle_follow()
	expect(cat.dressed and cat.acc == "bow","Casual wear and accessories")
	for i in w.objs.size():
		var o = w.objs[i]
		if o == null or o.i != i or D.def(o.t).get("natural",false):
			continue
		ui.inspect(i)
		if ui.busy():
			ui.back()
			continue
		expect(ui.window.visible,"No card for "+o.t)
		if o.t=="townhall":
			expect(ui.enter.visible,"Town hall door")
			ui.go_to_selected(true)
			for k in 110:
				g.move(0.1)
				if g.rooms.active:
					break
			expect(g.rooms.active,"Mayor entered city hall")
			g.shop(2,true)
			g.shop(1,false)
			expect(g.rooms.furniture.has(2) and g.rooms.outfit==1,"Room and jacket")
			g.rooms.leave()
		if o.t=="house":
			ui._upgrade_selected()
			expect(int(o.lvl)>1,"House upgrade")
		w.info_target = null
		ui._render_info()
	ui.set_zen(true,false)
	expect(ui.zen,"Zen")
	ui.set_zen(false,false)
	ui.set_build_hidden(true)
	expect(ui.build_hidden,"Minimal HUD")
	ui.action("show")


func painting() -> void:
	var pos: Vector2i = Vector2i(w.mapgen.start_spot())
	var i := (pos.y-2)*D.W + pos.x-3
	var p = g.planner
	var money: float = w.coins
	ui.choose("pier")
	p.fit_site()
	expect(p.status.ok and g.overview and p.confirmed, "Locate a free waterfront site")
	g.toggle_map()
	ui.choose("road")
	var before: Vector3 = g.mayor.position
	p.point(i)
	p.nudge(Vector2i.RIGHT)
	expect(p.site == i+1 and g.mayor.position == before,"Move site only")
	p.draw_to(i)
	p.draw_to(i+4)
	p.finish()
	expect(p.history.size()==1 and w.coins==money-15,"Connected street costs")
	for k in 5:
		expect(w.objs[i+k].t=="road","No road gap")
	p.undo()
	expect(w.coins==money and w.objs[i]==null and w.objs[i+4]==null,"Single undo")
	ui.choose("t_water")
	p.point(i)
	p.commit()
	expect(w.terrain[i]==D.WATER,"Terraform")
	ui.choose("road")
	p.point(i)
	p.commit()
	expect(w.coins==money-8,"Bridge cost")
	ui.choose("rail")
	expect(not p.check(i).ok,"Rail locked")
	w.unlimited = true
	ui.choose("rail")
	p.point(i)
	p.commit()
	expect(w.objs[i].t=="crossing","Rail crossing")
	ui.choose("house")
	p.point(i+2)
	p.rotate_site()
	p.commit()
	expect(w.objs[i+2].turn==1 and w.objs[i+2].build>0,"Rotation and building timer")
	g._process(0.1)
	w._update_construction(9)
	g.terrain.sync(0)
	expect(w.is_ready(i+2) and not g.terrain.works.has(i+2),"Building complete")
	ui.choose("hand")
	expect(g.controls.direction()==Vector3.ZERO,"Release walking input")


func _run() -> void:
	OS.set_environment("KOTO_TEST","1")
	OS.add_logger(errors)
	folder = ProjectSettings.globalize_path("res://build/harbor_test_"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(folder)
	await start()
	expect(w.cats.size()==8 and w.stats.cap==9,"Starter city")
	expect(w.mapgen.island=="bay" and w.saves.slot==0,"Default island")
	await menus()
	var record: String = w.saves.serialize()
	var mayor_before: Vector3 = g.mayor.position
	g.show_at(Vector2(15,100))
	var city_text: String = CitySave.new(w).serialize()
	expect(w.saves.save_game(),"Save with wardrobe")
	expect(not w.saves.add_copy("{}") and not w.saves.add_copy("invalid"),"Reject broken data")
	expect(w.saves.slot==0,"Broken import preserved current slot")
	g.free()
	await start()
	expect(w.cats[0].acc=="bow","Restored wardrobe")
	expect(g.rooms.outfit==1 and g.rooms.furniture.has(2),"Restored mayor")
	expect(g.mayor.position.distance_to(mayor_before)<0.2,"Save the mayor, not the aerial camera")
	expect(w.saves.select(1,{"town":false,"island":"isles","name":"Лагуна"}),"New slot")
	g.free()
	await start()
	expect(w.city_name=="Лагуна" and w.mapgen.island=="isles" and w.cats.is_empty(),"Clean island")
	expect(w.saves.slots()==[0,1],"Both saves")
	painting()
	expect(w.saves.save_game(),"Save new town")
	expect(w.saves.add_copy(city_text),"Import v5 copy")
	g.free()
	await start()
	expect(w.saves.slot==2 and w.saves.slots()==[0,1,2],"Copy in new slot")
	expect(w.cats.size()==8 and w.cats[0].acc=="bow","City JSON round trip")
	expect(w.saves.select(1),"Select prior map")
	g.free()
	await start()
	expect(w.unlimited and w.mapgen.island=="isles" and w.objs.any(func(o): return o!=null and o.t=="house" and o.turn==1),"Preserve rotation and sandbox")
	expect(CitySave.new(w).deserialize(record),"Export retains the v5 city data")
	g.free()
	await process_frame
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Harbor: ",checks," checks, ",errors.faults," faults")
	OS.remove_logger(errors)
	quit(1 if errors.faults else 0)
