extends Node2D
var destination="Town"
var points_left:=false
var directions:Array=[]
var combined:=false
func _ready():
 if directions.is_empty():directions=[[destination,points_left]]
 add_to_group("outdoor_direction_signs")
 call_deferred("combine_neighbours")
func combine_neighbours():
 if combined:return
 var basis=preload("res://world/angled/WorldPerspective.gd").BASIS
 for other in get_tree().get_nodes_in_group("outdoor_direction_signs"):
  if other==self or other.combined or other.get_instance_id()>get_instance_id():continue
  if (basis*global_position).distance_to(basis*other.global_position)>235:continue
  if other.directions.size()+directions.size()>4:continue
  for entry in directions:
   var present=false
   for existing in other.directions:
    if existing[0]==entry[0]:present=true
   if not present:other.directions.append(entry)
  # Keep the post on the western verge, clear of the tea pond and its buildings.
  if (basis*global_position).x<(basis*other.global_position).x:other.global_position=global_position
  other.z_as_relative=false;other.z_index=1000+int((basis*other.global_position).y*.1)
  other.queue_redraw();combined=true;hide();remove_from_group("outdoor_direction_signs");return
func _draw():
 var entries=directions if not directions.is_empty() else [[destination,points_left]]
 var height=55+(entries.size()-1)*26
 draw_set_transform(Vector2(0,2),0,Vector2(1,.3));draw_circle(Vector2.ZERO,12,Color(.18,.22,.10,.22));draw_set_transform(Vector2.ZERO)
 draw_colored_polygon(PackedVector2Array([Vector2(-3,1),Vector2(4,2),Vector2(3,-height+1),Vector2(-5,-height)]),Color("705037"))
 draw_line(Vector2(-3,-height+5),Vector2(-1,0),Color("ba9160"),2,true)
 for i in range(entries.size()):plank(entries[i][0],entries[i][1],-(entries.size()-1-i)*26)
 for x in [-8,-5,6,9]:draw_line(Vector2(x,3),Vector2(x-2,-3-abs(x%3)),Color("6d8247"),1.5,true)
func plank(text:String,left:bool,rise:float):
 var direction=-1.0 if left else 1.0
 var font=ThemeDB.fallback_font;var size=10
 var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var extra=maxf(0,(width-57)*.5)
 draw_set_transform(Vector2(0,rise))
 var points=[Vector2(-39-extra,-55),Vector2(-17,-57),Vector2(28+extra,-55),Vector2(40+extra,-44),Vector2(27+extra,-33),Vector2(7,-34),Vector2(-38-extra,-32)]
 var outline=PackedVector2Array();var shadow=PackedVector2Array()
 for p in points:outline.append(Vector2(p.x*direction,p.y));shadow.append(Vector2(p.x*direction+1,p.y+3))
 draw_colored_polygon(shadow,Color("533a28"));draw_colored_polygon(outline,Color("a87845"))
 for i in range(12):
  var y=-53+i*1.5
  draw_line(Vector2(-34-extra,y),Vector2(26+extra,y+sin(i)*1.2),Color(.85,.65,.38,.08+float(i%3)*.035),1.4,true)
 draw_line(Vector2(-34-extra,-53),Vector2(25+extra,-54),Color("d1a76e"),1.5,true)
 draw_arc(Vector2(-26-extra,-40),3,0,TAU,12,Color("78502f"),1,true)
 for p in [Vector2(-3,-51),Vector2(-2,-36)]:
  draw_circle(p,1.3,Color("503e2f"));draw_circle(p+Vector2(-.3,-.4),.5,Color("c7b591"))
 draw_string(font,Vector2(-width/2-direction*3,-40),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("f2dfb2"))
 draw_set_transform(Vector2.ZERO)
