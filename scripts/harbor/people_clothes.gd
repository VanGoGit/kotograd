extends RefCounted
## Мерки и крой хранятся в wardrobe.py. От классической игры берём выбор
## жителя и палитру. К одному пиджаку можно надеть и кепку, и очки.
const Studio = preload("res://scripts/harbor/studio.gd")
const COAT := "187f94"
const TRIM := "244a69"
const COLLAR := "fff2bc"
const PANTS := "454066"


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
			part.add_child(extra)
		var layer := part.get_child(i) as MeshInstance3D
		layer.mesh = layers[i+1]


static func headwear(part: MeshInstance3D, o: Dictionary) -> void:
	var layers: Array[Mesh] = []
	if o.has("hat"):
		layers.append(_tinted("hat_"+o.hat,Color(o.hc)))
		if o.get("badge",false):
			layers.append(Studio.mesh("hat_badge"))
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


static func uniform(part: MeshInstance3D, o: Dictionary, key: String) -> String:
	var cut := _cut(o,key)
	var collar := Color(o.w)
	var trim := Color(o.t)
	# В классической игре контрастная полоса на спортивной форме имеет цвет вставки.
	if cut == "surfshirt" and not key.begins_with("wear:"):
		collar = trim if o.s != o.t else Color("fff3d4")
		trim = Color(o.s).lightened(.36)
	elif cut == "apron" and o.s == o.w:
		collar = trim
	var layers: Array[Mesh] = [shirt(cut,Color(o.s),trim,collar,Color(o.l))]
	for kind in ["scarf","satchel","pack"]:
		if o.has(kind):
			layers.append(_tinted("wear_"+kind,Color(o[kind])))
	_fit(part,layers)
	return cut
