extends Node2D
const PLACES=[
 ["harbor",Vector2(1130,660),"Tidepool Cove","Watch the pools","Clear water fills the rock shelves. Look for sea stars, shells and anemones. Leave the pools as you found them."],
 ["town",Vector2(950,625),"School noticeboard","Read","This week: growing beans, drawing the village, and an afternoon nature walk. Lessons end at two."],
 ["town",Vector2(1120,1240),"Restaurant menu","Read","Today's kitchen uses local vegetables. Ask inside for a warm seasonal meal."],
 ["harbor",Vector2(1285,165),"Harbor bench","Sit and watch the tide","A gull circles the boats while someone sorts a net along the quay."],
 ["harbor",Vector2(870,217),"Catch board","Read","Take only what you need. Small fish and tide-pool creatures stay in the sea."],
 ["historic",Vector2(1320,790),"Shrine wishes","Read","For a gentle year. For someone far away. For the courage to begin again."]]
var board_frame=StyleBoxFlat.new()
var farm
var marks=[]
var previous=Vector2.ZERO
var area=""
var age=0.0
var seated:Node2D
func stand_up():
 if is_instance_valid(seated):seated.finish()
 seated=null
func setup(f):
 farm=f
 name="VillagePlaces"
 z_index=3
 board_frame.bg_color=Color("245768")
 board_frame.border_color=Color("845335")
 board_frame.set_border_width_all(4)
 board_frame.set_corner_radius_all(5)
 board_frame.shadow_color=Color(.18,.1,.05,.33)
 board_frame.shadow_size=2
 board_frame.shadow_offset=Vector2(0,2)
func point(entry:Array)->Vector2:
 return farm.TOWN_ORIGIN+farm.town.G.project(entry[1]) if entry[0]=="town" else farm.REGION_ORIGINS[entry[0]]+entry[1]
func nearest()->int:
 for i in range(PLACES.size()):
  if farm.location==PLACES[i][0] and farm.player.position.distance_to(point(PLACES[i]))<60:return i
 return -1
func at_seat()->bool:
 var i=nearest()
 if i<0 or not PLACES[i][3].begins_with("Sit"):return false
 var offset:Vector2=farm.player.position-point(PLACES[i])
 return offset.y>=0 and absf(offset.x)<=45
func action_label()->String:
 var i=nearest()
 if i<0:return ""
 return "Sit" if PLACES[i][3].begins_with("Sit") else str(PLACES[i][3])
func interact():
 var i=nearest()
 if i<0:return
 farm.close_dialogue()
 var place=PLACES[i];var c=farm.make_modal(place[2],true);farm.dialogue_text.text=place[4]
 if place[3].begins_with("Sit"):
  seated=load("res://BenchPose.gd").new();farm.add_child(seated);seated.begin(farm,point(place))
 c.add_child(farm.make_button("Stand up" if place[3].begins_with("Sit") else "Close",farm.close_dialogue))
func _process(delta):
 if farm==null:return
 if area!=farm.location:area=farm.location;marks.clear();previous=farm.player.position
 if not farm.paused_by_player and farm.window_focused:age+=delta
 if farm.location=="harbor" and not farm.dialogue_open and farm.player.position.distance_to(previous)>24:
  marks.append([farm.player.position,age]);previous=farm.player.position
  if marks.size()>28:marks.pop_front()
 while not marks.is_empty() and age-marks[0][1]>15:marks.pop_front()
 queue_redraw()
