extends RefCounted
## Модули для трёхклеточных зданий. У стандартного фасада вход по оси +Z.
const Shapes = preload("res://scripts/island/shapes.gd")
const Defs = preload("res://scripts/defs.gd")
const GLYPHS := {
	"train": [".xxx.", "x.x.x", "xxxxx", "xxxxx", ".x.x."],
	"plane": ["..x..", ".xxx.", "xxxxx", "..x..", ".xxx."],
	"tv": ["xxxxx", "x...x", "x...x", "xxxxx", ".x.x."],
	"chip": [".x.x.", "xxxxx", "x.x.x", "xxxxx", ".x.x."],
	"shirt": ["xx.xx", "xxxxx", ".xxx.", ".xxx.", ".xxx."],
	"car": [".....", ".xxx.", "xxxxx", "xxxxx", ".x.x."],
	"book": ["xx.xx", "x.x.x", "x.x.x", "x.x.x", "xx.xx"],
	"flower": [".x.x.", "xxxxx", ".xxx.", "..x..", ".xx.."],
	"tooth": ["xxxxx", "xxxxx", "xxxxx", "xx.xx", "x...x"],
	"paw": ["x.x.x", ".....", ".xxx.", "xxxxx", ".xxx."],
	"star": ["..x..", "xxxxx", ".xxx.", ".x.x.", "x...x"],
	"note": ["..xxx", "..x.x", "..x..", "xxx..", "xx..."],
	"fish": ["....x", ".xx.x", "xxxxx", ".xx.x", "....x"],
	"cup": ["xxxx.", "x..xx", "x..x.", "xxxx.", ".xx.."],
	"dollar": [".xxx.", "x.x..", ".xxx.", "..x.x", ".xxx."],
	"wrench": ["x...x", "xx.xx", ".xxx.", "..x..", "..x.."],
	"fuel": ["xxx..", "x.xx.", "xxx.x", "xxx.x", "xxx.."],
	"cross": ["..x..", "..x..", "xxxxx", "..x..", "..x.."],
	"bolt": ["..xx.", ".xx..", "xxxx.", "..xx.", ".xx.."],
	"drop": ["..x..", ".xxx.", "xxxxx", "xxxxx", ".xxx."],
	"leaf": ["...xx", ".xxxx", "xxxx.", "xxx..", "x...."],
	"burger": [".xxx.", "xxxxx", ".....", "xxxxx", ".xxx."],
	"game": [".....", "xxxxx", "x.x.x", "xxxxx", "....."],
	"camera": [".xx..", "xxxxx", "x.x.x", "xxxxx", "....."],
	"mic": [".xxx.", ".xxx.", ".xxx.", "..x..", ".xxx."],
	"scissors": ["x...x", ".x.x.", "..x..", ".x.x.", "xx.xx"],
	"heart": [".x.x.", "xxxxx", "xxxxx", ".xxx.", "..x.."],
	"bed": ["x....", "x.xx.", "xxxxx", "xxxxx", "x...x"],
	"cart": ["x....", "xxxxx", ".xxxx", ".xxx.", ".x.x."],
	"bus": ["xxxxx", "x.x.x", "xxxxx", "xxxxx", ".x.x."],
	"recycle": [".xxx.", "x...x", "x.x.x", "x...x", ".xxx."],
	"sun": ["x.x.x", ".xxx.", "xxxxx", ".xxx.", "x.x.x"],
	"ball": [".xxx.", "xx.xx", "x.x.x", "xx.xx", ".xxx."],
	"mask": ["xxxxx", "x.x.x", "xxxxx", "x...x", ".xxx."],
	"paint": [".xxx.", "x.x.x", "xxxxx", "xxx..", "x...."],
	"scale": ["..x..", "xxxxx", "x.x.x", "xx.xx", "..x.."],
	"grad": ["..x..", ".xxx.", "xxxxx", ".xxx.", ".x..."],
	"flask": [".xxx.", "..x..", ".xxx.", "xxxxx", "xxxxx"],
	"box": ["xxxxx", "x.x.x", "xxxxx", "x...x", "xxxxx"],
	"house": ["..x..", ".xxx.", "xxxxx", ".x.x.", ".xxx."],
	"bowling": ["..x..", ".xxx.", "..x..", ".xxx.", ".xxx."],
	"anchor": ["..x..", ".xxx.", "..x..", "x.x.x", ".xxx."],
}
const CREAM := Color("fff3d4")
const INK := Color("34324a")
const WOOD := Color("a65337")
const JADE := Color("138677")
const CORAL := Color("ef5341")
const SUN := Color("ffbc35")
const PINK := Color("ff78a2")
const LEAF := Color("479b53")
const SKY := Color("53cde2")
const STEEL := Color("8193ae")
const FRONT := 0.80
const SIDES: Array[float] = [-1.0,1.0]
var m: Shapes
var lights: Shapes
var kind: String
var style: int
var look: Dictionary
var wall: Color
var trim: Color
var glass: Color


