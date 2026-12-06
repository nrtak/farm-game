extends Node2D
const G=preload("res://world/town/TownDisplayGeometry.gd")
const ART={
 "Town Hall":["civic",Rect2(0,0,632,662),Vector2(435,598),false],
 "Library":["civic",Rect2(640,0,614,675),Vector2(342,620),false],
 "Police":["civic",Rect2(0,690,630,564),Vector2(430,470),false],
 "Fire":["civic",Rect2(640,640,614,614),Vector2(163,510),false],
 "Hospital":["market",Rect2(0,0,627,625),Vector2(448,560),false],
 "Store":["market",Rect2(627,0,627,625),Vector2(430,530),false],
 "Cafe":["cafe",Rect2(0,0,1254,1254),Vector2(445,1050),false],
 "Inn":["market",Rect2(627,635,627,619),Vector2(396,544),false],
 "Restaurant":["trades",Rect2(0,0,627,625),Vector2(400,582),false],
 "Carpenter":["trades",Rect2(627,0,627,625),Vector2(370,562),false],
 "Blacksmith":["trades",Rect2(0,635,627,619),Vector2(213,515),false],
 "Ranch":["trades",Rect2(627,635,627,619),Vector2(215,520),false],
 "Vet":["garden",Rect2(0,0,682,666),Vector2(475,607),false]}
var art_cache={}
var building_sprites:Array[Sprite2D]=[]
var station_board:Sprite2D
var town_layer:Node2D
var festival_flags:Line2D
func _ready():
 use_parent_material=true
 var basis=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
 transform=basis.affine_inverse()*Transform2D(0,-G.ORIGIN)
 town_layer=self
 z_index=1000+int((basis*get_parent().position-G.ORIGIN).y/10)
 add_child(preload("res://world/town/TownGround.gd").new())
 var layout:Dictionary=get_parent().data
 var buildings:Array=layout.buildings
 for b in buildings:
  place_building(b,buildings)
  plant_frontage(b)
 decorate_square(layout)
 decorate_station_yard(layout)
 place_decoration("garden",Rect2(610,640,644,614),Vector2(322,550),Vector2(510,380),140)
 for e in G.EXITS:
  if e[0]!="Farm":
   var point=e[1]+Vector2(95,55)
   var sign=preload("res://world/angled/DirectionSign.gd").new();sign.destination=e[0];sign.points_left=true;sign.position=G.project(point);sign.z_index=int(sign.position.y/10);add_child(sign)
 # Cluster planting in unused lawn while preserving the streets and door approaches.
 for p in preload("res://world/town/VillageGardens.gd").sites(layout):
  if G.on_road(p,layout):continue
  place_decoration("garden",Rect2(0,655,600,599),Vector2(300,575),p,85)
 # A broken windbreak follows the outer lawn down to the farm.
 for y in [821,916,1080,1180,1300,1430,1540]:
  var x=lerpf(2588,2220,clampf((y-712.0)/608.0,0.0,1.0))
  place_decoration("garden",Rect2(0,655,600,599),Vector2(300,575),Vector2(x+36,y),83+9*sin(y))
 place_sign("Festival Green",Vector2(layout.noticeboard[0],layout.noticeboard[1]))
 for segment in [[Vector2(1900,610),Vector2(1900,780)],[Vector2(1900,890),Vector2(1900,1060)],[Vector2(1900,1170),Vector2(1900,1340)]]:add_garden(segment[0],segment[1])
 var texture=load("res://world/angled/village-expansion-v1.png");var cell=texture.get_size()/2.0
 var playground=Sprite2D.new();playground.texture=load("res://world/angled/playground-open-v2.png");playground.centered=false;playground.scale=Vector2.ONE*(195.0/playground.texture.get_width())
 var foot=G.project(Vector2(900,350));playground.position=foot-Vector2(97,145);playground.z_index=int(foot.y/10)-1;add_child(playground)
 for child in get_children():
  if child is Sprite2D and child.material==null:child.use_parent_material=true

