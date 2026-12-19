extends RefCounted
## Модель одежды строится по той же палитре и крою, что и кадры классической игры.
const Shapes = preload("res://scripts/island/shapes.gd")
const CREAM := Color("fff5d8")
const INK := Color("332e43")
const GOLD := Color("ffc44a")


static func flower(m: Shapes, p: Vector3, r: float, color: Color) -> void:
	for i in 5:
		var offset := Vector3(r*0.68,0,0).rotated(Vector3.BACK, TAU*i/5)
		m.ball(p+offset, Vector3.ONE*(r*0.47), color, 5, 3)
	m.box(p+Vector3.BACK*r*0.35, Vector3.ONE*r*0.6, GOLD)


static func cap(m: Shapes, o: Dictionary) -> void:
	var kind: String = o.get("hat", "")
	var c := Color(o.get("hc", "ffffff"))
	match kind:
		"bow":
			for s in [-1,1]:
				m.rod(Vector3(0.31,0.31,0.265),Vector3(0.31+0.125*s,0.32,0.24),0.032,c,0.1,5)
			m.ball(Vector3(0.31,0.31,0.27),Vector3.ONE*0.059,GOLD,6,4)
		"flower", "hibiscus":
			flower(m, Vector3(0.315,0.31,0.237),0.14 if kind == "hibiscus" else 0.097,c)
		"band", "visor":
			m.disk(0,0.153,0,0.507,0.091,c,0.459,16)
			if kind == "visor":
				m.disk(0,0.172,0.389,0.265,0.037,c)
			else:
				m.box(Vector3(-0.2,0.105,-0.437),Vector3(0.08,0.26,0.059),c,Basis(Vector3.BACK,-0.5))
		"chef":
			m.disk(0,0.314,0,0.297,0.239,c,0.268)
			for i in 5:
				m.ball(Vector3(0.179,0.559,0).rotated(Vector3.UP,TAU*i/5),Vector3.ONE*0.16,c,7,4)
			m.ball(Vector3(0,0.637,0), Vector3(0.21,0.12,0.21),c,8,4)
		"hard", "cap", "beanie":
			m.ball(Vector3(0,0.329,0),Vector3(0.42,0.22,0.427),c,12,6)
			if kind == "hard":
				m.disk(0,0.269,0,0.478,0.063,c)
				m.box(Vector3(0,0.514,0),Vector3(0.088,0.116,0.46),c.lightened(0.17))
			elif kind == "cap":
				m.disk(0,0.27,0.333,0.278,0.04,c.darkened(0.11))
				m.box(Vector3(0,0.544,0),Vector3.ONE*0.065,c)
			else:
				m.disk(0,0.244,0,0.456,0.101,c.darkened(0.08),0.42)
				m.ball(Vector3(0,0.568,0),Vector3.ONE*0.111,CREAM,7,4)
		"nightcap":
			m.disk(0,0.27,0,0.442,0.085,CREAM,0.373)
			m.rod(Vector3(0,0.32,0),Vector3(0.114,0.6,0),0.374,c,0.131)
			m.rod(Vector3(0.112,0.6,0),Vector3(0.47,0.453,0),0.137,c,0.031)
			m.ball(Vector3(0.47,0.453,0),Vector3.ONE*0.094,CREAM,8,4)
		"beret", "sailcap", "sou":
			m.disk(0,0.29,0,0.345,0.08,INK,0.35)
			if kind == "beret":
				m.ball(Vector3(-0.096,0.4,0.045),Vector3(0.433,0.133,0.4),c,12,5)
				m.box(Vector3(-0.096,0.545,0.03),Vector3(0.054,0.066,0.05),c)
			elif kind == "sou":
				m.disk(0,0.299,0,0.54,0.275,c,0.062)
			else:
				m.disk(0,0.353,0,0.336,0.157,c,0.443)
				m.box(Vector3(0,0.425,0.391),Vector3(0.079,0.083,0.047),GOLD)
		"mushroom":
			m.ball(Vector3(0,0.356,0),Vector3(0.567,0.306,0.571),c,12,6)
			for i in 8:
				m.ball(Vector3(0.431,0.542,0).rotated(Vector3.UP,i*TAU/8),Vector3.ONE*0.065,CREAM,6,3)
		"grad":
			m.disk(0,0.308,0,0.309,0.157,c)
			m.box(Vector3(0,0.478,0),Vector3(0.734,0.054,0.734),c,Basis(Vector3.UP,PI/4))
			m.disk(0.509,0.188,0,0.037,0.288,GOLD,0.012)
		"sunhat", "straw", "sombrero", "fedora", "top":
			var brim := 0.458 if kind in ["fedora", "top"] else 0.629
			m.disk(0,0.29,0,brim,0.052,c)
			var radius := 0.11 if kind == "sombrero" else 0.295
			m.disk(0,0.341,0,0.333,0.391 if kind in ["top","sombrero"] else 0.215,c,radius)
			m.disk(0,0.345,0,0.342,0.067,INK if kind in ["fedora","top"] else Color("de594a"),0.322)
	if o.get("badge",false) and o.has("hat"):
		m.box(Vector3(0,0.384,0.403),Vector3(0.087,0.089,0.047),GOLD,Basis(Vector3.BACK,0.785))
	if o.get("phones",false):
		for s in [-1,1]:
			m.rod(Vector3(0.463*s,0,0),Vector3(0.59*s,0,0),0.159,INK)
			m.rod(Vector3(0.588*s,0,0),Vector3(0.611*s,0,0),0.1,Color(o.w))
			m.rod(Vector3(0.538*s,0.03,0),Vector3(0.351*s,0.359,0),0.037,INK)
	if o.get("mask",false):
		m.box(Vector3(0,-0.122,0.458),Vector3(0.49,0.21,0.104),Color("b1e6e3"))
		for y in [-0.071,-0.126,-0.181]:
			m.box(Vector3(0,y,0.516),Vector3(0.394,0.016,0.01),CREAM)
	if o.get("glasses",false) or o.get("shades",false) or o.get("goggles",false):
		m.box(Vector3(0,0.038,0.496),Vector3(0.14,0.031,0.027),INK)
		for s in [-1,1]:
			var p := Vector3(0.203*s,0.019,0.492)
			m.rod(p+Vector3(0.138*s,0,0),Vector3(0.509*s,0.019,0.02),0.019,INK,-1,4)
			if o.get("shades",false) or o.get("goggles",false):
				m.rod(p,p+Vector3.BACK*0.042,0.149,INK)
				m.rod(p+Vector3.BACK*0.042,p+Vector3.BACK*0.046,0.12,Color("51bbd2") if o.get("goggles",false) else Color("362f56"))
				m.box(p+Vector3(0.034,0.049,0.052),Vector3(0.084,0.019,0.009),CREAM,Basis(Vector3.BACK,0.61))
			else:
				for i in 10:
					var v := Vector3(0.141,0,0)
					m.rod(p+v.rotated(Vector3.BACK,TAU*i/10),p+v.rotated(Vector3.BACK,TAU*(i+1)/10),0.017,INK,-1,4)