func _init(s, key: String, variant: int) -> void:
	m = s.m
	lights = s.lamps
	kind = key
	style = posmod(variant,4)
	# У совмещённых фасадов своя палитра.
	look = Defs.DEFS[key].get("look",Defs.PAIR_LOOKS.get(key,{}))
	wall = Color(look.get("wall","ffe5bb"))
	trim = Color(look.get("rc","3186a1"))
	glass = Color(look.get("wc","9fd3e6")).darkened(0.35)


func box(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, rot := Basis.IDENTITY) -> void:
	m.box(Vector3(x,y,z),Vector3(w,h,d),color,rot)


func bead(x: float, y: float, z: float, r: float, color: Color) -> void:
	m.ball(Vector3(x,y,z),Vector3.ONE*r,color,6,4)


func circle(x: float, y: float, z: float, r: float, color: Color, depth := 0.065) -> void:
	m.rod(Vector3(x,y,z),Vector3(x,y,z+depth),r,color,-1,12)


func plot(color := CREAM) -> void:
	box(0,0.048,0,2.88,0.096,2.88,color)


func door(z := FRONT, x := 0.0, y := 0.0, color := INK) -> void:
	box(x,y+0.70,z+0.024,0.72,1.40,0.07,CREAM)
	box(x,y+0.675,z+0.075,0.61,1.29,0.07,color)
	lights.box(Vector3(x,y+0.983,z+0.114),Vector3(0.45,0.44,0.015),Color.WHITE)
	box(x+0.19,y+0.60,z+0.14,0.05,0.16,0.06,SUN)
	box(x,y+0.081,z+0.20,0.83,0.162,0.39,CREAM)


func window(x: float, y: float, z: float, w: float, h: float, cross := false) -> void:
	box(x,y,z,w+0.076,h+0.08,0.08,glass)
	lights.box(Vector3(x,y,z+0.047),Vector3(w,h,0.021),Color.WHITE)
	box(x,y-h*0.5-0.032,z+0.071,w+0.15,0.083,0.14,CREAM)
	if cross:
		box(x,y,z+0.071,0.047,h,0.038,CREAM)
		box(x,y,z+0.071,w,0.041,0.038,CREAM)


func shell(h: float, shops := false, shutters := false) -> void:
	plot(wall.darkened(0.17))
	box(0,h/2,-0.17,2.45,h,1.94,wall)
	box(0,0.185,-0.17,2.49,0.22,1.99,trim.darkened(0.24))
	var top := h-0.14
	for s in SIDES:
		box(1.188*s,h*0.5,FRONT,0.108,h,0.075,CREAM)
		if shutters:
			box(0.77*s,0.79,FRONT,0.70,1.40,0.073,INK)
			for j in 6:
				box(0.77*s,0.22+j*0.216,0.846,0.61,0.19,0.045,STEEL if j!=4 else glass)
		else:
			window(0.76*s,0.913,FRONT,0.626 if shops else 0.51,0.963 if shops else 0.68,not shops)
			if shops:
				box(0.76*s,1.202,0.864,0.629,0.032,0.031,CREAM)
				for j in 2:
					box((0.617+0.106*j)*s,0.916,0.867,0.042,0.224-0.085*j,0.026,Color("d4f7fa"),Basis(Vector3.BACK,-0.5))
		if look.get("win")!="none":
			box(1.225*s,0.936,-0.17,0.036,0.846,1.60,trim.darkened(0.3))
			lights.box(Vector3(1.249*s,0.936,-0.17),Vector3(0.015,0.693,1.45),Color.WHITE)
			box(1.257*s,0.936,-0.17,0.045,0.756,0.077,wall)
		if h>2.35:
			box(1.225*s,top-0.33,-0.17,0.045,0.53,1.60,glass)
			window(0.65*s,top-0.33,FRONT,0.735,0.486,true)
			box(0.68*s,top-0.33,-1.153,0.694,0.499,0.038,glass)
		box(0.68*s,0.99,-1.155,0.673,0.752,0.048,glass)
		lights.box(Vector3(0.68*s,0.99,-1.183),Vector3(0.582,0.68,0.022),Color.WHITE)
		box(0.68*s,0.59,-1.194,0.793,0.084,0.137,CREAM)
	door(FRONT,0,0,Color(look.get("door","4b475a")))


func cap(h: float, color: Color, w := 2.66, d := 2.15, x := 0.0, z := -0.17) -> void:
	box(x,h,z,w,0.158,d,color)
	box(x,h+0.087,z,w-0.226,0.066,d-0.215,color.darkened(0.17))
	box(x,h-0.108,z,w-0.084,0.063,d-0.084,CREAM)