func decorate_square(layout:Dictionary):
 var coastal=preload("res://world/angled/CoastalGardenArt.gd")
 var stage=G.rect(layout.bandstand)
 var pavilion=yard_sprite(preload("res://world/town/festival-bandstand.png"),Vector2(stage.get_center().x,stage.end.y),149)
 get_parent().resident_buildings.append(preload("res://world/overhead/BuildingArt.gd").resident_bounds(pavilion,get_parent()))
 for raw in layout.square_benches:
  var bench=G.rect(raw)
  yard_sprite(coastal.texture(7),bench.get_center(),66)
 var square=G.rect(layout.plaza)
 var left=G.project(Vector2(square.position.x+20,stage.end.y+5))
 var right=G.project(Vector2(square.end.x-20,stage.end.y+5))
 for foot in [left,right]:
  yard_sprite(coastal.texture(6),G.unproject(foot),31)
 var cable=Line2D.new();cable.width=1.5;cable.antialiased=true;cable.default_color=Color("665339")
 cable.z_index=int(left.y/10);add_child(cable)
 festival_flags=cable;festival_flags.visible=get_parent().festival_decorated
 var colors=[Color("b94e49"),Color("dfa442"),Color("578f7e"),Color("7188a0")]
 for i in range(25):
  var t=i/24.0
  var top=left.lerp(right,t)+Vector2(-3,-43+18*sin(PI*t))
  cable.add_point(top)
  if i%2==1:
   var flag=Polygon2D.new()
   flag.polygon=PackedVector2Array([top-Vector2(5,0),top+Vector2(5,0),top+Vector2(1,10)])
   flag.color=colors[(i/2)%colors.size()];cable.add_child(flag)

func decorate_station_yard(layout:Dictionary):
 var garden=preload("res://world/overhead/PaintedGarden.gd")
 var board=preload("res://world/river_valley/ValleyScenery.gd").cell(preload("res://world/river_valley/village-yards.webp"),1,3,2)
 station_board=yard_sprite(board,get_parent().station_calendar,104)
 preload("res://world/town/NoticeboardHeader.gd").attach(station_board)
 for raw in layout.station_benches:
  var bounds=G.rect(raw)
  var seat=garden.create(1,G.project(bounds.get_center()),Transform2D.IDENTITY,Vector2.ZERO,64)
  seat.z_as_relative=true;seat.z_index=int(G.project(bounds.get_center()).y/10);add_child(seat)
 for point in [Vector2(1984,1083),Vector2(2154,1155)]:
  var flowers=garden.create(2,G.project(point),Transform2D.IDENTITY,Vector2.ZERO,30)
  flowers.z_as_relative=true;flowers.z_index=int(G.project(point).y/10);add_child(flowers)
 var inset=preload("res://world/town/CompassPaving.gd").new()
 inset.position=G.project(Vector2(2055,1178));inset.scale=Vector2.ONE*.36;inset.z_as_relative=false;inset.z_index=-849;add_child(inset)

func follow_player(_point:Vector2):
 # Shared character visibility now handles NPCs and the farmer after depth sorting.
 pass

func atlas(name:String,region:Rect2)->Texture2D:
 if not art_cache.has(name):art_cache[name]=load("res://world/town/"+name+"-atlas.png")
 var a=AtlasTexture.new();a.atlas=art_cache[name];a.region=region;return a
func place_building(b:Array,buildings:Array):
 var foot=G.project(G.door(b))
 var width=b[3]*G.AXIS_X.length()
 var height=(b[4]+32.0)*G.AXIS_Y.length()
 var sprite=preload("res://world/overhead/BuildingArt.gd").create(b[0],Vector2.ZERO,Transform2D.IDENTITY,Vector2.ZERO,width,height)
 # Keep a walkable strip of pavement visible in front of the doorway one row up.
 var available_height:float=sprite.texture.get_height()*sprite.scale.y
 for neighbor in buildings:
  var north_door=G.project(G.door(neighbor))
  if north_door.y<foot.y and absf(north_door.x-foot.x)<width*.65:
   available_height=minf(available_height,foot.y-north_door.y-76.0)
 for raw in get_parent().data.roads:
  var street=G.rect(raw)
  if street.size.x<=street.size.y or street.end.y>b[2] or street.end.x<b[1] or street.position.x>b[1]+b[3]:continue
  available_height=minf(available_height,(G.door(b).y-street.end.y)*G.AXIS_Y.length()-12.0)
 var factor=clampf(available_height/(sprite.texture.get_height()*sprite.scale.y),.65,1.0)
 sprite.scale*=factor
 sprite.position=sprite.position*factor+foot
 sprite.z_as_relative=true;sprite.z_index=int(foot.y/10)-1
 sprite.set_meta("entrance",foot);town_layer.add_child(sprite);building_sprites.append(sprite)
