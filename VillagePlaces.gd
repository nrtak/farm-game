extends Node2D
const PLACES=[
 ["harbor",Vector2(1130,660),"Tidepool Cove","Watch the pools","Clear water fills the rock shelves. Look for sea stars, shells and anemones. Leave the pools as you found them."],
 ["town",Vector2(950,625),"School noticeboard","Read","This week: growing beans, drawing the village, and an afternoon nature walk. Lessons end at two."],
 ["town",Vector2(1120,1240),"Restaurant menu","Read","Today's kitchen uses local vegetables. Ask inside for a warm seasonal meal."],
 ["harbor",Vector2(1285,165),"Harbor bench","Sit and watch the tide","A gull circles the boats while someone sorts a net along the quay."],
 ["harbor",Vector2(870,217),"Catch board","Read","Take only what you need. Small fish and tide-pool creatures stay in the sea."],
 ["historic",Vector2(1320,790),"Shrine wishes","Read","For a gentle year. For someone far away. For the courage to begin again."]]
var fish_rack:Texture2D
var tea_shelf:Texture2D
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
 if area!=farm.location:
  area=farm.location;marks.clear();previous=farm.player.position
  fish_rack=null
  tea_shelf=null
  if area=="harbor":fish_rack=load("res://world/angled/fishing-display-v1.png")
 if area=="harbor" and tea_shelf==null and preload("res://VillageTraditions.gd").boat_stage(farm)>=3:
  tea_shelf=load("res://world/angled/tea-production-v1.png")
 if not farm.paused_by_player and farm.window_focused:age+=delta
 if farm.location=="harbor" and not farm.dialogue_open and farm.player.position.distance_to(previous)>24:
  marks.append([farm.player.position,age]);previous=farm.player.position
  if marks.size()>28:marks.pop_front()
 while not marks.is_empty() and age-marks[0][1]>15:marks.pop_front()
 queue_redraw()
func _draw():
 if farm==null or farm.inside_house or farm.location=="shop":return
 if farm.location=="harbor":
  draw_tea_post()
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
 if fish_rack:draw_texture_rect(fish_rack,Rect2(-43,-83,86,86),false)

func draw_tea_post():
 var origin=farm.REGION_ORIGINS.harbor+Vector2(358,446)
 draw_set_transform(origin)
 draw_line(Vector2.ZERO,Vector2(0,-222),Color("553723"),16,true)
 draw_line(Vector2(-1,0),Vector2(-1,-222),Color("b57243"),10,true)
 draw_line(Vector2(-4,-10),Vector2(-4,-215),Color("efbd78"),2,true)
 for y in range(-45,-20,6):
  draw_rect(Rect2(-11,y,22,5),Color("dca567"))
 draw_circle(Vector2(0,-222),11,Color("774823"))
 draw_circle(Vector2(-1,-224),8,Color("dc9750"))
 var s=preload("res://VillageTraditions.gd").state(farm)
 if int(s.get("boat",0))>=3:
  var idx=clampi(int(s.get("flag",0)),0,2)
  draw_texture_rect(preload("res://HarborFlags.gd").texture(idx),Rect2(3,-214,148,108),false)
  if tea_shelf:
   draw_set_transform(origin+Vector2(62,0))
   draw_texture_rect_region(tea_shelf,Rect2(95,-184,186,186),Rect2(627,627,627,627))
   draw_rect(Rect2(114,-26,150,28),Color("693d25"))
   draw_rect(Rect2(114,-27,150,15),Color("bb7b46"))
   for x in [143,189,235]:
    draw_circle(Vector2(x,-30),13,Color("ffe6bb"))
    draw_line(Vector2(x-12,-29),Vector2(x+12,-29),Color(preload("res://HarborFlags.gd").COLORS[idx]),5)
    draw_line(Vector2(x-13,-40),Vector2(x+13,-40),Color("fff9d5"),6)
    draw_line(Vector2(x-9,-41),Vector2(x+9,-41),Color("859b40"),3)
 draw_set_transform_matrix(Transform2D.IDENTITY)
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