func gable(x: float, y: float, z: float, w: float, rise: float, d: float, color: Color, ears := false) -> void:
	var half := w*0.5
	var angle := atan2(rise,half)
	var length := Vector2(half,rise).length()+0.12
	for s in SIDES:
		var edge: float = z+s*d/2
		m._triangle(Vector3(x-half,y,edge),Vector3(x+half,y,edge),Vector3(x,y+rise,edge),wall,Vector3.BACK*s)
		var slope := Basis(Vector3.BACK,-s*angle)
		box(x+half*s/2,y+rise/2,z,length,0.124,d+0.23,color,slope)
		box(x+half*s/2,y+rise/2,z+d/2+0.126,length,0.14,0.053,CREAM,slope)
		if ears:
			var a := Vector3(x+s*w*0.14,y+rise*0.70,z+0.2)
			var b := Vector3(x+s*w*0.39,y+rise*0.20,z+0.2)
			var tip := Vector3(x+s*w*0.345,y+rise+0.20,z+0.157)
			var c := Vector3(x+s*w*0.27,y+rise*0.40,z-0.37)
			m._triangle(a,b,tip,color,Vector3.BACK)
			m._triangle(a,c,tip,color,Vector3(-s,0,-1))
			m._triangle(b,c,tip,color,Vector3(s,0,-1))
			m._triangle(a.lerp(b,0.32)+Vector3.BACK*0.018,b.lerp(a,0.18)+Vector3.BACK*0.018,
				tip.lerp(b,0.21)+Vector3.BACK*0.02,PINK,Vector3.BACK)


func awning(y: float, color: Color, z := 1.109, other := CREAM) -> void:
	for i in 9:
		var x := (i-4)*0.28
		var tint := color if i%2==0 else other
		box(x,y,z,0.28,0.086,0.637,tint,Basis(Vector3.RIGHT,0.31))
		box(x,y-0.155,z+0.293,0.28,0.148,0.053,tint)


func neon(h: float) -> void:
	box(0,h,0.963,2.526,0.117,0.107,PINK)
	lights.box(Vector3(0,h,1.016),Vector3(2.46,0.054,0.048),Color.WHITE)
	for s in SIDES:
		box(1.182*s,h/2,0.93,0.115,h,0.103,PINK)
		lights.box(Vector3(1.182*s,h/2,0.989),Vector3(0.035,h-0.051,0.034),Color.WHITE)


# Рельефная вывеска с пиктограммой заведения.
func badge(y: float, symbol := "", x := 0.0, z := 1.06, bg := INK, ink := CREAM) -> void:
	if symbol.is_empty():
		symbol = look.get("sign","")
		if symbol.is_empty():
			return
		bg = Color(look.sc)
		ink = Color(look.fg)
	if absf(ink.get_luminance()-bg.get_luminance())<0.30:
		ink = INK if bg.get_luminance()>0.46 else CREAM
	box(x,y-0.205,z-0.21,0.282,0.161,0.413,INK)
	box(x,y,z-0.044,0.82,0.82,0.164,INK)
	box(x,y,z+0.026,0.777,0.777,0.079,CREAM)
	box(x,y,z+0.072,0.702,0.702,0.045,bg)
	var rows: Array = GLYPHS[symbol]
	for row in 5:
		var col := 0
		while col<5:
			if rows[row][col]!="x":
				col += 1
				continue
			var start := col
			while col<5 and rows[row][col]=="x":
				col += 1
			box(x+((start+col)*0.5-2.5)*0.106,y+(2-row)*0.106,z+0.102,(col-start)*0.106,0.106,0.026,ink)


func shrub(x: float, z: float, y := 0.1, flower := false) -> void:
	m.disk(x,y,z,0.135,0.245,WOOD,0.194,6)
	m.ball(Vector3(x,y+0.347,z),Vector3(0.21,0.23,0.21),LEAF,6,4)
	if flower:
		bead(x-0.069,y+0.50,z+0.064,0.094,PINK)
		bead(x+0.105,y+0.495,z,0.078,SUN)


func flag(x: float, y: float, z: float, color: Color) -> void:
	m.disk(x,y,z,0.027,0.988,INK,-1,6)
	box(x+0.271,y+0.763,z,0.545,0.328,0.048,color)
	box(x+0.178,y+0.763,z,0.131,0.132,0.059,CREAM,Basis(Vector3.BACK,PI/4))
	bead(x,y+1,z,0.059,SUN)


func dish(x: float, y: float, z: float) -> void:
	m.disk(x,y,z,0.167,0.47,STEEL,0.086,7)
	var a := Vector3(x,y+0.406,z)
	var axis := Vector3(0.42,0.74,0.53).normalized()
	m.rod(a,a+axis*0.257,0.095,CREAM,0.522,12)
	m.rod(a+axis*0.257,a+axis*0.275,0.45,STEEL,-1,12)
	m.rod(a,a+axis*0.66,0.026,INK,-1,5)
	bead(x+axis.x*0.66,a.y+axis.y*0.66,z+axis.z*0.66,0.088,CORAL)


func mast(x: float, y: float, z: float, h := 1.74) -> void:
	for j in 4:
		var r := 0.208-j*0.048
		m.disk(x,y+h*j/4,z,r,h/4,CREAM if j%2==0 else CORAL,r-0.048,4)
		box(x,y+h*(j+1)/4,z,r*3.1,0.048,r*3.1,STEEL)
	lights.disk(x,y+h,z,0.055,0.112,Color.WHITE,-1,6)
