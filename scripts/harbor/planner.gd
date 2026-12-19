extends Node3D
## A stroke is one undo operation. Save only the land, object and money
## touched by it, so undo never rewinds the day or the lives of the cats.
const D = preload("res://scripts/defs.gd")
const Land = preload("res://scripts/harbor/terrain_land.gd")
const W := D.W
const UVS := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
const PAINT := ["road","path","highway","rail","blvd","bulldoze","pawtile","flamingotile","flowers","palm","lantern","bench"]
var stage
var world
var preview: Node3D
var pad := MeshInstance3D.new()
var paint := ShaderMaterial.new()
var site := -1
var turn := 0
var style := 0
var status := {}
var history: Array = []
var stroke: Array = []
var stroke_cost := 0.0
var painted := {}
var trail := MeshInstance3D.new()
var confirmed := false
var previous := -1
var checked_coins := 0


func setup(game) -> void:
	stage = game
	world = game.world
	var square := PlaneMesh.new()
	square.size = Vector2.ONE
	pad.mesh = square
	pad.position.y = 0.13
	paint.shader = preload("res://scripts/harbor/footprint.gdshader")
	pad.material_override = paint
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pad)
	var ribbon := ShaderMaterial.new()
	ribbon.shader = preload("res://scripts/harbor/brush_trail.gdshader")
	ribbon.render_priority = 1
	trail.material_override = ribbon
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.top_level = true
	add_child(trail)
	visible = false


func active() -> bool:
	return world.tool != "hand"


func brush() -> bool:
	return world.tool in PAINT or world.tool.begins_with("t_")


func select(kind: String) -> void:
	finish()
	world.select_tool(kind)
	if world.tool != kind:
		return
	world.info_target = null
	visible = active()
	stage.terrain.land.lawn.set_shader_parameter("show_plots",visible)
	stage.terrain.water.set_shader_parameter("show_plots",visible)
	paint.set_shader_parameter("removal",kind == "bulldoze")
	trail.material_override.set_shader_parameter("removal",kind == "bulldoze")
	if preview:
		preview.queue_free()
		preview = null
	site = -1
	turn = 0
	confirmed = false
	if not active():
		return
	if stage.get("activity"):
		stage.activity.stop()
	stage.route.clear()
	stage.destination = -1
	style = randi() % 1000
	if not kind.begins_with("t_") and kind != "bulldoze":
		preview = stage.terrain.model(kind,style)
		add_child(preview)
	paint.set_shader_parameter("fill_plot",preview == null)
	var hit: Vector3 = stage.focus
	if not stage.overview:
		hit = stage.mayor.position + Vector3.FORWARD.rotated(Vector3.UP,stage.yaw)*4.0
	point(stage.index(hit))


func fit_site() -> void:
	# Search rings around the camera, with cheap filters before can_place.
	# This also works for a station, a waterfront building or a hilltop.
	if not active():
		return
	var d := D.def(world.tool)
	if d.get("wonder",false) and world.wonder_built(world.tool):
		stage.ui.toast(tr("Эта достопримечательность уже есть в городе"))
		return
	if not world.unlimited and world.coins < d.get("cost",0):
		stage.ui.toast(tr("Не хватает монеток"))
		return
	var middle := Vector2i(stage.pixel(stage.focus)/D.T)
	for ring in maxi(W,D.H):
		for y in range(maxi(0,middle.y-ring),mini(D.H,middle.y+ring+1)):
			for x in range(maxi(0,middle.x-ring),mini(W,middle.x+ring+1)):
				if absi(y-middle.y)!=ring and absi(x-middle.x)!=ring:
					continue
				var i := y*W+x
				if d.get("need_water",false) and (world.terrain[i]==D.WATER or not world.DIRS.any(func(v):
					return world.in_map(x+v.x,y+v.y) and world.terrain[(y+v.y)*W+x+v.x]==D.WATER)):
					continue
				if d.get("need_high",false) and not world.is_high(i):
					continue
				if check(i).ok:
					point(i)
					confirmed = true
					stage.show_at(stage.pixel(position),28.0)
					return
	stage.ui.toast(stage.ui.l("Нет подходящей площадки","No suitable site"))


func _trace(start: int) -> void:
	# One surface for the whole drag. Only redraw when it actually grew.
	if stroke.size() == start:
		return
	for j in range(start,stroke.size()):
		painted[stroke[j][0]] = true
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var land: Land = stage.terrain.land
	for i: int in painted:
		var x := i % W
		var y := i / W
		mesh.surface_set_color(Color(float(x > 0 and painted.has(i-1)),
			float(x+1 < W and painted.has(i+1)), float(painted.has(i-W)), float(painted.has(i+W))))
		var h := land.heights(i)
		if world.terrain[i] == D.WATER and world.objs[i] == null:
			h = Vector4.ONE * Land.SEA
		# Use the same triangle diagonal as the road and the lawn.
		for k in [0,1,2,0,2,3]:
			var uv: Vector2 = UVS[k]
			mesh.surface_set_uv(uv)
			mesh.surface_add_vertex(Vector3((x+uv.x)*Land.STEP,h[k]+0.24,(y+uv.y)*Land.STEP))
	mesh.surface_end()
	trail.mesh = mesh


