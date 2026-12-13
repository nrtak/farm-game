extends Node2D

# Bottom of the mounted sign (including its shadow), measured from the roof
# ridge as a fraction of the cropped artwork. The second value sets its width.
const MOUNTS={
	"Inn":[.52,.49], "Restaurant":[.44,.63], "Store":[.44,.65], "Cafe":[.44,.61],
	"Town Hall":[.29,.50], "Library":[.36,.52], "School":[.40,.48], "Hospital":[.39,.47],
	"Police":[.38,.46], "Fire":[.38,.47], "Carpenter":[.39,.53], "Blacksmith":[.38,.52],
	"Ranch":[.38,.48], "Vet":[.36,.62], "Home":[.65,.56], "Barn":[.31,.54],
	"Tea Farmhouse":[.52,.64], "Tea Processing Shed":[.36,.61], "Fishing Shop":[.52,.56],
	"Harbor Homes":[.49,.57], "Onsen Resort":[.49,.63], "Mountain Lodge":[.47,.62],
	"Mine":[.35,.54], "Shrine Residence":[.43,.62], "Greenhouse":[.44,.64]
}
const CLOTH={"Inn":"254775","Restaurant":"882d32","Store":"375b35","Cafe":"a33f31",
	"Tea Farmhouse":"416238","Fishing Shop":"315b80","Harbor Homes":"28496a","Onsen Resort":"8b3031"}
var caption:String
var facade:String
var face:Rect2
var radius:float
var walker:Node2D
var nearby:=false
var sign_area:Rect2
var scale_factor:float
var advance:float
static var lettering:FontVariation

static func attach(sprite:Sprite2D,title:String,player:Node2D,foot:Vector2,reach:float):
	var marker=new()
	var bounds:Rect2=sprite.global_transform*sprite.get_rect()
	marker.caption="Library" if title=="Archive" else title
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
	marker.layout_sign()
	return bounds

func layout_sign():
	var mount:Array=MOUNTS.get(facade,[.40,.56])
	var bottom=face.position+face.size*Vector2(.5,mount[0])
	var width:float=face.size.x*clampf(mount[1]+.12,.55,.80)
	advance=lettering.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
	scale_factor=minf(width/(advance+39),face.size.x*.092/32)
	sign_area=Rect2(bottom-Vector2(width*.5,48*scale_factor),Vector2(width,44*scale_factor))
	add_to_group(&"door_nameboards")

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
	var width=sign_area.size.x
	draw_set_transform(sign_area.get_center(),0,Vector2.ONE*scale_factor)
	var half=width/(2*scale_factor)
	var frame=Rect2(-half,-22,width/scale_factor,44)
	var timber=Color("714329")
	var enamel=facade in ["Police","Fire","Town Hall","School","Hospital","Vet"]
	var face_color=Color(CLOTH.get(facade,{"Police":"284968","Fire":"913829","Hospital":"386959","Town Hall":"345a53","School":"425a70","Vet":"386959"}.get(facade,"87572f")))
	# Two short iron straps fasten the nameboard to the building.
	for x in [-half*.69,half*.69]:
		draw_rect(Rect2(x-3,-30,6,14),Color("493c31"))
		draw_circle(Vector2(x,-27),1.6,Color("eed49b"))
	draw_rect(Rect2(frame.position+Vector2(1,4),frame.size),Color("513a2a"))
	draw_rect(frame,timber)
	draw_texture_rect(preload("res://world/painted/material-timber-wall-v2.png"),frame,false,Color("e1b280"))
	var inset=frame.grow(-4)
	draw_rect(inset,face_color if enamel or CLOTH.has(facade) else Color(.39,.21,.09,.78))
	draw_rect(inset.grow(-1),Color("e1bb79"),false,1.6)
	for x in [frame.position.x+8,frame.end.x-8]:
		draw_circle(Vector2(x,0),2.8,Color("352c26"))
		draw_circle(Vector2(x-.4,-.7),1.8,Color("e7bc75"))
	var baseline=Vector2(-advance*.5,(lettering.get_ascent(32)-lettering.get_descent(32))*.5)
	draw_string_outline(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,3,Color("503722"))
	draw_string(lettering,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("fff0ca"))
