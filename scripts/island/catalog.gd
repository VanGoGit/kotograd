extends RefCounted
## Единый каталог с 2D. Первые десять индексов и имена в старых сохранениях неизменны.
const D = preload("res://scripts/defs.gd")
const ALIASES := {"townhall":"hall","t_sand":"sand","t_hill":"hill"}
const SURFACES := ["road","path","highway","rail","blvd","flamingotile","pawtile","parking"]
const TERRAIN := ["t_grass","sand","t_water","hill","t_mountain","t_dry","t_meadow"]
const SMALL := ["palm","bench","flowers","platform","umbrella","domino","cushion","lantern","cattree","jacaranda","statue","billboard"]
const TABS := D.TABS
const QUICK := ["house","palm","bench","flowers","shop","cafe","road","hill","sand","hall"]
const QUICK_COST := [65,9,12,6,95,85,3,5,2,110]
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


static func title(k: String) -> String:
	if k=="cafe":
		return "Кафе"
	return data(k).get("name",k)


static func cost(k: String) -> int:
	var slot := QUICK.find(k)
	return QUICK_COST[slot] if slot>=0 else data(k).cost


static func housing(k: String) -> bool:
	return data(k).has("cap")


static func capacity(k: String, level := 0) -> int:
	# Как и в ранней 3D-версии, один базовый домик вызывает один рейс.
	return (1 if k=="house" else int(data(k).get("cap",0)))+level if housing(k) else 0


static func positions(k: String, level := 0) -> int:
	var n: int = {"hall":1,"shop":3,"cafe":2}.get(k,data(k).get("jobs",0))
	return n+level if n else 0


static func income(k: String, level := 0) -> int:
	var d := data(k)
	return ceili(float(d.get("tourism",0))*3.0)+level*2


static func next_cost(k: String, level: int) -> int:
	var prices := D.ups(source(k))
	return prices[level] if level<prices.size() else 0


static func requirement(k: String) -> String:
	var d := data(k)
	if d.has("need_water"):
		return "У берега или рядом с водой"
	if d.has("need_high"):
		return "На холме или в горах"
	if d.has("need_rail"):
		return "Вплотную к рельсам"
	if d.has("need_blvd"):
		return "Рядом с Голливудским бульваром"
	if d.has("wonder") or k=="hall":
		return "Один объект на остров"
	return ""


static func features(k: String, level := 0) -> String:
	var info: Array[String] = []
	if housing(k):
		info.append("Жильцов  %d" % capacity(k,level))
	if positions(k,level):
		info.append("Рабочих мест  %d" % positions(k,level))
	if income(k,level):
		info.append("+%d в день" % income(k,level))
	if next_cost(k,level):
		info.append("Ур. %d/3" % (level+1))
	return "   ·   ".join(info)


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


static func description(k: String) -> String:
	# Текст описывает действующие в 3D правила. В классике другие цены и симуляция.
	match k:
		"t_grass": return "Заменяет воду, песок или холм на ровный зелёный участок."
		"t_water": return "Обустройте пруд. Поверх воды можно проложить мост."
		"t_mountain","hill": return "Для большой постройки поднимите квадрат 3 × 3. На вершине можно поставить особняк."
		"road","rail": return "Через воду пройдёт мост, а на пересечении улицы и рельсов появится переезд."
		"platform","station": return "Соедините две остановки рельсами для поездок по острову."
		"airport","metro","helipad": return "Постройте два таких пункта, чтобы быстро перемещаться между районами."
		"house": return "Домик с ушками на крыше. Первый новосёл приплывёт на пароме."
		"shop": return "Загляните в магазин за новым нарядом для мэра."
		"hall": return "Здесь мэр выбирает мебель для своего кабинета."
		"parking","garage": return "Городская стоянка. Улучшайте её для дополнительного дохода."
		"highway": return "Широкая дорога для поездок на машине."
		"townhouse","apartments","cottage","condo","villa","bungalow","trailer","mansion":
			return "Новосёлы приплывут на пароме и поселятся здесь. Можно заглянуть к ним в гости."
	var d := data(k)
	if d.has("job"):
		return "Профессия — "+str(D.PROFESSIONS.get(d.job,"Сотрудник"))+". "+("Мэр может заглянуть внутрь." if room(k) else "Жители приходят сюда на работу.")
	return str(d.desc).get_slice(". ",0).trim_suffix(".")+"."
