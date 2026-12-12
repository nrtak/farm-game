extends RefCounted
# Painted materials use the established room geometry and open center aisle.
const ART=preload("res://world/painted/PaintedArt.gd")
const WALLS=preload("res://world/painted/room-walls.jpg")
static var walls:Dictionary={}

static func north_wall(canvas:CanvasItem,room:String,a:Vector2,b:Vector2):
 if walls.is_empty():walls=JSON.parse_string(FileAccess.get_file_as_string("res://world/painted/room-wall-sources.json"))
 var width:float=b.x-a.x
 var bay_width=minf(width,820.0 if room=="Home" else 880.0)
 var height:float=bay_width*canvas.B.x.x/canvas.B.y.y*90.0/768.0
 var x=a.x
 while x<b.x:
  var bay=minf(bay_width,b.x-x)
  var slot:int=walls["Upper Floor" if room=="Home" and x>a.x else room].slot
  var src=Rect2((slot%2)*768,floori(slot/2.0)*90,768*bay/bay_width,90)
  canvas.draw_texture_rect_region(WALLS,Rect2(x,a.y-height,bay,height),src)
  x+=bay

# Fit the painted rug in screen proportions while keeping its floor anchor.
static func rug_bounds(canvas:CanvasItem,area:Rect2)->Rect2:
 var texture=ART.texture("interior-special",6)
 var projected:Vector2=canvas.B.basis_xform(area.size)
 var scale_factor=minf(projected.x/texture.get_width(),projected.y/texture.get_height())
 var size:Vector2=canvas.B.affine_inverse().basis_xform(texture.get_size()*scale_factor)
 return Rect2(area.get_center()-size*.5,size)

static func floor_detail(canvas:CanvasItem,room:String,r:Rect2):
 var rng=RandomNumberGenerator.new();rng.seed=217
 ART.draw_floor(canvas,room,r)
 if room=="Tea Farmhouse":
  canvas.draw_texture_rect(ART.texture("interior-special",6),rug_bounds(canvas,Rect2(747,312,223,155)),false,Color(.82,.90,.74))
 elif room=="Shrine Residence":
  for x in [195,650]:
   var mat=Rect2(x,355,245,270)
   canvas.draw_texture_rect(ART.texture("interior-special",6),mat,false,Color(.80,.93,.67))
   for y in range(365,615,7):canvas.draw_line(Vector2(x+10,y),Vector2(x+235,y),Color(.84,.82,.57,.35),1)
 elif room in ["Home","Mountain Lodge","Hiro Cabin","Harbor Homes","Inn"]:
  var mat=rug_bounds(canvas,Rect2(380,385,340,220))
  var tone=Color("8d665b") if room!="Harbor Homes" else Color("668e99")
  canvas.draw_texture_rect(ART.texture("interior-special",6),mat,false,Color(.80,.94,1.0) if room=="Harbor Homes" else Color.WHITE)
  canvas.draw_rect(mat.grow(-21),Color("b8a477"),false,2)
 elif room in ["Café","Restaurant","Clinic","Veterinarian"]:
  var warm=room in ["Café","Restaurant"]
  var centers=[Vector2(365,524),Vector2(735,564)] if warm else [Vector2(399,610)]
  for center:Vector2 in centers:
   var tile=Rect2(center-Vector2(79,68),Vector2(158,136))
   var border=Color("a47650") if warm else Color("7ea59b")
   # An inset band of small tiles follows the table footprint.
   canvas.draw_rect(tile,border.lightened(.3)*Color(1,1,1,.65),false,2)
   for k in range(12):
    for y in [tile.position.y+2,tile.end.y-6]:
     var glaze=border if k%3==0 else border.lightened(.42)
     canvas.draw_rect(Rect2(tile.position.x+3+k*12.8,y,11.7,4),Color(glaze,.72))
   for k in range(10):
    for x in [tile.position.x+2,tile.end.x-6]:
     var glaze=border if k%3==1 else border.lightened(.42)
     canvas.draw_rect(Rect2(x,tile.position.y+6+k*12.5,4,11.4),Color(glaze,.72))
 elif room in ["Police Box","Town Hall","Archive","General Store","Upper Floor"]:
  var tint=Color("90abc5") if room in ["Police Box","Town Hall"] else (Color("8ca27a") if room=="Archive" else Color("d6bc97"))
  canvas.draw_texture_rect(ART.texture("interior-special",6),rug_bounds(canvas,Rect2(307,505,190,175)),false,tint)
 elif room in ["Barn","Ranch"]:
  for i in range(650):
   var p=Vector2(rng.randf_range(r.position.x+12,r.end.x-12),rng.randf_range(r.position.y+12,r.end.y-12))
   if absf(p.x-550)<100:continue
   canvas.draw_line(p,p+Vector2(rng.randf_range(4,12),rng.randf_range(-4,4)),Color("d4b874"),1.6,true)
 elif room in ["Carpentry","Mountain Carpentry"]:
  for i in range(100):
   var p=Vector2(rng.randf_range(160,330),rng.randf_range(400,660))
   canvas.draw_arc(p,3,0,PI,6,Color("d7b77e"),1,true)
 if room=="Fire Station":
  for x in [117,374]:canvas.draw_line(Vector2(x,332),Vector2(x,716),Color("d8c55a"),5,true)

