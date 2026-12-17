extends "res://scripts/island/facade.gd"
## Жильё, городские службы, предприятия и магазины из классического города.


static func draw(s, key: String, variant: int) -> void:
	new(s,key,variant).build()


func build() -> void:
	match kind:
		"trailer","tacotruck": caravan()
		"bungalow","cottage","townhouse": cottages()
		"villa","mansion": villa()
		"condo","apartments","hotel","office","itoffice","exchange","hospital": tower()
		"farm","cottonfield","wheat": field()
		"construction","cargoport": crane()
		"solar","powerplant","waterplant": utilities()
		"factory","clothing","warehouse","recycling": factory()
		"lifeguard","pier": beach()
		"helipad","metro","busstation","gasstation": stop()
		"library","bank","university","courthouse","theater","lawfirm","school": civic()
		"carwash","autorepair","cardealer","taxidepot","fire": garage()
		"blogstudio","coworking","insurance","adagency","design","architect","gamestudio",\
		"datacenter","studio","recording","cinema","radio","tvcenter","newspaper","lab":
			workplace()
		_: storefront()


func caravan() -> void:
	var tacos := kind=="tacotruck"
	var stripe: Color = CORAL if tacos else [JADE,PINK,SUN,SKY][style]
	plot(Color("c5afa1"))
	for s in SIDES:
		for z in [-0.778,0.625]:
			circle(0.874*s,0.335,z,0.25,INK,0.196)
			circle(0.874*s,0.335,z+0.19,0.126,STEEL)
	box(0,0.956,0,2.52,1.103,1.446,wall)
	box(0,0.679,0,2.543,0.156,1.462,stripe)
	box(0,1.554,0,2.404,0.176,1.33,wall.lightened(0.17))
	box(-0.49,1.714,0,0.59,0.189,0.551,STEEL)
	for s in SIDES:
		box(s*1.268,1.123,0,0.056,0.49,1.155,glass)
	if tacos:
		window(0.887,1.121,0.731,0.539,0.48)
		box(-0.331,1.035,0.741,1.644,0.693,0.049,INK)
		box(-0.33,0.768,0.935,1.858,0.079,0.546,CREAM)
		awning(1.499,CORAL,1.005)
		for i in 4:
			m.disk(-0.962+i*0.171,0.811,0.986,0.052,0.204,CORAL if i%2 else SUN,0.038,6)
		for s in SIDES:
			m.ball(Vector3(0.12,1.797,s*0.15),Vector3(0.613,0.39,0.115),SUN,10,5)
		for i in 6:
			bead(-0.288+i*0.16,2.139-absf(i-2.5)*0.041,0,0.116,LEAF if i%2 else CORAL)
	else:
		door(0.731,0,0.322,stripe)
		box(0,0.181,1.125,0.903,0.169,0.481,STEEL)
		for s in SIDES:
			window(0.794*s,1.07,0.726,0.569,0.457)
			shrub(0.99*s,1.144)
			m.rod(Vector3(0,1.51,0.884),Vector3(s*1.155,1.697,0.884),0.015,INK,-1,5)
			box(s*1.155,1.581,0.741,0.035,0.254,0.315,STEEL)
		box(0,1.504,0.784,0.041,0.083,0.257,INK)
		for i in 9:
			var bulb := Vector3((i-4)*0.29,1.504+absf(i-4)*0.042,0.884)
			m.disk(bulb.x,bulb.y,bulb.z,0.062,0.094,[SUN,PINK,SKY][i%3],0.035,6)


func cottages() -> void:
	if kind=="townhouse":
		plot()
		for i in 3:
			var x := (i-1)*0.867
			var height := 3.08 if i==1 else 2.71
			wall = [Color("95ddd1"),Color("f7c6a8"),Color("ffe590")][(i+style)%3]
			box(x,height/2,-0.161,0.861,height,1.985,wall)
			gable(x,height,-0.161,0.868,0.413,1.985,trim)
			window(x,height-0.60,0.842,0.52,0.659,true)
			box(x,height-0.662,-1.174,0.516,0.654,0.082,glass)
			door(0.833,x,0,[JADE,WOOD,INK][i])
			if i!=1:
				shrub(x,1.239,0.1,true)
				for level in [0.839,2.035]:
					box(x*1.492,level,-0.19,0.077,0.658,1.276,glass)
		return
	var family := kind=="cottage"
	if family:
		trim = [CORAL,JADE,Color("9d617e"),Color("508ac2")][style]
	plot(Color("a2ce69") if family else Color("f5cd91"))
	box(0,0.90,-0.326,2.32,1.8,1.692,wall)
	gable(0,1.80,-0.326,2.589,0.897 if family else 0.59,1.692,trim,true)
	door(0.532,0,0,JADE if family else WOOD)
	for s in SIDES:
		window(s*0.741,0.911,0.538,0.476,0.552,true)
		box(s*0.543,0.973,-1.176,0.555,0.646,0.058,glass)
		box(s*1.17,0.91,-0.335,0.051,0.599,0.825,glass)
		if family:
			shrub(0.794*s,0.891,0.1,true)
			for j in 4:
				box((0.584+j*0.241)*s,0.316,1.277,0.146,0.457,0.096,CREAM)
			box(0.949*s,0.305,1.287,0.948,0.087,0.143,CREAM)
		else:
			box(1.034*s,0.928,1.211,0.09,1.56,0.085,CREAM)
			box(0.785*s,0.564,1.21,0.658,0.083,0.103,WOOD)
			box(0.521*s,0.377,1.211,0.067,0.394,0.075,CREAM)
	if family:
		box(-0.83,2.17,-0.596,0.324,1.195,0.366,WOOD)
		box(-0.83,2.8,-0.596,0.376,0.099,0.425,CREAM)
		circle(0,2.044,0.548,0.192,JADE)
	else:
		box(0,0.125,0.986,2.476,0.133,0.902,WOOD)
		box(0,1.697,0.926,2.49,0.136,1.02,trim,Basis(Vector3.RIGHT,0.143))


