extends RefCounted
# Painted materials use the established room geometry and open center aisle.
const ART=preload("res://world/painted/PaintedArt.gd")
static func floor_detail(canvas:CanvasItem,room:String,r:Rect2):
 var rng=RandomNumberGenerator.new();rng.seed=217
 ART.draw_floor(canvas,room,r)
 if room in ["Shrine Residence","Onsen Resort","Tea Farmhouse"]:
  for x in [195,650]:
   var mat=Rect2(x,355,245,270)
   canvas.draw_texture_rect(ART.texture("interior-special",6),mat,false,Color(.80,.93,.67))
   for y in range(365,615,7):canvas.draw_line(Vector2(x+10,y),Vector2(x+235,y),Color(.84,.82,.57,.35),1)
 elif room in ["Home","Mountain Lodge","Hiro Cabin","Harbor Homes","Inn"]:
  var mat=Rect2(380,385,340,220)
  var tone=Color("8d665b") if room!="Harbor Homes" else Color("668e99")
  canvas.draw_texture_rect(ART.texture("interior-special",6),mat,false,Color(.80,.94,1.0) if room=="Harbor Homes" else Color.WHITE)
  canvas.draw_rect(mat.grow(-21),Color("b8a477"),false,2)
 elif room=="Barn":
  for i in range(650):
   var p=Vector2(rng.randf_range(r.position.x+12,r.end.x-12),rng.randf_range(r.position.y+12,r.end.y-12))
   if absf(p.x-550)<100:continue
   canvas.draw_line(p,p+Vector2(rng.randf_range(4,12),rng.randf_range(-4,4)),Color("d4b874"),1.6,true)
 elif room in ["Carpentry","Mountain Carpentry"]:
  for i in range(100):
   var p=Vector2(rng.randf_range(160,330),rng.randf_range(400,660))
   canvas.draw_arc(p,3,0,PI,6,Color("d7b77e"),1,true)
 if room=="Fire Station":
  for x in [390,705]:canvas.draw_line(Vector2(x,370),Vector2(x,730),Color("d8c55a"),5,true)

static func wall_detail(canvas:CanvasItem,room:String,a:Vector2,b:Vector2,d:Vector2,rise:Vector2):
 var timber=room in ["Home","Barn","Carpentry","Mountain Carpentry","Mountain Lodge","Hiro Cabin","Harbor Homes","Onsen Resort"]
 var temple=room=="Shrine Residence"
 var mine=room=="Mine"
 var color=Color("aa8c64") if timber else (Color("eee4c6") if temple else Color("dae0cf"))
 if mine:color=Color("666f68")
 if room=="Blacksmith":color=Color("9b998a")
 for edge in [[a,b],[b,d]]:
  var left:Vector2=edge[0];var right:Vector2=edge[1]
  ART.draw_wall(canvas,left,right,rise,timber,color)
  var direction=(right-left).normalized()
  if timber or temple or mine:
   var beam=Color("775938") if not temple else Color("8a4b36")
   for f in [0.0,.5,1.0]:
    var base=left.lerp(right,f);canvas.draw_line(base,base+rise,beam,10,true)
   canvas.draw_line(left+rise*.93,right+rise*.93,beam,9,true)
  if room in ["Clinic","Veterinarian","Fire Station"]:
   canvas.draw_line(left+rise*.35,right+rise*.35,Color("a15e4d") if room=="Fire Station" else Color("6b9990"),10,true)
  if room in ["School","Restaurant","Café","Tea Farmhouse","Tea Processing Shed"]:
   var center=left.lerp(right,.5)+rise*.33
   var half=direction*(120 if room=="School" else 55)
   var top=rise*.48
   canvas.draw_colored_polygon(PackedVector2Array([center-half,center+half,center+half+top,center-half+top]),Color("527067"))
   canvas.draw_polyline(PackedVector2Array([center-half,center+half,center+half+top,center-half+top,center-half]),Color("96724b"),5,true)
   for n in range(3):
    var line_start=center-half*.8+top*(.25+n*.23)
    canvas.draw_line(line_start,line_start+half*(1.15-n*.15),Color("d9dfbb"),2,true)
  if room in ["Clinic","Veterinarian"]:
   var center=left.lerp(right,.5)+rise*.58
   canvas.draw_line(center-direction*18,center+direction*18,Color("a85f52"),9,true)
   canvas.draw_line(center-rise*.14,center+rise*.14,Color("a85f52"),9,true)