func _draw():
 if farm==null or farm.inside_house or farm.location=="shop":return
 for mark in marks:
  draw_circle(mark[0]+Vector2(-5,0),3,Color(.55,.43,.29,.35*(1-(age-mark[1])/15)))
  draw_circle(mark[0]+Vector2(5,8),3,Color(.55,.43,.29,.35*(1-(age-mark[1])/15)))
 for p in PLACES:
  if farm.location!=p[0]:continue
  var at=point(p);var b=farm.perspective.BASIS
  draw_set_transform_matrix(b.affine_inverse()*Transform2D(0,b*at))
  if "bench" in p[2]:
   draw_set_transform_matrix(Transform2D.IDENTITY)
   continue
  if p[2]=="Tidepool Cove":
   draw_cove_sign()
  elif p[2]=="Catch board":
   draw_catch_board()
  else:
   draw_line(Vector2.ZERO,Vector2(0,-30),Color("84633f"),4)
   draw_rect(Rect2(-22,-53,44,30),Color("805c3e"));draw_rect(Rect2(-18,-49,36,22),Color("eadbb7"))
   for y in [-43,-37,-31]:draw_line(Vector2(-13,y),Vector2(12,y),Color("9a8b70"),1)
  draw_set_transform_matrix(Transform2D.IDENTITY)
func draw_catch_board():
 draw_line(Vector2(0,0),Vector2(0,-42),Color("63412a"),6,true)
 draw_line(Vector2(-1,0),Vector2(-1,-42),Color("c2975c"),2,true)
 var frame=Rect2(-25,-54,50,36)
 draw_style_box(board_frame,frame)
 var fish=Vector2(-4,-36)
 draw_colored_polygon(PackedVector2Array([fish+Vector2(7,0),fish+Vector2(18,-7),fish+Vector2(18,7)]),Color("efc482"))
 var body=PackedVector2Array()
 for i in range(20):
  body.append(fish+Vector2.from_angle(i*TAU/20)*Vector2(12,7))
 draw_colored_polygon(body,Color("ffe6ad"))
 draw_circle(fish+Vector2(-6,-1),1.6,Color("205158"))

func draw_cove_sign():
 # A small engraved timber marker, with pictures readable without extra text.
 draw_line(Vector2(1,1),Vector2(1,-36),Color("624a32"),7,true)
 draw_line(Vector2(-1,0),Vector2(-1,-36),Color("bd9664"),2,true)
 var face=PackedVector2Array([Vector2(-31,-61),Vector2(30,-63),Vector2(33,-28),Vector2(-30,-27)])
 draw_colored_polygon(PackedVector2Array([Vector2(-30,-27),Vector2(33,-28),Vector2(31,-23),Vector2(-28,-22)]),Color("60452f"))
 preload("res://world/painted/PaintedArt.gd").fill(self,face,"material-wood-floor",130,Color(.90,.77,.57))
 draw_polyline(PackedVector2Array([Vector2(-30,-59),Vector2(29,-61),Vector2(31,-29),Vector2(-29,-28),Vector2(-30,-59)]),Color("825734"),2,true)
 for x in [-25,26]:
  draw_circle(Vector2(x,-55),1.5,Color("594733"));draw_circle(Vector2(x,-33),1.5,Color("594733"))
 # Fan shell, five raised ribs and a warm cream rim.
 var shell=PackedVector2Array([Vector2(-13,-34)])
 for i in range(13):
  var angle=PI+float(i)/12.0*PI;shell.append(Vector2(-13,-43)+Vector2(cos(angle)*10,sin(angle)*10))
 shell.append(Vector2(-13,-34));draw_colored_polygon(shell,Color("f2ddb0"));draw_polyline(shell,Color("72543c"),1,true)
 for i in range(5):
  var angle=PI+.25+float(i)*.66
  draw_line(Vector2(-13,-35),Vector2(-13,-43)+Vector2(cos(angle)*8,sin(angle)*8),Color("a17a50"),1,true)
 var star=PackedVector2Array()
 for i in range(10):star.append(Vector2(14,-44)+Vector2.from_angle(-PI*.5+i*PI/5)*(11 if i%2==0 else 5))
 draw_colored_polygon(star,Color("d99649"));draw_polyline(star+PackedVector2Array([star[0]]),Color("81562e"),1,true)
 draw_circle(Vector2(13,-45),2,Color("f1ca7c"))
