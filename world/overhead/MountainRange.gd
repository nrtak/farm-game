extends RefCounted


# Feet and widths use the host map's units. Both maps keep their original mine
# and shrine foothills, with one painted mountain surface continuing behind them.
static func plant(parent:Node2D,crests:Array,depth:int):
	var ridge=load("res://world/overhead/highland-ridge.png")
	var slopes=load("res://world/overhead/mountain-backcountry.png")
	var first:Vector2=crests.front()[0]
	var last:Vector2=crests.back()[0]
	var west=first.x-float(crests.front()[1])*.5
	var east=last.x+float(crests.back()[1])*.5
	var width=east-west
	var surface=Polygon2D.new()
	surface.texture=slopes
	surface.texture_repeat=CanvasItem.TEXTURE_REPEAT_MIRROR
	surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	surface.position=Vector2(west,first.y)
	surface.scale=Vector2.ONE*width
	surface.z_as_relative=false
	surface.z_index=depth-1
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var faces:Array[PackedInt32Array]=[]
	# Distance north is measured in range widths. The painted surface extends well
	# beyond the widest whole-map camera. Only its lateral foothills taper to grass.
	for row in range(97):
		var north=row/40.0
		var spread=smoothstep(0,.18,north)
		var left=lerpf(.081,.010,spread)+spread*(.014*sin(north*22)+.009*sin(north*57))
		var right=lerpf(.916,1.34,spread)+spread*(.023*sin(north*19)+.012*sin(north*53))
		for col in range(4):
			var x:float=[left,left+.009,right-.012,right][col]
			var y=(last.y-first.y)/width*x-.028-north
			vertices.append(Vector2(x,y))
			uv.append(Vector2(x+.03,.91+y*slopes.get_width()/float(slopes.get_height()))*slopes.get_size())
			colors.append(Color(.90,.92,.96,0.0 if col in [0,3] else 1.0))
			if row>0 and col>0:
				var end=row*4+col
				faces.append(PackedInt32Array([end-5,end-4,end,end-1]))
	surface.polygon=vertices
	surface.uv=uv
	surface.vertex_colors=colors
	surface.polygons=faces
	parent.add_child(surface)
	for crest in crests:
		var sprite=Sprite2D.new()
		sprite.texture=ridge
		sprite.scale=Vector2.ONE*float(crest[1])/ridge.get_width()
		sprite.position=crest[0]-Vector2(0,ridge.get_height()*sprite.scale.y*.5)
		sprite.flip_h=crest[2]
		sprite.z_as_relative=false
		sprite.z_index=depth
		parent.add_child(sprite)
