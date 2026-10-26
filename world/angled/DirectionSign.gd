extends Node2D
var destination="Town"
var points_left:=false
func _draw():
 var direction=-1.0 if points_left else 1.0
 draw_set_transform(Vector2(0,2),0,Vector2(1,.3));draw_circle(Vector2.ZERO,12,Color(0.18,.22,.10,.22));draw_set_transform(Vector2.ZERO)
 # A tapered timber post, with a lit face and a rough foot planted in the verge.
 draw_colored_polygon(PackedVector2Array([Vector2(-3,1),Vector2(4,2),Vector2(3,-54),Vector2(-5,-55)]),Color("705037"))
 draw_line(Vector2(-3,-50),Vector2(-1,0),Color("ba9160"),2,true)
 var points=[Vector2(-39,-55),Vector2(-17,-57),Vector2(28,-55),Vector2(40,-44),Vector2(27,-33),Vector2(7,-34),Vector2(-38,-32)]
 var plank=PackedVector2Array();var shadow=PackedVector2Array()
 for p in points:plank.append(Vector2(p.x*direction,p.y));shadow.append(Vector2(p.x*direction+1,p.y+3))
 draw_colored_polygon(shadow,Color("533a28"));draw_colored_polygon(plank,Color("a87845"))
 for i in range(12):
  var y=-53+i*1.5
  draw_line(Vector2(-34,y),Vector2(26,y+sin(i)*1.2),Color(.85,.65,.38,.08+float(i%3)*.035),1.4,true)
 draw_line(Vector2(-34,-53),Vector2(25,-54),Color("d1a76e"),1.5,true)
 draw_arc(Vector2(-26,-40),3,0,TAU,12,Color("78502f"),1,true)
 for p in [Vector2(-3,-51),Vector2(-2,-36)]:
  draw_circle(p,1.3,Color("503e2f"));draw_circle(p+Vector2(-.3,-.4),.5,Color("c7b591"))
 var font=ThemeDB.fallback_font
 var size=10;var width=font.get_string_size(destination,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 draw_string(font,Vector2(-width/2-direction*3,-40),destination,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f2dfb2"))
 for x in [-8,-5,6,9]:draw_line(Vector2(x,3),Vector2(x-2,-3-abs(x%3)),Color("6d8247"),1.5,true)
