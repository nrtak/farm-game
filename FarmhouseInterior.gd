extends Node2D

var SIZE := Vector2(1000, 800)
var FLOOR := Rect2(90, 230, 820, 490)
const ENTRY := Vector2(500, 665)
const EXIT := Vector2(500, 700)
const BED_APPROACH := Vector2(670, 475)
const BED := Rect2(755, 245, 140, 210)
const TABLE := Rect2(290, 245, 175, 90)
const CALENDAR_APPROACH := Vector2(570, 320)
const CHEST := Rect2(100, 510, 145, 115)
const CHEST_APPROACH := Vector2(190, 665)
const READING_CHAIR := Rect2(300,490,120,95)
const LINEN_CABINET := Rect2(760,635,128,80)
const SOLIDS := [BED, TABLE, CHEST, Rect2(110, 200, 140, 85), Rect2(500, 200, 140, 65), READING_CHAIR, LINEN_CABINET]

func _ready() -> void:
	for rect in [Rect2(70,210,FLOOR.size.x+40,20),Rect2(70,720,FLOOR.size.x+40,20),Rect2(70,230,20,490),Rect2(FLOOR.end.x,230,20,490)]:
		obstacle(rect)
	for rect in SOLIDS: obstacle(rect)
	for rect in preload("res://HomeExpansion.gd").solids(home_level): obstacle(rect)
	for level in range(home_level):
		var x:=910+level*220
		obstacle(Rect2(x,190,10,340))
		obstacle(Rect2(x,630,10,90))

func obstacle(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = rect.get_center()
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func is_walkable(point: Vector2, radius: float = 12.0) -> bool:
	if not FLOOR.grow(-radius).has_point(point): return false
	for level in range(home_level):
		var x:=910+level*220
		if Rect2(x,190,10,340).grow(radius).has_point(point) or Rect2(x,630,10,90).grow(radius).has_point(point): return false
	for rect in SOLIDS:
		if rect.grow(radius).has_point(point): return false
	for rect in preload("res://HomeExpansion.gd").solids(home_level):
		if rect.grow(radius).has_point(point): return false
	return true

# SleepSequence uses this style for the blanket overlay.
func panel(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	return style

var home_level := 0
func apply_upgrade(level: int) -> void:
	home_level = clampi(level,0,2)
	FLOOR = Rect2(90,230,820+home_level*220,490)
	SIZE = Vector2(1000+home_level*220,800)
	for child in get_children():
		if child is StaticBody2D:
			remove_child(child)
			child.queue_free()
	_ready()
