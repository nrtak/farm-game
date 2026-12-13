extends Node2D

const YARD := preload("res://FarmYard.gd")
const DOOR_POSITION := YARD.HOME_DOOR

func _ready() -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = YARD.HOME_BASE.size
	collision.shape = shape
	body.position = YARD.HOME_BASE.get_center()
	body.add_child(collision)
	add_child(body)