func villa() -> void:
	var luxury := kind=="mansion"
	plot(Color("d4d795"))
	box(0,0.845,-0.449,2.588,1.69,1.584,Color("fff9ed"))
	cap(1.683,CREAM,2.803,1.802,0,-0.449)
	door(0.345,0,0,WOOD)
	for s in SIDES:
		window(s*0.818,0.946,0.359,0.677,0.828)
		box(s*1.296,0.962,-0.455,0.041,0.812,1.389,glass)
	var w := 2.31 if luxury else 1.275
	var x := 0.123 if luxury else 0.593
	box(x,2.337,-0.509,w,1.116,1.357,wall)
	box(x,2.355,-0.478,w+0.022,0.754,1.421,glass)
	for s in SIDES:
		box(x+s*w/4,2.351,0.245,0.049,0.80,0.059,CREAM)
	cap(2.922,trim if luxury else JADE,w+0.16,1.584,x,-0.509)
	if luxury:
		box(0.345,3.376,-0.592,1.484,0.722,1.089,glass)
		cap(3.736,CREAM,1.682,1.21,0.345,-0.592)
		for i in 4:
			box(-1.128+i*0.192,2.247,0.37,0.081,1.373,0.462,trim)
	else:
		for s in SIDES:
			box(-0.74+s*0.439,2.166,0.135,0.065,0.826,0.062,WOOD)
		for i in 4:
			box(-0.74,2.591,0.299-i*0.273,1.137,0.084,0.142,WOOD)
	box(-0.878,0.138,0.89,0.978,0.155,0.963,CREAM)
	box(-0.878,0.22,0.89,0.825,0.031,0.81,SKY)
	for i in 3:
		box(-0.83+i*0.056,0.236,0.70+i*0.182,0.394,0.012,0.041,Color("a2fff5"))
	box(0.692,0.205,0.942,0.391,0.112,0.82,PINK)
	box(0.692,0.361,0.717,0.391,0.119,0.397,CREAM,Basis(Vector3.RIGHT,0.727))
	m.disk(1,0.099,0.899,0.036,1.27,WOOD,-1,6)
	m.disk(1,1.245,0.899,0.454,0.22,SUN,0.038,8)


func tower() -> void:
	var storeys: int = {"condo":7,"apartments":3,"hotel":5,"office":4,"itoffice":3,"exchange":5,"hospital":3}[kind]
	if kind=="apartments":
		wall = [Color("f6c580"),Color("fbaba4"),Color("94dcc7"),Color("8ab6ea")][style]
	if kind=="hospital":
		wall = Color("fffdf7")
		trim = CORAL
	if kind=="exchange":
		trim = Color("397073")
	shell(1.848,true)
	cap(1.84,trim)
	var h := 1.952
	for i in storeys:
		var taper := 0.237 if kind=="exchange" and i>=3 else 0.0
		box(0,h+0.427,-0.17,2.272-taper,0.854,1.844,wall)
		box(0,h+0.831,-0.17,2.429-taper,0.122,1.971,trim)
		if kind in ["apartments","hotel","hospital"]:
			for s in SIDES:
				window(s*0.556,h+0.411,0.766,0.699,0.539)
				box(s*1.14,h+0.423,-0.17,0.058,0.472,1.45,glass)
				box(s*0.525,h+0.431,-1.092,0.774,0.471,0.031,glass)
				if kind!="hospital":
					box(s*0.55,h+0.052,0.993,0.991,0.101,0.551,CREAM)
					box(s*0.55,h+0.193,1.235,0.991,0.237,0.062,trim)
		else:
			box(0,h+0.41,-0.17,2.292-taper,0.646,1.865,glass)
			for j in 4:
				var px := (j-1.5)*(0.522-taper*0.24)
				lights.box(Vector3(px,h+0.41,0.768),Vector3(0.46-taper*0.25,0.548,0.014),Color.WHITE)
				if kind=="itoffice" and (i+j)%3==0:
					box(px,h+0.413,0.789,0.477,0.583,0.043,[PINK,SUN,JADE][j%3])
		h += 0.852
	match kind:
		"hotel":
			for i in 3:
				box(0,h+i*0.249,-0.17,1.944-i*0.521,0.25,1.431-i*0.371,wall if i%2 else trim)
			flag(-0.224,h+0.618,-0.128,PINK)
			awning(1.753,trim)
		"hospital":
			badge(h+0.153,"cross",0,0.913,CORAL)
			box(0,1.525,1.062,1.306,0.124,0.683,CORAL)
		"condo":
			box(0,h+0.28,-0.17,1.55,0.508,1.31,trim)
			mast(-0.265,h+0.52,-0.073,1.253)
		"exchange":
			for i in 5:
				var bar: float = [0.26,0.482,0.358,0.609,0.852][i]
				box((i-2)*0.258,h+bar/2,0.329,0.196,bar,0.248,SUN)
		"itoffice": dish(-0.319,h,-0.038)
		"office":
			for s in SIDES:
				box(0.964*s,h/2,0.833,0.128,h,0.132,CREAM)
			box(0,h+0.18,-0.19,1.27,0.409,0.829,STEEL)
		"apartments":
			for s in SIDES:
				shrub(s*0.956,1.175,0.091,true)


