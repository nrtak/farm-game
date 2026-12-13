extends Node2D
# The left side of the lodge opens onto the same cedar bath seen from the mountain.
const BATH = Vector2(291, 301)
const LANDING = Vector2(530, 337)
const WALK = Vector2(530, 590)
const BASIS = Transform2D(Vector2(.85,0),Vector2(0,.5),Vector2.ZERO)
const ART = preload("res://world/painted/PaintedArt.gd")
var bath

func _ready():
	name = "OnsenGarden"
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bath = preload("res://world/angled/CedarBath.gd").new()
	bath.position = BATH
	bath.scale = Vector2(1.13, 1.92)
	add_child(bath)
	# Keep the planted border below the privacy screen and clear of the deck.
	for p in [Vector2(123,316),Vector2(193,482),Vector2(327,509),Vector2(410,465),Vector2(568,252)]:
		plant(4,p,63)
	for p in [Vector2(147,413),Vector2(247,505),Vector2(365,494),Vector2(456,265),Vector2(603,493)]:
		plant(2,p,51)
	bath.steam.z_index=1
	var sill=Node2D.new()
	sill.z_index=2
	sill.draw.connect(draw_sill.bind(sill))
	add_child(sill)

func plant(index:int,foot:Vector2,width:float):
	var sprite = preload("res://world/overhead/PaintedGarden.gd").create(index,foot,BASIS,Vector2.ZERO,width)
	sprite.z_as_relative=true
	sprite.z_index=1
	# Room props disappear on exit and are never part of the outdoor wind pass.
	if sprite.is_in_group(&"wind_foliage"):sprite.remove_from_group(&"wind_foliage")
	add_child(sprite)

func _process(_delta):
	if is_visible_in_tree():bath.steam.queue_redraw()

func surface(r:Rect2,material:String,scale:float,tint:Color):
	var poly=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	ART.fill(self,poly,material,scale,tint)

func _draw():
	# Leave the reception wall on the east. The wooden threshold marks the
	# transition from stone flooring to a planted courtyard.
	surface(Rect2(98,-5,527,530),"grass",395,Color.WHITE)
	draw_rect(Rect2(98,-5,527,530),Color(.18,.35,.14,.15))
	# Vertical cedar boards screen the outdoor spring from the mountain path.
	surface(Rect2(98,-90,527,256),"material-timber-wall",260,Color(.86,.69,.51))
	for i in range(27):
		var x=99+i*20
		draw_line(Vector2(x,-90),Vector2(x,155),Color("684127"),2)
		draw_line(Vector2(x+2,-90),Vector2(x+2,155),Color("edbb79"),1)
	for y in [-12,134]:
		draw_rect(Rect2(98,y,527,28),Color("673e29"))
		draw_rect(Rect2(98,y+3,527,18),Color("a56539"))
		draw_rect(Rect2(98,y+3,527,3),Color("e4ac68"))
	for x in [98,267,437,610]:
		draw_rect(Rect2(x,-90,18,260),Color("684529"))
		draw_rect(Rect2(x+3,-90,11,255),Color("995631"))
		draw_rect(Rect2(x+3,-90,3,255),Color("d39757"))
	for x in [98,610]:
		surface(Rect2(x,0,18,540),"material-timber-wall",210,Color(.78,.64,.50))
		draw_line(Vector2(x+1,0),Vector2(x+1,540),Color("694525"),3)
	draw_rect(Rect2(98,520,528,19),Color("68422b"))
	draw_rect(Rect2(98,519,528,8),Color("d4a46b"))
	for y in [296,421]:
		draw_rect(Rect2(410,y,85,10),Color("67412b"))
	for j in range(4):
		var end=Rect2(419+j*20,300,19,119)
		surface(end,"material-timber-wall",230,Color("e3c69a"))
	draw_rect(Rect2(460,275,140,358),Color("65402c"))
	for i in range(12):
		var plank=Rect2(464,278+i*29,132,27)
		surface(plank,"material-wood-floor",353,Color(.93,.80,.67))
		draw_line(plank.position,Vector2(plank.end.x,plank.position.y),Color("ffdfac"),2)
		for x in [472,588]:draw_circle(Vector2(x,plank.get_center().y),2,Color("805832"))
	for x in [455,595]:
		for y in [278,391,493]:
			draw_rect(Rect2(x,y,11,100),Color("654127"))
			draw_rect(Rect2(x+2,y,7,100),Color("c18a50"))
		for y in [280,398,523]:
			draw_rect(Rect2(x-5,y-32,21,46),Color("6b4329"))
			draw_rect(Rect2(x-2,y-28,15,39),Color("a67141"))
			draw_rect(Rect2(x-3,y-29,17,10),Color("ecc791"))

func draw_sill(sill:Node2D):
	# Low sill at the edge of the tiled lobby, open at the walkway.
	for y in [465,501]:
		sill.draw_rect(Rect2(110,y,340,15),Color("643e29"))
		sill.draw_rect(Rect2(110,y+2,350,8),Color("aa703e"))
		sill.draw_rect(Rect2(110,y+1,350,3),Color("e4b477"))
	for x in [113,224,337]:
		sill.draw_rect(Rect2(x,450,16,79),Color("684329"))
		sill.draw_rect(Rect2(x+2,452,12,72),Color("a3673c"))
		sill.draw_rect(Rect2(x,450,16,8),Color("e5b471"))
