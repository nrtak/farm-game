extends Control

var direction := Vector2.ZERO:
	set(value):
		direction=value
		wants_run=value.length() >= (0.64 if wants_run else 0.78)
var wants_run := false
var finger := -1
var knob := Vector2.ZERO
var stick_radius := 58.0
var sensitivity := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		if finger != -1 or direction != Vector2.ZERO: reset_stick()
		return
	if event is InputEventScreenTouch:
		var local: Vector2 = event.position - global_position
		if event.canceled:
			if event.index==finger:
				reset_stick();get_viewport().set_input_as_handled()
			return
		if event.pressed and finger == -1 and local.distance_to(size / 2) < stick_radius + 14:
			finger = event.index
			update_knob(local)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			reset_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		update_knob(event.position - global_position)
		get_viewport().set_input_as_handled()

func update_knob(point: Vector2) -> void:
	knob = (point - size / 2).limit_length(stick_radius - 12)
	direction = (knob / (stick_radius - 12) * sensitivity).limit_length()
	if direction.length() < 0.15:
		direction = Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_VISIBILITY_CHANGED]:
		reset_stick()

func reset_stick() -> void:
	wants_run = false
	finger = -1
	direction = Vector2.ZERO
	knob = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	draw_circle(size / 2, stick_radius, Color(0.20, 0.25, 0.18, 0.45))
	draw_arc(size / 2, stick_radius, 0, TAU, 48, Color("ddcfa4"), 3)
	draw_circle(size / 2 + knob, 23, Color(0.94, 0.87, 0.69, 0.85))
