extends RefCounted
## Shared game controls use light surfaces and a dark green primary action.
const LINEN=preload("res://assets/button-linen.svg")
const JADE=preload("res://assets/button-jade.svg")
static var skins:Dictionary={}

static func face(primary:bool,state:StringName)->StyleBoxTexture:
	var key=("%s/%s" % [primary,state])
	if skins.has(key):return skins[key]
	var box=StyleBoxTexture.new()
	box.texture=JADE if primary else LINEN
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:box.set_texture_margin(side,14)
	box.content_margin_left=12
	box.content_margin_right=12
	box.content_margin_top=6
	box.content_margin_bottom=7
	match state:
		"hover":box.modulate_color=Color(.94,1.0,.94)
		"pressed","hover_pressed":box.modulate_color=Color(.81,.89,.79)
		"disabled":box.modulate_color=Color(.85,.84,.81,.76)
	skins[key]=box
	return box

static func apply(button:Button,primary:bool=false):
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		button.add_theme_stylebox_override(state,face(primary,state))
	var ink=Color("fff9e4") if primary else Color("253C33")
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,ink)
	button.add_theme_color_override("font_disabled_color",Color("e0e1c9") if primary else Color("696457"))
	button.add_theme_constant_override("h_separation",7)

static func panel()->StyleBoxFlat:
	var surface=StyleBoxFlat.new()
	surface.bg_color=Color("f8f5e9")
	surface.border_color=Color("b8c2ae")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(16)
	surface.shadow_color=Color(.08,.16,.12,.24)
	surface.shadow_size=6
	surface.shadow_offset=Vector2(0,3)
	surface.content_margin_left=16
	surface.content_margin_right=16
	surface.content_margin_top=9
	surface.content_margin_bottom=9
	return surface

static func selection()->StyleBoxFlat:
	var ring=StyleBoxFlat.new()
	ring.draw_center=false
	ring.border_color=Color("39775d")
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(12)
	return ring
