extends RefCounted
## В сохранениях v1 не было рельефа и начального квартала.
## Восстанавливаем только данные карты, необходимые для переноса в текущую сетку.
const Types = preload("res://scripts/harbor/building_types.gd")
const VERSION := 1
const RADII := Vector2(60,50)
const PIER_START := 42
const RING := Vector2i(34,26)
const WALK_EDGE := 0.855
const FALLS := Rect2i(-7,-20,5,8)
const HILLS := [
	Rect2i(-19,-9,4,4), Rect2i(17,-7,5,3), Rect2i(8,15,4,3),
	Rect2i(-31,-22,5,4), Rect2i(23,-36,6,5), Rect2i(39,-19,5,6),
	Rect2i(42,9,6,4), Rect2i(-46,2,7,5), Rect2i(-18,31,5,6),
	Rect2i(17,30,6,5), Rect2i(-10,-39,6,5)
]
const NAMES := ["Луна","Барсик","Ириска","Маркиз","Соня","Пончик","Рыжик","Снежок","Тучка","Мурка","Уголёк","Пушок"]
const REQUESTS := ["flowers","bench","palm","road","cafe","shop","house","sand","hill"]
const SURFACES := ["road","path","highway","rail","blvd","flamingotile","pawtile","parking"]
const TERRAIN := ["t_grass","sand","t_water","hill","t_mountain","t_dry","t_meadow"]
const SMALL := ["palm","bench","flowers","platform","umbrella","domino","cushion","lantern","cattree","jacaranda","statue","billboard"]
const QUICK := ["house","palm","bench","flowers","shop","cafe","road","hill","sand","hall"]

static var ITEMS := QUICK.duplicate()


static func _static_init() -> void:
	for tab in Types.TABS:
		for id in tab.tools:
			var kind := Types.kind(id)
			if kind not in ITEMS:
				ITEMS.append(kind)


static func door_at(tile: Vector2i, turn: int, kind: String) -> Vector2i:
	var distance := 1 if kind in TERRAIN or kind in SURFACES or kind in SMALL or kind == "lamp" else 2
	return tile + [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][turn%4] * distance


static func radius(x: float, z: float) -> float:
	return (Vector2(x,z)/RADII).length()


static func blocked(cell: Vector2i) -> bool:
	if FALLS.has_point(cell):
		return true
	for hill in HILLS:
		if hill.has_point(cell):
			return true
	return false


static func road(x: int, z: int) -> bool:
	var avenue := (absi(x)<=1 and z>=-6 and z<PIER_START) or (absi(z-1)<=1 and absi(x)<=23)
	var square := (z==-5 and absi(x)<7) or (absi(x)<=2 and z>=-4 and z<=-1)
	var blocks := (absi(x) in [7,15] and absi(z)<=12) or (absi(z)==12 and absi(x)<=15)
	# Объездная и продолжение проспекта лежат целиком за пределами старых участков.
	var ring := (absi(x)==RING.x and absi(z)<=RING.y) or (absi(z)==RING.y and absi(x)<=RING.x)
	return avenue or square or blocks or ring or (x==0 and z>=-19 and z<=-12)


static func starter() -> Array:
	var rows := []
	for data in [
		["cafe",-4,-2,1], ["hall",4,-2,0], ["house",-4,-8,2], ["house",0,-8,0],
		["house",4,-8,3], ["shop",-10,-2,3], ["lighthouse",17,-13,0], ["fountain",0,-3,0],
		["house",9,5,1], ["house",-9,5,0], ["house",10,-6,2], ["cafe",-18,-2,3],
		["house",-10,-14,1], ["house",10,-14,0], ["cafe",4,15,2], ["house",-5,15,3]
	]:
		rows.append([data[0],data[1],data[2],0,data[3],0])
	for p in [Vector2i(-3,4),Vector2i(3,4),Vector2i(-6,-4),Vector2i(6,-4),
		Vector2i(10,-2),Vector2i(-8,-6),Vector2i(-11,3),Vector2i(11,3),
		Vector2i(-4,9),Vector2i(5,9),Vector2i(-2,-9),Vector2i(1,-10),
		Vector2i(-20,-4),Vector2i(-19,-5),Vector2i(18,9),Vector2i(-14,-13)]:
		rows.append(["palm",p.x,p.y,p.x+p.y,0,0])
	for s in [-1,1]:
		for z in [3,8,13,19]:
			rows.append(["lamp",2*s,z,0,0,0])
		for p in [Vector2i(2,-18),Vector2i(9,-17),Vector2i(19,-10),Vector2i(23,-2),
			Vector2i(23,4),Vector2i(20,9),Vector2i(13,15),Vector2i(7,18),Vector2i(3,20)]:
			rows.append(["palm",s*p.x,p.y,s*p.y,0,0])
		for x in [14,21]:
			rows.append(["lamp",s*x,3,0,0,0])
			rows.append(["bench",s*x,-1,0,0,0])
			rows.append(["flowers",s*(x-1),-1,0,0,0])
		rows.append(["bench",2*s,17,-s,0,0])
		rows.append(["lamp",8*s,-13,0,0,0])
		rows.append(["lamp",8*s,13,0,0,0])
		rows.append(["lamp",6*s,-1,0,0,0])
		rows.append(["flowers",3*s,3,0,0,0])
		rows.append(["flowers",5*s,3,0,0,0])
		rows.append(["bench",4*s,3,2,0,0])
		rows.append(["flowers",2*s,-6,0,0,0])
	return rows
