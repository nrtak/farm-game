extends Node2D
# Draw at stone scale so antialiasing stays narrow even on a zoomed-in camera.
func _draw():
	draw_circle(Vector2.ZERO,100,Color("887657"),true,-1,true)
	draw_circle(Vector2.ZERO,97,Color("d8c6a5"),true,-1,true)
	var colors=[Color("ccb997"),Color("d2be9d"),Color("d9c7a8")]
	for i in range(16):
		var arc=PackedVector2Array()
		var start=i*TAU/16
		for j in range(5):arc.append(Vector2.from_angle(start+j*TAU/64)*96)
		for j in range(4,-1,-1):arc.append(Vector2.from_angle(start+j*TAU/64)*79)
		draw_colored_polygon(arc,colors[i%3])
		draw_line(arc[0],arc[-1],Color("9c8769"),1.5,true)
	draw_arc(Vector2.ZERO,79,0,TAU,64,Color("a28e73"),2,true)
	for i in range(8):
		var axis=Vector2.from_angle(i*TAU/8)
		var base=axis*10
		var wing=axis.orthogonal()*11
		var tip=axis*(74 if i%2==0 else 44)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,base+wing,tip]),Color("ae7852"))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,tip,base-wing]),Color("795f49"))
	draw_circle(Vector2.ZERO,6,Color("ecd2a3"),true,-1,true)