func field() -> void:
	plot(Color("9dca61"))
	for i in 4:
		var x: float = [-1.04,-0.563,0.563,1.04][i]
		box(x,0.134,0.584,0.413,0.112,1.528,WOOD)
		for j in 4:
			var z := j*0.36+0.048
			match kind:
				"wheat":
					box(x,0.402,z,0.325,0.534,0.266,SUN)
					for s in SIDES:
						m.disk(x+0.081*s,0.622,z,0.086,0.271+0.043*((i+j)%3),CREAM,0.025,4)
				"cottonfield":
					m.disk(x,0.191,z,0.177,0.353,LEAF,0.107,5)
					bead(x,0.554,z,0.129,Color.WHITE)
				"farm":
					bead(x,0.294,z,0.185,LEAF)
					bead(x,0.444,z,0.099,SUN if i%2 else CORAL)
	if kind=="wheat":
		m.disk(0,0.097,-0.673,0.713,2.117,CREAM,0.425,9)
		m.disk(0,2.213,-0.673,0.61,0.682,CORAL,0.021,9)
		circle(0,1.815,-0.147,0.155,WOOD,0.296)
		for i in 4:
			var rot := Basis(Vector3.BACK,i*PI/2+0.47)
			m.box(Vector3(0,1.815,0.107)+rot.y*0.579,Vector3(0.082,1.163,0.094),WOOD,rot)
			m.box(Vector3(0,1.815,0.112)+rot.y*0.848+rot.x*0.125,Vector3(0.293,0.723,0.054),CREAM,rot)
		box(0,0.542,-0.029,0.43,0.906,0.201,WOOD)
	else:
		wall = CORAL if kind=="farm" else Color("60939a")
		box(-0.177,0.853,-0.71,1.695,1.7,1.115,wall)
		gable(-0.177,1.7,-0.71,1.88,0.666,1.115,INK)
		door(-0.139,-0.093)
		m.disk(0.953,0.094,-0.743,0.393,1.906,STEEL if kind=="farm" else CREAM,-1,9)
		m.disk(0.953,2,-0.743,0.423,0.474,wall,0.054,9)
		for s in SIDES:
			box(-0.087,0.719,0.048,0.072,1.206,0.047,CREAM,Basis(Vector3.BACK,0.481*s))


func crane() -> void:
	var port := kind=="cargoport"
	plot(STEEL if port else Color("d3b286"))
	var h := 3.061 if port else 2.602
	for s in SIDES:
		box(-0.764+s*0.151,h/2,-0.342,0.094,h,0.284,SUN)
	for i in 7:
		box(-0.764,0.332+i*0.357,-0.186,0.073,0.48,0.078,SUN,Basis(Vector3.BACK,0.714*(-1 if i%2 else 1)))
	box(-0.742,h-0.372,-0.307,0.62,0.484,0.592,CORAL)
	box(-0.742,h-0.368,-0.132,0.546,0.273,0.289,glass)
	box(0,h,-0.336,2.771,0.234,0.343,SUN)
	box(-1.165,h-0.234,-0.33,0.456,0.316,0.497,INK)
	for x in [-1.33,1.32]:
		m.rod(Vector3(-0.754,h+0.672,-0.33),Vector3(x,h+0.115,-0.33),0.033,INK,-1,5)
	box(-0.754,h+0.348,-0.33,0.09,0.672,0.086,SUN)
	box(0.876,h-0.398,-0.331,0.037,0.826,0.034,INK)
	box(0.876,h-0.92,-0.331,0.601,0.277,0.339,WOOD)
	if port:
		for i in 4:
			var x := 0.673 if i%2 else -0.643
			var y := 0.439 if i<2 else 1.137
			var color: Color = [CORAL,JADE,SUN,Color("4779b1")][i]
			box(x,y,0.803,1.248,0.658,0.838,color)
			for j in 6:
				box(x+(j-2.5)*0.188,y,1.222,0.05,0.529,0.088,color.lightened(0.26))
	else:
		for i in 3:
			for s in SIDES:
				box(-0.117,0.204+i*0.194,0.672+s*0.216,1.47,0.168,0.346,WOOD.lightened(0.09*i))
		for s in SIDES:
			m.disk(1.015,0.096,0.728+s*0.316,0.207,0.08,CREAM,-1,7)
			m.disk(1.015,0.176,0.728+s*0.316,0.184,0.432,CORAL,0.028,7)


