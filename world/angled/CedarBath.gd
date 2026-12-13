extends Node2D
# Only scenery from outside. The roof overlaps the eastern edge of the bath.
const CENTER = Vector2(394, 210)
const RIM = Vector2(134, 78)
const BODY_CENTER = CENTER + Vector2(0, 16)
const BODY_RADIUS = RIM + Vector2(0, 16)

static func blocks(point:Vector2) -> bool:
	return ((point - BODY_CENTER) / (BODY_RADIUS + Vector2(16,16))).length_squared() <= 1.0

static func add_collision(region:Node2D):
	var edge := PackedVector2Array()
	for i in range(32):
		edge.append(Vector2.from_angle(i * TAU / 32) * BODY_RADIUS)
	var body := StaticBody2D.new()
	body.position = BODY_CENTER
	body.collision_layer = 16
	body.collision_mask = 0
	var collider := CollisionPolygon2D.new()
	collider.polygon = edge
	body.add_child(collider)
	region.add_child(body)

const INK = Color("68432f")
var steam := Node2D.new()

func _ready():
	add_child(steam)
	steam.draw.connect(draw_steam)

func oval(center:Vector2, radius:Vector2, top:Color, bottom:Color, surface:String=""):
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(64):
		var direction := Vector2.from_angle(i * TAU / 64)
		points.append(center + radius * direction)
		colors.append(top.lerp(bottom, (direction.y + 1) * .5))
	draw_polygon(points, colors)
	if not surface.is_empty():
		var tint := Color(1,1,1,.38 if surface=="water" else .44)
		preload("res://world/painted/PaintedArt.gd").fill(self, points, surface, 360, tint, CENTER)
	points.append(points[0])
	draw_polyline(points, top.lerp(bottom,.5), 1.25, true)

func ripple(center:Vector2, radius:Vector2, start:float, length:float, width:float):
	var points := PackedVector2Array()
	for i in range(25):
		points.append(center + radius * Vector2.from_angle(start + length * i / 24))
	draw_polyline(points, Color(1, 1, .92, .72), width, true)

func _draw():
	# Warm cypress staves with a single dark retaining band.
	oval(Vector2(0,40), RIM+Vector2(9,7), Color("24474980"), Color("2048496a"))
	oval(Vector2(0,32), RIM, INK, INK)
	oval(Vector2(0,28), RIM-Vector2(3,1), Color("8c5230"), Color("ca8146"), "material-timber-wall")
	for i in range(13):
		var p := Vector2.from_angle(PI * i / 12) * (RIM-Vector2(3,1))
		draw_line(p, p+Vector2(0,28), Color("855034"), 2, true)
	oval(Vector2(0,21), RIM, Color("66513e"), Color("574234"))
	oval(Vector2(0,15), RIM, INK, INK)
	oval(Vector2(0,11), RIM, Color("975633"), Color("c88b4d"))
	oval(Vector2.ZERO, RIM, INK, INK)
	oval(Vector2.ZERO, RIM-Vector2(3,3), Color("ffdc99"), Color("e9b171"), "material-timber-wall")
	ripple(Vector2.ZERO, RIM-Vector2(6,5), .3, 2.32, 2.8)
	oval(Vector2.ZERO, RIM-Vector2(15,12), Color("804326"), Color("ffdfaa"))
	oval(Vector2(0,5), RIM-Vector2(18,18), Color("218184"), Color("97f4cf"), "water")
	ripple(Vector2(0,5), Vector2(108,54), .32, 1.84, 2.5)
	ripple(Vector2(32,-10), Vector2(37,12), 3.6, 2.35, 2)
	# A small wooden spout and a pool of light under the stream.
	var source := Vector2(-64,-14)
	for offset in [0,1]:
		ripple(source, Vector2(17,6) * (1 + .65*offset), 0, TAU, 2)
	draw_line(Vector2(-94,-47), Vector2(-94,-103), INK, 22, true)
	draw_line(Vector2(-94,-47), Vector2(-94,-103), Color("b97b41"), 16, true)
	draw_line(Vector2(-94,-99), Vector2(-64,-74), INK, 19, true)
	draw_line(Vector2(-94,-99), Vector2(-64,-74), Color("efb669"), 13, true)
	draw_line(Vector2(-64,-72), source, Color("b5fff5bd"), 10, true)
	draw_line(Vector2(-67,-72), source, Color("f4fff7"), 3, true)
	draw_line(Vector2(-98,-90),Vector2(-98,-51),Color("f1c683"),2,true)
	oval(Vector2(-93,-102), Vector2(10,5), Color("a6763d"), Color("ffda8c"))
	oval(Vector2(-64,-74), Vector2(7,4), INK, Color("815030"))

func draw_steam():
	var t := Time.get_ticks_msec() * .001
	for i in range(3):
		var points := PackedVector2Array()
		for j in range(15):
			points.append(Vector2(-24+i*36+5*sin(t*2+i+j*.44), -17-j*3.5+5*sin(t+i)))
		steam.draw_polyline(points, Color(.96,1,.97,.31), 5, true)