static func sales_counter(canvas:CanvasItem,room):
 var mat:Rect2=room.sales_mat
 var teal=Color("37615a")
 canvas.draw_texture_rect(ART.texture("interior-special",6),mat,false,Color("b1c7ab"))
 canvas.draw_rect(mat.grow(-5),Color(teal,.92))
 canvas.draw_rect(mat.grow(-8),Color("d6b77d"),false,2,true)
 for x in [mat.get_center().x-12,mat.get_center().x+12]:
  var p=Vector2(x,mat.end.y-14)
  canvas.draw_polyline(PackedVector2Array([p+Vector2(-7,5),p+Vector2(0,-3),p+Vector2(7,5)]),Color("f2dec1"),3,true)
 # Keep the counter label at the customer edge; the tall painted till covers the wall behind it.
 var title:String=room.SALES[room.kind]
 var font=ThemeDB.fallback_font
 var width=mat.size.x-24
 var font_size=22
 while font_size>12 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:font_size-=1
 canvas.draw_set_transform(mat.position+Vector2(12,44),0,Vector2(1,canvas.B.x.x/canvas.B.y.y))
 canvas.draw_string(font,Vector2.ZERO,title,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,Color("fff1d3"))
 canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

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

static func wall_clock(canvas:CanvasItem,room:String,start:Vector2,finish:Vector2,minute:int):
 if room in ["Police Box","Town Hall","School","Archive","Clinic","Veterinarian"]:
  var center=start.lerp(finish,.335)+Vector2(0,-75)
  # The wall is drawn in ground coordinates. Keep the dial round on screen.
  canvas.draw_set_transform(center,0,Vector2(.82,1.39))
  var at=Vector2.ZERO
  canvas.draw_circle(at+Vector2(1,2),18,Color("9d815c"),true,-1,true)
  canvas.draw_circle(at,17,Color("73583d"),true,-1,true)
  canvas.draw_circle(at,14,Color("f0e3c8"),true,-1,true)
  for i in range(12):
   var dir=Vector2.UP.rotated(i*TAU/12)
   canvas.draw_line(at+dir*11,at+dir*13,Color("806e53"),1.3,true)
  canvas.draw_line(at,at+Vector2.UP.rotated(TAU*minute/720.0)*7,Color("514735"),2.3,true)
  canvas.draw_line(at,at+Vector2.UP.rotated(TAU*minute/60.0)*10,Color("514735"),1.5,true)
  canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