func utilities() -> void:
	plot(Color("b4c6a9"))
	if kind=="solar":
		var pitch := Basis(Vector3.RIGHT,0.469)
		for x in [-0.678,0.678]:
			for z in [-0.661,0.661]:
				m.disk(x,0.097,z,0.111,0.66,STEEL,-1,6)
				var p := Vector3(x,0.776,z)
				m.box(p,Vector3(1.272,0.109,1.293),CREAM,pitch)
				for i in 3:
					for j in 3:
						var offset := Vector3((i-1)*0.402,0.064,(j-1)*0.412)
						m.box(p+pitch*offset,Vector3(0.373,0.033,0.379),Color("2d5592").lightened(0.059*((i+j)%3)),pitch)
		return
	for s in SIDES:
		var x: float = 0.685*s
		if kind=="powerplant":
			m.disk(x,0.097,-0.567,0.648,1.88,wall,0.398,10)
			m.disk(x,1.977,-0.567,0.398,0.992,wall,0.517,10)
			m.disk(x,2.969,-0.567,0.548,0.143,CORAL,-1,10)
			m.disk(x,3.105,-0.567,0.467,0.018,INK,-1,10)
		else:
			m.disk(x,0.096,-0.525,0.647,1.398,wall,-1,12)
			m.disk(x,1.494,-0.525,0.674,0.135,trim,-1,12)
			m.disk(x,1.624,-0.525,0.568,0.016,SKY,-1,12)
			m.rod(Vector3(x,1.681,-0.533),Vector3(x,1.679,0.133),0.054,CREAM,-1,6)
	box(0,0.856,0.642,2.39,1.71,0.755,wall)
	cap(1.66,trim,2.62,0.978,0,0.642)
	for s in SIDES:
		window(0.775*s,0.918,1.024,0.488,0.507,true)
	door(1.022)
	badge(1.862,"",0,1.208)


func factory() -> void:
	var shutter := kind in ["warehouse","recycling"]
	if kind=="factory":
		wall = Color("e78e6a")
		trim = Color("517795")
	shell(1.858,false,shutter)
	cap(1.861,trim)
	for i in 3:
		var x := (i-1)*0.795
		box(x,2.157,-0.196,0.773,0.335,1.787,glass)
		box(x,2.38,-0.196,0.897,0.121,1.918,trim,Basis(Vector3.BACK,0.382))
	if shutter:
		for s in SIDES:
			box(s*0.945,0.309,1.146,0.489,0.438,0.495,WOOD if kind=="warehouse" else JADE)
			box(s*0.945,0.519,1.146,0.548,0.071,0.534,CREAM)
		if kind=="warehouse":
			box(-0.925,0.737,1.087,0.329,0.385,0.387,WOOD)
		else:
			m.disk(-0.759,2.33,-0.54,0.323,0.637,JADE,0.416,8)
	else:
		for i in (2 if kind=="factory" else 1):
			for j in 5:
				m.disk(-0.896+i*0.523,2.224+j*0.283,-0.744,0.174,0.283,CREAM if j%2 else CORAL,-1,8)
	if kind=="factory":
		bead(0,2.242,0.938,0.469,PINK)
		for i in 3:
			box(0,2.264+(i-1)*0.154,1.377,0.421,0.049,0.047,CREAM,Basis(Vector3.BACK,0.493))
	else:
		badge(2.012)


func beach() -> void:
	var tower_h := 1.294 if kind=="lifeguard" else 0.24
	for i in 11:
		box(0,0.118,(i-5)*0.251,2.657,0.148,0.233,WOOD.lightened(0.136*(i%2)))
	for x in SIDES:
		for z in SIDES:
			m.disk(x*1.14,0,z*1.213,0.081,0.697,WOOD,-1,7)
			box(x*0.788,tower_h/2,-0.441+z*0.587,0.135,tower_h,0.143,CREAM)
	box(0,tower_h,-0.367,2.244,0.138,1.953,trim)
	box(0,0.811+tower_h,-0.465,1.873,1.627,1.44,wall)
	for s in SIDES:
		window(0.61*s,0.963+tower_h,0.263,0.331,0.448)
		box(0.94*s,0.96+tower_h,-0.451,0.045,0.554,1.127,glass)
	door(0.269,0,tower_h,trim)
	box(0,1.677+tower_h,-0.333,2.269,0.156,1.978,trim,Basis(Vector3.RIGHT,0.091))
	badge(1.846+tower_h,"",0,0.723)
	if kind=="lifeguard":
		for j in 6:
			box(0,tower_h-0.191*j,0.597+0.133*j,0.78,0.149,0.213,CREAM)
		flag(-0.776,tower_h+1.786,-0.76,CORAL)
	else:
		for i in 2:
			var p := Vector3(-0.536-i*0.375,0.34+0.192*i,0.971)
			m.box(p,Vector3(0.35,0.27,0.57),STEEL)
			m.ball(p+Vector3.UP*0.16,Vector3(0.149,0.088,0.25),SKY,7,4)
		m.rod(Vector3(0.824,0.185,1.016),Vector3(1.332,2.483,0.777),0.032,INK,-1,6)


