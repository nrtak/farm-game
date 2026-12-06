extends Node2D
const ICON=preload("res://assets/ui-town-info.svg")

static func attach(board:Sprite2D):
	var sign=new()
	board.add_child(sign)
	var face=board.get_rect()
	sign.position=face.position+Vector2(face.size.x*.5,face.size.y*.19)
	sign.scale=Vector2.ONE*face.size.x/300.0

func _draw():
	var face=PackedVector2Array([Vector2(-134,-19),Vector2(-125,-25),Vector2(125,-25),Vector2(134,-19),Vector2(134,18),Vector2(125,24),Vector2(-125,24),Vector2(-134,18)])
	draw_colored_polygon(face,Color("25534c"))
	face.append(face[0])
	draw_polyline(face,Color("dfbb78"),4,true)
	draw_texture_rect(ICON,Rect2(-125,-21,42,42),false)
	var font=ThemeDB.fallback_font
	draw_string(font,Vector2(-81,12),"Town Notices",HORIZONTAL_ALIGNMENT_CENTER,203,29,Color("fff3d3"))
