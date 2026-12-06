extends Node2D

# Vertical position measured on each cropped facade, from its roof ridge to its sill.
# The name sits on the beam below the existing crest or along the hem of its awning.
const MOUNTS={
	"Inn":[.69,.49], "Restaurant":[.66,.63], "Store":[.66,.65], "Cafe":[.66,.61],
	"Town Hall":[.59,.50], "Library":[.62,.52], "School":[.60,.48], "Hospital":[.60,.47],
	"Police":[.599,.46], "Fire":[.515,.47], "Carpenter":[.60,.53], "Blacksmith":[.56,.52],
	"Ranch":[.58,.48], "Vet":[.60,.62], "Home":[.61,.56], "Barn":[.53,.54],
	"Tea Farmhouse":[.74,.64], "Tea Processing Shed":[.57,.61], "Fishing Shop":[.74,.56],
	"Harbor Homes":[.72,.57], "Onsen Resort":[.71,.63], "Mountain Lodge":[.66,.62],
	"Mine":[.40,.54], "Shrine Residence":[.60,.62], "Greenhouse":[.64,.64]
}
const CLOTH={"Inn":"254775","Restaurant":"882d32","Store":"375b35","Cafe":"a33f31",
	"Tea Farmhouse":"416238","Fishing Shop":"315b80","Harbor Homes":"28496a","Onsen Resort":"8b3031"}
var caption:String
var facade:String
var face:Rect2
var radius:float
var walker:Node2D
var nearby:=false
static var lettering:FontVariation

static func attach(sprite:Sprite2D,title:String,player:Node2D,foot:Vector2,reach:float):
	var marker=new()
	var bounds:Rect2=sprite.global_transform*sprite.get_rect()
	marker.caption=title
	marker.facade=sprite.get_meta("overhead_building",title)
	marker.radius=reach
	marker.walker=player
	marker.face=Rect2(bounds.position-foot,bounds.size)
	if lettering==null:
		lettering=FontVariation.new()
		lettering.base_font=ThemeDB.fallback_font
		lettering.variation_embolden=.45
	sprite.add_child(marker)
	marker.global_transform=Transform2D(0,foot)
	return bounds

func _process(_delta):
	if not is_visible_in_tree() or not is_instance_valid(walker):return
	var close=global_position.distance_squared_to(walker.global_position)<pow(radius*3.2,2)
	if close!=nearby:
		nearby=close
		queue_redraw()

func _draw():
	if nearby:
		var rim=PackedVector2Array()
		for i in range(33):rim.append(Vector2.from_angle(PI*i/32)*radius)
		draw_colored_polygon(rim,Color(.98,.85,.48,.22))
		draw_polyline(rim,Color(.25,.21,.14,.85),radius*.085,true)
		draw_polyline(rim,Color("ffe2a1"),radius*.045,true)
	var mount:Array=MOUNTS.get(facade,[.60,.56])
	var center=face.position+face.size*Vector2(.5,mount[0])
	var width:float=face.size.x*mount[1]
	var advance=lettering.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
	var scale_factor=minf(width/(advance+9),face.size.x*.102/32)
	draw_set_transform(center,0,Vector2.ONE*scale_factor)
	var half=width/(2*scale_factor)
	if CLOTH.has(facade):
		# The folded ends and stitched hem follow the storefront's own fabric.
		var cloth=Color(CLOTH[facade])
		var hem=PackedVector2Array([Vector2(-half,-16),Vector2(half,-16),Vector2(half-2,15),Vector2(half*.52,17),Vector2(0,16),Vector2(-half*.52,17),Vector2(-half+2,15)])
		draw_colored_polygon(hem,cloth)
		draw_polyline(hem.slice(2),cloth.lightened(.48),2,true)
		for side in [-1,1]:
			draw_line(Vector2(side*(half-5),-13),Vector2(side*(half-6),13),cloth.darkened(.29),2,true)
	var baseline=Vector2(-advance*.5,(lettering.get_ascent(32)-lettering.get_descent(32))*.5)
	if facade=="Fire":
		# Set the letters into the keystones along the crown of the arch.
		var x=-advance*.5
		for i in caption.length():
			var glyph=caption.substr(i,1)
			var next_x=-advance*.5+lettering.get_string_size(caption.left(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
			var t=(x+next_x)/advance
			var rise=t*t*13
			var origin=center+Vector2(x,baseline.y+rise)*scale_factor
			draw_set_transform(origin,atan(52*t/advance),Vector2.ONE*scale_factor)
			draw_string_outline(lettering,Vector2.ZERO,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,32,3,Color("ffdfaa"))
			draw_string(lettering,Vector2.ZERO,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("502b1a"))
			x=next_x
		return
	var stone=facade in ["Town Hall","School","Hospital","Barn"]
	var ink=Color("462c20") if stone or facade=="Mine" else Color("fff0c6")
	var edge=Color("fff0d3") if ink.r<.5 else Color("4c2d1a")
	draw_string_outline(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,3,edge)
	draw_string(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,ink)