func stop() -> void:
	plot(Color("8994a4"))
	if kind=="helipad":
		m.disk(0,0.097,0,1.342,0.09,CREAM,-1,24)
		m.disk(0,0.187,0,1.223,0.032,wall,-1,24)
		box(0,0.231,0,0.735,0.018,0.195,CREAM)
		for s in SIDES:
			box(s*0.446,0.231,0,0.207,0.018,1.421,CREAM)
			for z in SIDES:
				m.disk(s*1.164,0.095,z*1.164,0.073,0.16,CORAL,-1,6)
				lights.disk(s*1.164,0.255,z*1.164,0.054,0.092,Color.WHITE,-1,6)
		return
	var metro := kind=="metro"
	var gas := kind=="gasstation"
	if metro:
		box(0,0.124,-0.037,2.163,0.051,2.42,INK)
		for i in 6:
			box(0,0.141,1.103-i*0.21,1.649,0.028,0.156,STEEL.darkened(i*0.124))
	else:
		box(0,0.881,-0.796,2.476,1.769,0.826,wall)
		door(-0.377)
		for s in SIDES:
			window(s*0.798,0.971,-0.365,0.585,0.712)
	for s in SIDES:
		box(s*1.117,0.99,0.703,0.13,1.95,0.154,trim)
		if metro:
			box(s*1.124,0.447,-0.074,0.26,0.813,2.387,wall)
			box(s*1.114,0.992,-0.997,0.136,1.906,0.144,trim)
		elif gas:
			box(s*0.877,0.677,0.724,0.387,1.176,0.344,trim)
			box(s*0.877,1.002,0.891,0.291,0.241,0.068,INK)
		else:
			box(s*0.741,0.415,0.58,0.498,0.096,1.174,WOOD)
			box(s*0.9,0.462,0.58,0.076,0.724,1.174,WOOD)
	cap(1.966,trim,2.753,2.459,0,-0.119)
	badge(2.132,"",0,1.185)


func civic() -> void:
	var school := kind in ["university","school"]
	if kind=="school":
		wall = Color("ffc479")
		trim = Color("aa5542")
	var h := 3.018 if school or kind in ["courthouse","theater"] else 2.583
	shell(h)
	if kind!="lawfirm":
		gable(0,h,-0.155,2.673,0.741,2.19,trim,kind=="school")
	box(0,h-0.096,0.026,2.741,0.204,2.609,CREAM)
	box(0,0.123,1.153,2.668,0.184,0.558,CREAM)
	if school:
		box(0,h+0.557,-0.336,0.79,1.133,0.838,wall)
		m.disk(0,h+1.069,-0.336,0.711,0.729,trim,0.038,4)
		circle(0,h-0.087,1.307,0.416,trim)
		circle(0,h-0.087,1.365,0.36,CREAM,0.024)
		box(0,h+0.015,1.41,0.04,0.245,0.046,INK)
		box(0.082,h-0.098,1.411,0.209,0.05,0.045,INK)
		if kind=="university":
			flag(0,h+1.725,-0.334,CORAL)
			badge(1.844,"",0,0.989)
		else:
			for s in SIDES:
				shrub(s*0.874,1.084,0.218,true)
		return
	for s in SIDES:
		for i in 2:
			var x: float = s*(0.512+0.638*i)
			m.disk(x,0.218,1.145,0.095,h-0.402,CREAM,0.082,7)
			for y in [0.219,h-0.35]:
				box(x,y,1.145,0.282,0.174,0.268,trim)
	if kind=="theater":
		neon(h)
		marquee()
	elif kind=="bank":
		circle(0,1.971,1.134,0.247,SUN)
		circle(0,1.971,1.19,0.176,WOOD)
	elif kind=="courthouse":
		flag(-0.027,h+0.71,-0.469,JADE)
	elif kind=="lawfirm":
		cap(h+0.056,trim)
	elif kind=="library":
		books(0.809,0.231,1.115)
	badge(h-0.018,"",0,1.334)


func garage() -> void:
	var dealer := kind=="cardealer"
	shell(2.638 if dealer else 1.913,dealer,not dealer)
	var h := 2.671 if dealer else 1.914
	cap(h,trim)
	match kind:
		"carwash":
			for s in SIDES:
				for j in 7:
					m.disk(0.967*s,0.13+j*0.178,1.074,0.203,0.17,SKY if j%2 else Color("4a6ea3"),-1,8)
			for j in 6:
				bead(0.53+j*0.121,h+0.1+0.112*(j%3),0.417,0.164,CREAM if j%2 else SKY)
		"autorepair":
			for i in 3:
				m.disk(-0.855,0.101+i*0.227,1.143,0.287,0.209,INK,-1,10)
			m.disk(0.934,0.114,1.063,0.232,0.551,CORAL,-1,8)
		"fire":
			box(-0.818,2.493,-0.51,0.704,1.212,0.882,wall)
			box(-0.818,3.151,-0.51,0.926,0.133,0.949,trim)
			window(-0.818,2.672,-0.053,0.413,0.343)
			for s in SIDES:
				m.disk(s*0.738,1.499,0.919,0.113,0.154,CORAL,0.089,7)
		"taxidepot":
			for j in 12:
				box((j-5.5)*0.203,1.632+(j%2)*0.181,0.879,0.203,0.185,0.099,trim)
		"cardealer":
			for s in SIDES:
				var x: float = s*0.822
				box(x,0.323,1.128,0.741,0.225,0.394,CORAL if s>0 else SUN)
				box(x,0.494,1.128,0.414,0.172,0.361,glass)
				for dx in SIDES:
					circle(x+dx*0.235,0.242,1.308,0.121,INK)
	badge(h)


