extends RefCounted
## Мерки и крой хранятся в wardrobe.py, палитры — в outfits.gd. К одному пиджаку можно надеть и кепку, и очки.
const Studio = preload("res://scripts/harbor/studio.gd")
const COAT := "187f94"
const TRIM := "244a69"
const COLLAR := "fff2bc"
const PANTS := "454066"
const FLEECE := Color("fff4db")
const SCARLET := Color("ee3547")
# Цвет шапки и шарфа. Окрас задаёт устойчивую пару и для гостя без id.
const WOOL := [
	[Color("bd2451"),Color("ffb735")], [Color("195fa2"),Color("ef4548")],
	[Color("138179"),Color("eb3c57")], [Color("773c94"),Color("ffaf25")],
	[Color("f48b21"),Color("2167a1")], [Color("e44376"),Color("226f69")],
]


static func wool(coat: String) -> Array:
	return WOOL[coat.hash() % WOOL.size()]


static func beanie(coat: String) -> Mesh:
	return Studio.recolor("hat_beanie",{COAT:wool(coat)[0],TRIM:FLEECE})


static func scarf(coat: String, mayor := false) -> Mesh:
	var color: Color = Color("008679") if mayor else wool(coat)[1]
	return Studio.recolor("wear_scarf",{COAT:color,TRIM:Color("ffcb42") if mayor else FLEECE})


static func _tinted(model: String, tint: Color) -> Mesh:
	return Studio.recolor(model,{COAT:tint, TRIM:tint.darkened(.18)})


static func _fit(part: MeshInstance3D, layers: Array[Mesh]) -> void:
	# Дополнительные детали следуют за поворотом головы или корпуса.
	part.mesh = null if layers.is_empty() else layers[0]
	var extras := maxi(0,layers.size()-1)
	while part.get_child_count() > extras:
		part.get_child(-1).free()
	for i in extras:
		if i >= part.get_child_count():
			var extra := MeshInstance3D.new()
			extra.material_override = part.material_override
			extra.material_overlay = part.material_overlay
			part.add_child(extra)
		var layer := part.get_child(i) as MeshInstance3D
		layer.mesh = layers[i+1]


static func headwear(part: MeshInstance3D, o: Dictionary, winter_coat := "") -> void:
	var layers: Array[Mesh] = []
	if o.has("hat"):
		layers.append(_tinted("hat_"+o.hat,Color(o.hc)))
		if o.get("badge",false):
			layers.append(Studio.mesh("hat_badge"))
	elif winter_coat != "":
		layers.append(beanie(winter_coat))
	if o.get("phones",false):
		layers.append(_tinted("hat_phones",Color(o.w)))
	if o.get("mask",false):
		layers.append(Studio.mesh("hat_mask"))
	for kind in ["goggles","shades","glasses"]:
		if o.get(kind,false):
			layers.append(Studio.mesh("hat_"+kind))
			break
	_fit(part,layers)


static func shirt(cut: String, coat: Color, trim: Color, collar: Color, pants: Color) -> Mesh:
	return Studio.recolor("wear_"+cut,{COAT:coat, TRIM:trim, COLLAR:collar, PANTS:pants})


static func _cut(o: Dictionary, key: String) -> String:
	if key.begins_with("wear:"):
		var style := key.get_slice(":",1)
		return "dress" if style == "skirt" else style
	if o.get("badge",false):
		return "service"
	if o.get("steth",false):
		return "medic"
	match key.get_slice("+",0):
		"surfer","lifeguard","trainer","yogi","coach":
			return "surfshirt"
		"fisher","washer":
			return "raincoat"
		"farmer","worker","builder","mechanic","docker","electrician","plumber","recycler":
			return "overalls"
		"baker","barista","pizza","sushi","icecream","groomer","burgercook","taco","donut", \
				"boba","juicer","florist","barber","stylist","artist","seamstress","laundry":
			return "apron"
		"tourist","blogger":
			return "aloha"
		"skater","developer","gamedev","sysadmin","musician","dj","clubdj","arcademan":
			return "hoodie"
		"bowler","zookeeper","journalist","marinebio","vendor":
			return "guayabera"
		"mail","courier","waiter","concierge","usher","seller","librarian","bookseller":
			return "vest"
		"dentist","pharmacist","scientist","masseur","nanny","fan":
			return "tee"
	return "tee" if o.s == o.t else "uniform"


static func uniform(part: MeshInstance3D, o: Dictionary, key: String, winter_coat := "") -> String:
	var cut := _cut(o,key)
	var collar := Color(o.w)
	var trim := Color(o.t)
	# Контрастная полоса на спортивной форме имеет цвет вставки.
	if cut == "surfshirt" and not key.begins_with("wear:"):
		collar = trim if o.s != o.t else Color("fff3d4")
		trim = Color(o.s).lightened(.36)
	elif cut == "apron" and o.s == o.w:
		collar = trim
	var layers: Array[Mesh] = [shirt(cut,Color(o.s),trim,collar,Color(o.l))]
	if winter_coat != "" and not o.has("scarf"):
		layers.append(scarf(winter_coat))
	for kind in ["scarf","satchel","pack"]:
		if o.has(kind):
			layers.append(_tinted("wear_"+kind,Color(o[kind])))
	_fit(part,layers)
	return cut
