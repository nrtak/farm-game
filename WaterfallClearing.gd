extends Node2D
const SIZE:=Vector2(1600,1200)
const GROUND:= [Vector2(220,550),Vector2(550,500),Vector2(1050,500),Vector2(1380,550),Vector2(1390,940),Vector2(1030,1080),Vector2(980,1175),Vector2(620,1175),Vector2(560,1080),Vector2(220,950)]
var npcs: Array[Node2D]=[]
var title:="Moonveil Falls"
# Only the pack audit needs the original painting.
var background:Texture2D:
	get:return load("res://assets/map-waterfall-clearing-v1.png")
var kind:="waterfall"
var ambience:AudioStreamPlayer
func setup(_area: String,_people: Array) -> void:
	ambience=AudioStreamPlayer.new();ambience.stream=load("res://assets/audio/waterfall.wav");ambience.volume_db=-20;add_child(ambience)
func _process(_delta:float) -> void:
	if ambience==null or DisplayServer.get_name()=="headless": return
	var f=get_parent()
	if preload("res://ShrineFalls.gd").nearby(f) and f.window_focused and not f.paused_by_player:
		if not ambience.playing: ambience.play()
	elif ambience.playing: ambience.stop()
func _exit_tree() -> void:
	if is_instance_valid(ambience): ambience.stop();ambience.stream=null
func is_walkable(point: Vector2) -> bool:
	for offset in [Vector2.ZERO,Vector2(16,0),Vector2(-16,0),Vector2(0,16),Vector2(0,-16)]:
		if not Geometry2D.is_point_in_polygon(point+offset,PackedVector2Array(GROUND)): return false
	return true
func safe_point(point: Vector2) -> Vector2:
	return point if is_walkable(point) else Vector2(800,950)
func nearest_npc(_point: Vector2) -> Node2D: return null
# Shared region interface. This clearing has no residents to simulate.
func tick(_delta:float, _minute:float) -> void:
	pass