static func torso(m: Shapes, o: Dictionary, key: String) -> void:
	var coat := Color(o.s)
	var trim := Color(o.t)
	var collar := Color(o.w)
	var pants := Color(o.l)
	var cut: String = o.get("cut",key.get_slice(":",1))
	var skirt: bool = o.get("dress",false)
	m.disk(0,0.264,0,0.268,0.137,pants,0.282,10)
	m.disk(0,0.336,0,0.366 if cut == "poncho" else 0.299,0.351,coat,0.271)
	m.disk(0,0.616,0,0.295,0.091,collar,0.257)
	if skirt:
		m.disk(0,0.179,0,0.368,0.255,pants,0.273)
		if cut == "sundress":
			m.disk(0,0.19,0,0.372,0.046,collar,0.353)
		if o.get("dots",false):
			for i in 12:
				m.ball(Vector3(0.344-0.032*(i%2),0.24+0.095*(i%2),0).rotated(Vector3.UP,i*TAU/12),Vector3.ONE*0.034,CREAM,5,3)
	match cut:
		"aloha":
			for s in [-1,1]:
				flower(m,Vector3(0.14*s,0.463+0.063*s,0.253),0.078,CREAM)
				flower(m,Vector3(0.144*s,0.477-0.071*s,-0.253),0.075,CREAM)
		"stripes", "surfshirt", "poncho":
			var skirt_width := 0.068 if cut == "poncho" else 0.0
			for i in (1 if cut == "surfshirt" else 3):
				var r := 0.302-0.007*i+skirt_width*(1.0-i*0.31)
				m.disk(0,0.35+i*0.094,0,r,0.036,collar,r-0.003)
		"guayabera", "overalls", "vest":
			for s in [-1,1]:
				m.box(Vector3(s*0.133,0.482,0.254),Vector3(0.037,0.256,0.026),collar)
				m.box(Vector3(s*0.133,0.432,0.271),Vector3.ONE*0.043,GOLD)
		"hoodie":
			m.ball(Vector3(0,0.586,-0.236),Vector3(0.267,0.168,0.136),coat,8,4)
			m.box(Vector3(0,0.414,0.288),Vector3(0.26,0.11,0.04),trim)
			for s in [-1,1]:
				m.box(Vector3(s*0.074,0.564,0.289),Vector3(0.022,0.139,0.019),CREAM)
		"apron":
			m.box(Vector3(0,0.444,0.264),Vector3(0.372,0.36,0.085),collar)
			m.box(Vector3(0,0.39,0.309),Vector3(0.171,0.11,0.018),coat)
		"pajamas":
			for i in 3:
				m.box(Vector3(0,0.38+i*0.089,0.295),Vector3.ONE*0.034,collar)
		_:
			if trim != coat:
				m._triangle(Vector3(-0.152,0.632,0.276),Vector3(0.152,0.632,0.276),Vector3(0,0.4,0.319),collar,Vector3.BACK)
				m.box(Vector3(0,0.513,0.305),Vector3(0.061,0.223,0.03),trim)
	if o.get("badge",false):
		m.box(Vector3(0.165,0.533,0.25),Vector3.ONE*0.071,GOLD,Basis(Vector3.BACK,0.785))
	if o.get("steth",false):
		for s in [-1,1]:
			m.rod(Vector3(s*0.144,0.652,0.249),Vector3(0,0.442,0.343),0.018,INK)
		m.rod(Vector3(0,0.442,0.343),Vector3(0,0.442,0.38),0.06,Color("8295a9"))
	if o.has("scarf"):
		m.disk(0,0.59,0,0.337,0.123,Color(o.scarf))
		m.box(Vector3(-0.227,0.461,0.23),Vector3(0.115,0.318,0.047),Color(o.scarf),Basis(Vector3.BACK,-0.238))
	if o.has("satchel"):
		m.rod(Vector3(-0.201,0.673,0.268),Vector3(0.22,0.384,0.336),0.033,Color(o.satchel))
		m.box(Vector3(0.204,0.346,0.319),Vector3(0.252,0.204,0.124),Color(o.satchel))
		m.box(Vector3(0.204,0.352,0.393),Vector3.ONE*0.055,GOLD)
	if o.has("pack"):
		for s in [-1,1]:
			m.rod(Vector3(0.256*s,0.692,0.15),Vector3(0.256*s,0.4,0.161),0.034,Color(o.pack))
		m.box(Vector3(0,0.49,-0.321),Vector3(0.449,0.411,0.182),Color(o.pack))
		m.box(Vector3(0,0.415,-0.418),Vector3(0.326,0.178,0.073),Color(o.pack).darkened(0.13))
		m.box(Vector3(0,0.451,-0.462),Vector3(0.166,0.032,0.02),GOLD)