func marquee() -> void:
	box(0,1.694,1.081,2.719,0.27,0.621,SUN)
	box(0,1.692,1.392,2.601,0.171,0.037,CORAL)
	for i in 12:
		lights.box(Vector3((i-5.5)*0.218,1.697,1.421),Vector3(0.089,0.089,0.043),Color.WHITE)


func books(x: float, y: float, z: float) -> void:
	box(x,y+0.247,z,0.584,0.484,0.224,WOOD)
	for i in 5:
		box(x+(i-2)*0.098,y+0.242,z+0.085,0.083,0.294+0.044*(i%3),0.149,[CREAM,JADE,SUN,CORAL,SKY][i])


func workplace() -> void:
	var h := 2.726 if kind in ["lab","datacenter","insurance","architect","gamestudio","tvcenter","studio"] else 2.04
	shell(h,look.get("win")=="glass")
	cap(h,trim)
	match kind:
		"blogstudio":
			mast(-0.857,h,-0.038,0.935)
			circle(0.597,h+0.446,0.107,0.449,PINK,0.175)
			circle(0.597,h+0.446,0.28,0.316,INK)
			circle(0.597,h+0.446,0.34,0.226,SKY)
		"coworking":
			awning(1.711,trim)
			for i in 4:
				shrub(-0.911+i*0.608,0.255,h+0.096)
		"insurance":
			for s in SIDES:
				box(s*0.986,h+0.233,-0.274,0.41,0.329,1.51,trim)
			box(0,h+0.358,-0.326,1.388,0.611,1.348,wall)
		"adagency":
			for s in SIDES:
				box(0.804*s,h+0.44,0,0.093,0.876,0.133,INK)
			box(0,h+0.932,0,2.57,0.945,0.136,trim)
			for i in 5:
				box((i-2)*0.463,h+0.939,0.083,0.25,0.25,0.069,CREAM if i%2 else SUN,Basis(Vector3.BACK,PI/4))
		"design":
			for i in 5:
				var x := 0.486*(i-2)
				var y := 0.57+0.214*(i%3)
				box(x,h+y/2,-0.294,0.417,y,0.439,[CORAL,PINK,SUN,JADE,SKY][i])
				m.disk(x,h+y,-0.294,0.28,0.395,CREAM,0.058,4)
		"architect":
			for i in 3:
				box(-0.746+0.423*i,h+0.219+i*0.317,-0.314,1.22,0.31,1.455,wall)
				box(-0.746+0.423*i,h+0.287+i*0.317,-0.314,1.248,0.114,1.471,glass)
		"gamestudio":
			neon(h)
			for i in 3:
				box(-0.568+i*0.568,h+0.349,0,0.556,0.554,0.556,[PINK,JADE,trim][i])
			box(0,h+0.912,0,0.556,0.554,0.556,SKY)
		"datacenter":
			for s in SIDES:
				for j in 7:
					box(0.771*s,0.496+j*0.264,0.959,0.667,0.249,0.117,trim)
					box(0.918*s,0.496+j*0.264,1.021,0.185,0.082,0.02,SKY if j%3 else SUN)
			dish(0.411,h+0.111,-0.215)
		"studio":
			box(0,h+0.6,0.189,1.867,0.981,0.209,INK)
			for i in 7:
				var x := (i-3)*0.261
				box(x,h+1.044,0.315,0.154,0.277,0.054,CREAM,Basis(Vector3.BACK,-0.373))
				box(x,h+1.551+x*0.339,0.215,0.259,0.214,0.164,CREAM if i%2 else INK,Basis(Vector3.BACK,0.324))
			badge(h+0.531,"camera",0,0.411)
		"recording":
			for s in SIDES:
				circle(s*0.754,h+0.521,0,0.571,INK,0.194)
				circle(s*0.754,h+0.521,0.191,0.238,SUN)
				circle(s*0.754,h+0.521,0.251,0.067,CREAM)
		"cinema":
			neon(h)
			marquee()
			for s in SIDES:
				box(s*0.783,0.914,1,0.553,0.861,0.102,INK)
				box(s*0.783,0.918,1.056,0.434,0.755,0.037,PINK if s>0 else SKY)
			badge(h+0.189)
			return
		"radio","tvcenter":
			mast(-0.647,h+0.091,-0.225,2.419 if kind=="tvcenter" else 1.968)
			if kind=="tvcenter":
				dish(0.556,h+0.099,-0.218)
		"newspaper":
			awning(1.68,trim)
			for j in 3:
				box(0.758,0.181+j*0.126,1.14,0.626,0.119,0.423,CREAM)
			box(0.758,0.302,1.139,0.106,0.426,0.46,WOOD)
		"lab":
			dish(-0.313,h+0.14,0.116)
			for i in 3:
				m.disk(0.767,h,-0.69+i*0.384,0.152,0.696+0.173*i,[SKY,JADE,PINK][i],0.067,7)
	badge(h)


