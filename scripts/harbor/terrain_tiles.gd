extends RefCounted
## Миниатюры рельефа и узорные участки мощения набережной.
const Shapes = preload("res://scripts/harbor/shapes.gd")
const CREAM := Color("fff3d4")
const BARK := Color("794033")
const INK := Color("34324a")
const CORAL := Color("ef5341")
const SUN := Color("ffbc35")
const LEAF := Color("479b53")
const AQUA := Color("40cdcb")
const PINK := Color("ff6999")

var m := Shapes.new()


func ground_tile(kind: String) -> void:
	match kind:
		"t_grass","t_dry","t_meadow":
			var top := Color("ceb16a") if kind=="t_dry" else Color("85cb60") if kind=="t_meadow" else Color("92cf54")
			m.box(Vector3(0,0.013,0),Vector3(1,0.032,1),top)
			for j in 6:
				var p := Vector3(sin(j*2.7)*0.37,0.03,cos(j*1.14)*0.38)
				if kind=="t_meadow":
					m.rod(p,p+Vector3.UP*0.1,0.013,LEAF,-1,4)
					m.disk(p.x,0.124,p.z,0.058,0.032,CREAM if j%2 else CORAL,-1,6)
					m.disk(p.x,0.151,p.z,0.024,0.018,SUN,-1,5)
				else:
					m.rod(p,p+Vector3(0.053,0.09,0),0.042,top.darkened(0.14),0.001,4)
		"t_water":
			m.box(Vector3(0,0.008,0),Vector3(1,0.023,1),Color("18a7bf"))
			for j in 3:
				m.box(Vector3(0.23*sin(j*4.2),0.022,j*0.31-0.31),Vector3(0.26,0.006,0.037),Color("83e6eb"))
		"t_mountain":
			for j in 3:
				m.box(Vector3(0,0.135+j*0.26,0),Vector3(1,0.262,1),[Color("8b6b61"),Color("ac8770"),Color("ceb08c")][j])
			m.box(Vector3(0,0.802,0),Vector3(1,0.056,1),Color("a4b361"))
		"sand":
			m.box(Vector3(0,0.024,0),Vector3(1,0.049,1),Color("ffdb91"))
			for j in 3:
				m.disk(j*0.224-0.207,0.05,cos(j*3.1)*0.23,0.06,0.005,CREAM,-1,6)
		"hill":
			m.box(Vector3(0,0.187,0),Vector3(1,0.374,1),Color("bd8054"))
			m.box(Vector3(0,0.388,0),Vector3(1,0.14,1),Color("79bb51"))


func box(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, basis := Basis.IDENTITY) -> void:
	m.box(Vector3(x,y,z),Vector3(w,h,d),color,basis)


func oval(x: float, y: float, z: float, rx: float, ry: float, rz: float, color: Color) -> void:
	m.ball(Vector3(x,y,z),Vector3(rx,ry,rz),color,8,4)


func paw_tile(x: float, y: float, z: float, r: float, color: Color) -> void:
	m.disk(x,y,z,r,0.008,color,-1,9)
	for i in 4:
		var a := (i-1.5)*0.74
		m.disk(x+sin(a)*1.72*r,y,z-cos(a)*1.72*r,0.44*r,0.008,color,-1,7)


func paving(kind: String) -> void:
	box(0,0.025,0,1,0.05,1,INK if kind=="blvd" else CREAM)
	match kind:
		"blvd":
			# Два вложенных контура, латунная кайма и медальон.
			for i in 10:
				var a := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/10)*(0.44 if i%2==0 else 0.196)
				var b := Vector3.FORWARD.rotated(Vector3.UP,TAU*(i+1)/10)*(0.196 if i%2==0 else 0.44)
				for j in 2:
					var p := Vector3.UP*(0.052+j*0.003)
					var k := 1.0-j*0.128
					m._triangle(p,p+a*k,p+b*k,SUN if j==0 else PINK,Vector3.UP)
			m.disk(0,0.055,0,0.097,0.006,SUN)
		"pawtile":
			box(0,0.053,0,0.91,0.006,0.91,Color("d4a897"))
			for side in [-1,1]:
				paw_tile(0.219*side,0.056,0.09+0.075*side,0.097,BARK)
			box(0,0.06,0.367,0.53,0.008,0.064,CREAM)
		"flamingotile":
			box(0,0.053,0,0.944,0.006,0.944,AQUA)
			for side in [-1,1]:
				box(side*0.053,0.058,0.208,0.025,0.006,0.32,CORAL)
			oval(0.021,0.058,0.045,0.25,0.01,0.117,PINK)
			box(0.192,0.059,-0.109,0.083,0.009,0.316,PINK)
			m.disk(0.125,0.057,-0.269,0.107,0.011,PINK,-1,9)
			box(0.012,0.061,-0.258,0.103,0.009,0.062,INK)
			m.disk(0.103,0.068,-0.295,0.019,0.004,INK,-1,5)
