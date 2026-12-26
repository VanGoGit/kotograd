extends RefCounted
## Идентификаторы зданий, типов комнат и элементов рельефа.
const D = preload("res://scripts/defs.gd")
const ALIASES := {"townhall":"hall","t_sand":"sand","t_hill":"hill"}
const TABS := D.TABS
const ORIGINAL := ["house","shop","cafe","hall"]


static func kind(id: String) -> String:
	return ALIASES.get(id,id)


static func source(k: String) -> String:
	return ALIASES.find_key(k) if k in ["hall","sand","hill"] else k


static func data(k: String) -> Dictionary:
	return D.DEFS.get(source(k),{})


static func category(k: String) -> int:
	var id := source(k)
	for i in TABS.size():
		if id in TABS[i].tools:
			return i
	return -1


static func housing(k: String) -> bool:
	return data(k).has("cap")


static func room(k: String) -> String:
	if k in ORIGINAL:
		return k
	if housing(k):
		return "house"
	if category(k)==3:
		return "shop"
	if category(k)==4 and k not in ["farm","pier"]:
		return "cafe"
	return ""