func storefront() -> void:
	var h := 2.834 if kind in ["mall","restaurant","motel","supermarket"] else 2.022
	shell(h,look.get("win")!="grid")
	if look.get("roof")=="gable":
		gable(0,h,-0.17,2.686,0.797,1.986,trim,kind=="kindergarten")
	else:
		cap(h,trim)
	if look.get("roof")=="awning":
		awning(1.723,trim,1.109,CORAL if kind=="pizzeria" else CREAM)
	if kind in ["icecream","donut","burger","boba","pizzeria","bakery"]:
		food_sign(h)
		return
	badge(h+0.137 if look.get("roof")!="gable" else h-0.045)
	match kind:
		"techstore":
			box(0,h+0.477,-0.388,1.57,0.945,0.235,INK)
			box(0,h+0.481,-0.234,1.443,0.827,0.084,SKY)
			for j in 3:
				box(0.361-j*0.255,h+0.381,-0.182,0.11,0.376-j*0.091,0.056,CREAM,Basis(Vector3.BACK,0.548))
		"boutique","groomer":
			for s in SIDES:
				m.ball(Vector3(s*0.307,h+0.387,-0.066),Vector3(0.311,0.27,0.199),PINK,7,5)
			bead(0,h+0.405,0.016,0.178,trim)
			if kind=="groomer":
				for s in SIDES:
					shrub(0.916*s,1.097,0.1,true)
		"bookstore":
			for s in SIDES:
				books(s*0.797,0.113,1.115)
		"toystore":
			for i in 3:
				var x := 0.536*(i-1)
				m.rod(Vector3(0,h,0),Vector3(x,h+0.73-absf(x)*0.328,0),0.018,INK,-1,4)
				m.ball(Vector3(x,h+0.973-absf(x)*0.465,0),Vector3(0.292,0.354,0.266),[JADE,PINK,SUN][i],7,5)
		"petshop":
			bead(0,h+0.448,0.036,0.514,SUN)
			for s in SIDES:
				m.disk(s*0.305,h+0.712,0.046,0.229,0.387,SUN,0,4)
				bead(s*0.189,h+0.539,0.497,0.054,INK)
			bead(0,h+0.419,0.553,0.06,PINK)
		"florist","juicebar":
			for s in SIDES:
				for i in 2:
					shrub((0.637+0.444*i)*s,1.143,0.1,kind=="florist")
			if kind=="juicebar":
				bead(0,h+0.486,0,0.41,Color("ff942c"))
				m.ball(Vector3(0.186,h+0.922,0),Vector3(0.247,0.096,0.17),LEAF,7,4)
		"pharmacy","vet":
			var color := JADE if kind=="pharmacy" else CORAL
			box(0,h+0.557,-0.276,0.275,0.924,0.299,color)
			box(0,h+0.558,-0.275,0.953,0.283,0.279,color)
		"supermarket":
			for s in SIDES:
				box(0.847*s,0.467,1.14,0.477,0.287,0.405,STEEL)
				for i in SIDES:
					circle(0.847*s+0.141*i,0.207,1.237,0.12,INK)
				box(0.847*s,0.612,1.14,0.556,0.056,0.457,trim)
		"mall":
			m.disk(0,h+0.073,-0.191,1.025,0.572,SKY,0.512,12)
			flag(0,h+0.542,-0.188,PINK)
			box(0,1.57,1.04,2.591,0.127,0.65,trim)
		"sushi":
			for s in SIDES:
				box(0.949*s,1.716,0.993,0.389,0.074,0.401,INK)
				m.disk(0.949*s,1.192,1.097,0.172,0.489,CORAL,-1,8)
			m.disk(0,h+0.124,-0.238,0.526,0.532,INK,-1,10)
			m.disk(0,h+0.655,-0.238,0.444,0.034,CREAM,-1,10)
			m.disk(0,h+0.687,-0.238,0.241,0.061,CORAL,-1,8)
		"restaurant":
			awning(1.73,trim)
			for s in SIDES:
				m.disk(0.841*s,0.096,1.136,0.073,0.464,WOOD,-1,6)
				m.disk(0.841*s,0.541,1.136,0.315,0.074,CREAM,-1,8)
				lights.disk(0.841*s,0.616,1.136,0.048,0.149,Color.WHITE,0.022,6)
		"market":
			for s in SIDES:
				box(s*0.834,0.3,1.132,0.682,0.391,0.454,WOOD)
				for i in 3:
					bead(s*0.834+(i-1)*0.202,0.536,1.106,0.125,CORAL if s>0 else LEAF)
				for x in SIDES:
					box(s*0.834+x*0.30,0.951,1.076,0.058,1.473,0.073,WOOD)
		"gym":
			box(0,h+0.596,0,1.638,0.103,0.154,STEEL)
			for s in SIDES:
				m.rod(Vector3(s*0.456,h+0.596,0),Vector3(s*0.793,h+0.596,0),0.427,INK,-1,10)
		"barber":
			for i in 9:
				m.disk(1.043,0.226+0.16*i,1.122,0.13,0.16,[CREAM,CORAL,CREAM,Color("4a6ea3")][i%4],-1,8)
			bead(1.043,1.703,1.122,0.173,CREAM)
		"spa":
			for i in 3:
				m.ball(Vector3(0,h+0.297+0.256*i,0),Vector3(0.654-i*0.136,0.194,0.47),STEEL.lightened(i*0.154),8,4)
			for s in SIDES:
				shrub(s*0.906,1.079)
		"yoga":
			circle(0,h+0.472,-0.094,0.572,SUN)
			for i in 7:
				var rot := Basis(Vector3.BACK,(i-3)*0.44)
				m.box(Vector3(0,h+0.473,0)+rot.y*0.803,Vector3(0.084,0.306,0.095),SUN,rot)
		"tattoo":
			neon(h)
			for s in SIDES:
				box(0.836*s,1.457,0.939,0.388,0.069,0.129,PINK)
		"dentist":
			for s in SIDES:
				m.disk(0.195*s,h+0.088,0,0.073,0.486,Color.WHITE,0.251,7)
				bead(0.175*s,h+0.665,0,0.301,Color.WHITE)
		"laundry":
			for s in SIDES:
				box(0.777*s,0.563,1.035,0.648,0.909,0.309,CREAM)
				circle(0.777*s,0.55,1.183,0.247,INK)
				circle(0.777*s,0.55,1.239,0.173,SKY)
		"motel":
			neon(h)
			box(0,1.594,1.081,2.747,0.138,0.633,trim)
			for i in 9:
				box((i-4)*0.314,1.862,1.347,0.052,0.461,0.059,CREAM)
			box(0,2.085,1.347,2.579,0.066,0.074,CREAM)
		"post":
			box(0.844,0.634,1.103,0.427,1.033,0.441,trim)
			box(0.844,0.879,1.323,0.339,0.102,0.045,INK)
			flag(-0.816,h+0.123,-0.464,trim)
		"police":
			box(0,h+0.177,-0.292,1.26,0.144,0.456,INK)
			for s in SIDES:
				m.disk(s*0.389,h+0.243,-0.291,0.216,0.308,CORAL if s<0 else SKY,0.172,9)
			mast(-1.002,h+0.065,-0.855,0.956)
		"kindergarten":
			for s in SIDES:
				for i in 4:
					box(s*(0.565+i*0.221),0.384,1.258,0.177,0.594,0.128,[PINK,JADE,SKY,CORAL][i])


