extends Node2D

var deck_size:Vector2
var pier:bool

func _draw():
	var long_axis=Vector2.DOWN if pier else Vector2.RIGHT
	var across=Vector2.RIGHT if pier else Vector2.DOWN
	var length=deck_size.dot(long_axis)
	var width=deck_size.dot(across)
	var spans=maxi(2,roundi(length/14.0))
	# Short paired bollards leave both landings open.
	for side in [0.0,width]:
		var start=across*side+long_axis*1.4
		var end=across*side+long_axis*(length-1.4)
		for i in range(spans+1):
			var foot=start.lerp(end,float(i)/spans)
			var top=foot-Vector2(0,3.2)
			if i<spans:
				var next=start.lerp(end,float(i+1)/spans)-Vector2(0,2.7)
				var rope=PackedVector2Array()
				for j in range(9):
					var t=j/8.0
					rope.append((top+Vector2(0,.5)).lerp(next,t)+Vector2(0,sin(PI*t)*1.25))
				draw_polyline(rope,Color("715639"),.65,true)
				draw_polyline(rope,Color("d8b37b"),.27,true)
			draw_line(foot+Vector2(.4,.25),foot+Vector2(2,1.1),Color("#4c40384f"),1.7,true)
			draw_line(top,foot,Color("725038"),2.2,true)
			draw_line(top-Vector2(.45,0),foot-Vector2(.45,0),Color("bb9162"),.6,true)
			draw_circle(top,1.12,Color("e1bc87"),true,-1,true)
			draw_arc(top,.67,0,TAU,12,Color("a78355"),.24,true)