func place_decoration(sheet:String,region:Rect2,anchor:Vector2,point:Vector2,width:float):
 if sheet=="garden" and region.position.y>650:
  var tree=preload("res://world/overhead/PaintedGarden.gd").create(0,G.project(point),Transform2D.IDENTITY,Vector2.ZERO,width)
  tree.z_as_relative=true;tree.z_index=int(G.project(point).y/10);add_child(tree);return
 var sprite=Sprite2D.new();sprite.texture=atlas(sheet,region);sprite.centered=false;sprite.scale=Vector2.ONE*(width/region.size.x)
 sprite.position=G.project(point)-anchor*sprite.scale;sprite.z_index=int(G.project(point).y/10);town_layer.add_child(sprite)
func place_sign(text:String,point:Vector2):
 var sign=Label.new();sign.text=text;sign.position=G.project(point)-Vector2(45,35);sign.z_index=int(G.project(point).y/10)
 sign.add_theme_font_size_override("font_size",14);sign.add_theme_color_override("font_color",Color("473827"))
 var style=StyleBoxFlat.new();style.bg_color=Color("f1dfb3");style.border_color=Color("8a6846");style.set_border_width_all(2);style.content_margin_left=7;style.content_margin_right=7;style.content_margin_top=4;style.content_margin_bottom=4
 var post=Line2D.new();post.points=PackedVector2Array([Vector2(0,-8),Vector2(0,12)]);post.width=5;post.default_color=Color("795638");post.position=G.project(point);post.z_index=sign.z_index;town_layer.add_child(post)
 sign.add_theme_stylebox_override("normal",style);town_layer.add_child(sign)
 return sign


func plant_frontage(b:Array):
 if b[0] not in ["Town Hall","Library","Hospital","Cafe"]:return
 var lot=Rect2(b[1],b[2],b[3],b[4])
 var edge=lot.get_center()-Vector2(lot.size.x/2-6,0)
 add_garden(edge-Vector2(0,24),edge+Vector2(0,24))
func add_garden(a:Vector2,b:Vector2):
 var count=maxi(1,int(a.distance_to(b)/46.0))
 for i in range(count):
  var point=a.lerp(b,(i+.5)/count)
  var bloom=preload("res://world/overhead/PaintedGarden.gd").create(2,G.project(point),Transform2D.IDENTITY,Vector2.ZERO,24+fposmod(point.x,7))
  bloom.z_as_relative=true;bloom.z_index=int(G.project(point).y/10);add_child(bloom)
func yard_sprite(texture:Texture2D,point:Vector2,width:float)->Sprite2D:
 var sprite=Sprite2D.new();sprite.texture=texture;sprite.centered=false
 sprite.scale=Vector2.ONE*width/texture.get_width()
 var foot=G.project(point)
 sprite.position=foot-Vector2(width*.5,texture.get_height()*sprite.scale.y*.94)
 sprite.z_index=int(foot.y/10);town_layer.add_child(sprite)
 return sprite
func fill_yard(b:Array):
 var r=Rect2(b[1]+14,b[2]+14,b[3]-28,b[4]-28)
 var corners=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
 var front={"N":0,"E":1,"S":2,"W":3}[b[5]]
 # Planters belong inside the existing fenced footprint, not in the public street.
 for edge in range(4):
  if edge==front:continue
  for fraction in [.25,.75]:
   yard_sprite(preload("res://world/angled/CoastalGardenArt.gd").texture(2),corners[edge].lerp(corners[(edge+1)%4],fraction),32)
 var back=(front+2)%4
 var center=corners[back].lerp(corners[(back+1)%4],.5)
 var regions={"Carpenter":Rect2(655,325,325,295),"Blacksmith":Rect2(655,325,325,295),"Fire":Rect2(680,610,280,300),"Store":Rect2(330,320,320,290),"Restaurant":Rect2(330,320,320,290),"Cafe":Rect2(990,45,310,270),"Inn":Rect2(990,45,310,270)}
 if regions.has(b[0]):
  var art=AtlasTexture.new();art.atlas=load("res://world/angled/furniture.png");art.region=regions[b[0]]
  yard_sprite(art,center,48)
 else:yard_sprite(preload("res://world/angled/CoastalGardenArt.gd").texture(2),center,42)
