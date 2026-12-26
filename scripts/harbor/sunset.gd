extends RefCounted
## Общая графика для вывески, панелей и открытки в каталоге.


static func ribbon(canvas: CanvasItem, r: Rect2, top: Color, bottom: Color, lean := 8.0, cut := 5.0) -> void:
	var a := r.position
	var b := r.end
	var points := PackedVector2Array([
		a+Vector2(lean+cut,0), Vector2(b.x-cut,a.y),
		Vector2(b.x,a.y+cut), b-Vector2(lean,cut),
		b-Vector2(lean+cut,0), Vector2(a.x+cut,b.y),
		Vector2(a.x,b.y-cut), a+Vector2(lean,cut),
	])
	var high := top.lerp(bottom,cut/r.size.y)
	var low := bottom.lerp(top,cut/r.size.y)
	canvas.draw_polygon(points,PackedColorArray([top,top,high,low,bottom,bottom,low,high]))
	points.append(points[0])
	canvas.draw_polyline(points,Color(top,0.6),1.0,true)


static func sparkle(canvas: CanvasItem, p: Vector2, radius: float, col: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var ray := Vector2.UP.rotated(i*PI/4)*radius
		points.append(p+ray*Vector2(0.7,1.0)*(1.0 if i%2 == 0 else 0.32))
	canvas.draw_colored_polygon(points,col)


static func sun(canvas: CanvasItem, p: Vector2, radius: float, sky: Color) -> void:
	canvas.draw_circle(p,radius,Color("ffdc97"),true,-1,true)
	# Полосы ограничены окружностью и постепенно утолщаются к горизонту.
	for i in 4:
		var t := 0.12+i*0.215
		var x := radius*sqrt(1.0-t*t)
		var a := p+Vector2(-x,radius*t)
		canvas.draw_line(a,a+Vector2(2*x,0),sky,radius*(0.038+0.026*i),true)