func food_sign(h: float) -> void:
	var y := h+0.125
	match kind:
		"donut":
			var center := Vector3(0,y+0.678,0.179)
			for i in 14:
				var r := Basis(Vector3.BACK,i*TAU/14)
				var p := center+r.y*0.506
				m.box(p,Vector3(0.329,0.412,0.337),WOOD,r)
				m.box(p+Vector3.BACK*0.173,Vector3(0.316,0.39,0.097),PINK,r)
				m.box(p+Vector3.BACK*0.234,Vector3(0.132,0.056,0.027),[CREAM,SKY,SUN][i%3],Basis(Vector3.BACK,i*2.07))
		"icecream":
			m.disk(0,y,0,0.074,0.646,Color("e2a35f"),0.299,8)
			bead(-0.174,y+0.723,0,0.294,CREAM)
			bead(0.194,y+0.729,0,0.289,PINK)
			bead(0,y+1.04,0,0.273,SKY)
			bead(0,y+1.311,0,0.083,CORAL)
		"burger":
			for i in 5:
				m.disk(0,y+i*0.131,0,0.651,0.134,[SUN,WOOD,CORAL,LEAF,SUN][i],-1,10)
			m.disk(0,y+0.655,0,0.652,0.206,SUN,0.392,10)
			for i in 5:
				bead(cos(i*1.237)*0.219,y+0.864,sin(i*1.237)*0.219,0.054,CREAM)
		"boba":
			m.disk(0,y,0,0.293,0.814,Color("efa675"),0.425,10)
			m.disk(0,y+0.814,0,0.471,0.082,CREAM,-1,10)
			m.rod(Vector3(0,y+0.86,0),Vector3(0.217,y+1.363,0),0.069,PINK,-1,7)
			for i in 5:
				bead((i-2)*0.117,y+0.129+i%2*0.087,0.32-absf(i-2)*0.048,0.071,INK)
		"pizzeria":
			circle(0,y+0.607,-0.1,0.648,WOOD,0.187)
			circle(0,y+0.607,0.078,0.574,SUN)
			for i in 7:
				circle(cos(i*1.047)*0.375 if i<6 else 0,y+0.607+sin(i*1.047)*0.375,0.137,0.106,CORAL)
		"bakery":
			m.ball(Vector3(0,y+0.352,0),Vector3(0.819,0.382,0.43),Color("eb984e"),10,6)
			for i in 4:
				box(0.293*(i-1.5),y+0.57,0.24,0.089,0.325,0.124,CREAM,Basis(Vector3.BACK,-0.381))
