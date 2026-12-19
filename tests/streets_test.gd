extends SceneTree
## Модули улиц, примыкания дорожек и свободные места под тротуары.
const Game = preload("res://scripts/world.gd")
const D = preload("res://scripts/defs.gd")
const Land = preload("res://scripts/harbor/terrain_land.gd")
const Roads = Land.Roads
const Shapes = Roads.Shapes
const W := D.W
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_geometry()
	_street()
	print("streets_test errors=",failures)
	quit(1 if failures else 0)


func _geometry() -> void:
	for kind in ["road","highway"]:
		for mask in 16:
			var m := Shapes.new()
			Roads.draw(m,kind,mask,0,false,false)
			var valid := m.frame == Transform3D.IDENTITY and not m.vertices.is_empty()
			for p in m.vertices:
				if not p.is_finite() or absf(p.x) > 1.601 or absf(p.z) > 1.601:
					valid = false
					break
			check(valid, "Cell bounds / "+kind+str(mask))
			if mask in [5,10]:
				var half := 1.6
				for p in m.vertices:
					if p.y > 0.12:
						half = minf(half,absf(p.x if mask == 5 else p.z))
				check(half >= 1.4 and half < 1.6,"Space for two lanes and kerbs")
			if mask in [3,6,9,12]:
				check(m.colors.has(Roads.YELLOW),"Turning lane / "+str(mask))
			check(m.vertices.size() < 3*220,"Street mesh budget")


func _street() -> void:
	var w := Game.new()
	w.mapgen._gen_map(17)
	var i := Land.CHUNK*(W+1)
	for x in range(-4,5):
		for y in range(-4,5):
			var k := i + x + y*W
			w.objs[k] = null
			w.terrain[k] = D.GRASS
	for y in [-1,0,1]:
		w.place_obj(i+y*W,"road",0,0.0)
	var land := Land.new()
	land.update_soil(w.terrain)
	var r := land.roads
	var plain := r.tile(w,i)
	w.place_obj(i+1,"path",0,0.0)
	check(r.tile(w,i).colors.has(Roads.MINT), "Crosswalk to path")
	check(not w.crosswalks.has(i), "Visual crossing leaves transport logic intact")
	w.objs[i].decor = "bench"
	check(r.tile(w,i) != plain and not r.tile(w,i).colors.has(Roads.MINT),"Kerb extension under furniture")
	w.objs[i].erase("decor")
	w.remove_obj(w.objs[i+1])
	check(r.tile(w,i) == plain, "Cached geometry after removing path")
	var chunk := Land.chunk_index((i-1)%W, i/W)
	land.chunk(w,chunk).free()
	var center := Vector2(i%W+0.5,i/W+0.5)*D.T
	var verge := center-Vector2(2.42*D.T/Land.STEP,0)
	check(is_equal_approx(land.height_at(verge,w.objs),0.16+Roads.RISE),"Level sidewalk across chunk boundary")
	check(is_equal_approx(land.height_at(center-Vector2(D.T,0),w.objs),0.16),"Do not pave entire neighbouring cell")
	var diagonal := Roads.walk_mask(w,i+2*W-1)
	check(Roads.on_walk(diagonal,1.0,-1.0),"Pavement wraps the corner")
	check(not Roads.on_walk(diagonal,-1.0,1.0),"Pavement stays on the near corner")
	w.place_obj(i-1,"house",0,0.0)
	land.chunk(w,chunk).free()
	check(land.walks[i-1] == 0,"Yield sidewalk to house")
	w.remove_obj(w.objs[i-1])
	w.terrain[i-1] = D.WATER
	land.update_soil(w.terrain)
	land.chunk(w,chunk).free()
	check(land.walks[i-1] == 0,"No pavement in water")
	w.free()