func check(i: int) -> Dictionary:
	if i < 0 or i >= W*D.H:
		return {"ok":false}
	var o = world.objs[i]
	var tool: String = world.tool
	if tool == "bulldoze":
		if o == null:
			return {"ok":false}
		var natural: bool = D.def(o.t).get("natural",false)
		return {"ok":not natural or world.unlimited or world.coins >= 2.0, "reason":tr("Нужно 2 монетки")}
	if o != null and not o.has("decor") and ((tool == "rail" and o.t == "road") or (tool == "road" and o.t == "rail")):
		return {"ok": world.unlimited or (world.max_cats >= 6 and world.coins >= 6), "cost":6,
			"reason": tr("Не хватает монеток") if world.max_cats >= 6 else tr("Пока закрыто")}
	return world.can_place(tool,i%W,i/W)


func point(i: int) -> void:
	site = i
	status = check(i)
	checked_coins = int(world.coins)
	pad.visible = active() and i >= 0 and i < W*D.H
	if not pad.visible:
		if preview:
			preview.visible = false
		return
	var w := D.size_of(world.tool)
	var origin := i
	if world.tool == "bulldoze" and world.objs[i] != null:
		w = world.objs[i].w
		origin = world.objs[i].i
	position = stage.cell(origin) + Vector3(1,0,1)*1.6*(w-1)
	if origin%W+w <= W and origin/W+w <= D.H:
		position.y = stage.terrain.base_y(origin,w)
	position.y += 0.075
	var side := Land.STEP*w
	pad.scale = Vector3(side+0.64,1,side+0.64)
	paint.set_shader_parameter("side",side)
	paint.set_shader_parameter("blocked",not status.ok and not painted.has(i))
	if preview:
		preview.visible = status.ok
		if status.ok and world.tool in D.STREET_DECOR:
			var pose: Transform3D = stage.terrain.decor_pose(origin, turn)
			preview.transform = transform.affine_inverse() * pose
			preview.position.y += 0.10
		else:
			preview.position = Vector3.ZERO
			preview.rotation.y = turn * PI/2


func nudge(offset: Vector2i) -> void:
	var start: int = site if site >= 0 else stage.index(stage.focus)
	var p := Vector2i(start % W,start/W) + offset
	if world.in_map(p.x,p.y):
		confirmed = true
		point(p.y*W+p.x)


func rotate_site() -> void:
	turn = (turn+1)%4
	point(site)


func draw_to(i: int) -> void:
	if i < 0 or previous == i:
		return
	var start := stroke.size()
	if previous >= 0:
		# Use connected cells even when a drag crosses several per frame.
		var a := Vector2i(previous%W,previous/W)
		var b := Vector2i(i%W,i/W)
		while a != b:
			if absi(a.x-b.x) >= absi(a.y-b.y):
				a.x += signi(b.x-a.x)
			else:
				a.y += signi(b.y-a.y)
			apply(a.y*W+a.x,false)
	else:
		apply(i,true)
	_trace(start)
	previous = i
	point(i)


func apply(i: int, first := true) -> bool:
	var r := check(i)
	if not r.ok:
		if first:
			stage.ui.toast(r.get("reason",tr("Здесь занято")))
		return false
	var obj = world.objs[i]
	var copy = obj.duplicate(true) if obj != null else null
	var cost: float = world.coins
	var land: int = world.terrain[i]
	world.apply_tool(i%W,i/W,first)
	var placed = world.objs[i]
	if placed != null and placed.t == world.tool and not is_same(obj,placed):
		placed.turn = turn
		placed.v = style
		if placed.has("decor") and obj != null:
			placed.decor_turn = obj.get("turn",0)
			placed.decor_v = obj.v
	elif placed != null and is_same(obj,placed):
		if placed.has("decor") and placed.decor == world.tool:
			placed.decor_turn = turn
			placed.decor_v = style
		elif not placed.has("decor"):
			placed.erase("decor_turn")
			placed.erase("decor_v")
	stroke.append([i,land,copy,cost-world.coins])
	stroke_cost += cost-world.coins
	return true


func commit() -> void:
	if active() and apply(site):
		finish()
		point(site)
		confirmed = false


func finish(celebrate := true) -> void:
	previous = -1
	if stroke.is_empty():
		return
	history.append(stroke)
	stroke = []
	stroke_cost = 0.0
	var brushed := not painted.is_empty()
	painted.clear()
	trail.mesh = null
	if history.size() > 32:
		history.pop_front()
	# Один взмах лапой на всё размещение, даже если провели целую улицу.
	if celebrate and world.tool != "bulldoze" and not world.tool.begins_with("t_") and stage.get("mayor"):
		stage.mayor.celebrate()
	stage.after_edit()
	if brushed:
		point(site)


func undo() -> void:
	finish(false)
	if history.is_empty():
		return
	var changes: Array = history.back()
	var refund := 0.0
	for change in changes:
		refund += change[3]
	if world.coins+refund < 0:
		stage.ui.toast(tr("Не хватает монеток"))
		return
	history.pop_back()
	changes.reverse()
	for change in changes:
		var i: int = change[0]
		var o = world.objs[i]
		var old = change[2]
		world.terrain[i] = change[1]
		if o != null and old != null and o.t == old.t:
			for key in ["decor","decor_turn","decor_v"]:
				if old.has(key):
					o[key] = old[key]
				else:
					o.erase(key)
		else:
			if o != null:
				world.remove_obj(o)
				world._release_building(o.i,o)
			if old != null:
				var restored: Dictionary = world.place_obj(old.i,old.t,old.v,old.build)
				restored.merge(old,true)
	world.info_target = null
	world.coins += refund
	world.objs_version += 1
	world.ground.compute_shore()
	world.recalc()
	world.rebuild_maps()
	stage.after_edit()
	if active():
		point(site)
	world.sound.play("dig")
