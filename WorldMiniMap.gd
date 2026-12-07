extends Control
var farm
var expanded=false
const COLORS={"farm":"b3bd75","town":"d6c6a0","mountain":"8d9e81","tea":"78a975","historic":"97b399","harbor":"cbbf91"}
const COVE=preload("res://world/angled/TidepoolCove.gd")
var last_position:=Vector2.INF
var last_room:=""
var last_area:=""
var was_inside:=false
func _ready():
 mouse_filter=Control.MOUSE_FILTER_STOP
 tooltip_text="World map · your location"
func _gui_input(event):
 if not expanded and ((event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
  farm.open_map();accept_event()
func _process(_delta):
 if farm==null or not is_visible_in_tree() or not is_instance_valid(farm.player):return
 if last_position==farm.player.position and last_area==farm.location and last_room==farm.shop_name and was_inside==farm.inside_house:return
 last_position=farm.player.position
 last_area=farm.location
 last_room=farm.shop_name
 was_inside=farm.inside_house
 queue_redraw()

func draw_region_shape(origin:Vector2,vertices:PackedVector2Array,color:Color):
 var mapped=PackedVector2Array()
 for vertex in vertices:mapped.append(point(origin+vertex))
 draw_colored_polygon(mapped,color)
const WORLD_BOUNDS=Rect2(-3300,-3250,7400,5350)
const AREA_NAMES={"farm":"Farm","town":"Village","mountain":"Highlands","tea":"Tea Country","historic":"Shrine & Falls","harbor":"Harbor"}
const NOTICE=preload("res://assets/ui-town-info.svg")
const INK=Color("343c33")
const CREAM=Color("fff2d5")

func side_key()->bool:return size.x>=680 and size.x>size.y*1.8

func map_rect()->Rect2:
 if not expanded:return Rect2(Vector2(10,10),size-Vector2(20,20))
 var space=Rect2(Vector2(12,10),size-Vector2(24,20))
 if side_key():space.size.x-=176
 else:space.size.y-=42
 var scale_factor=minf(space.size.x/WORLD_BOUNDS.size.x,space.size.y/WORLD_BOUNDS.size.y)
 var dimensions=WORLD_BOUNDS.size*scale_factor
 return Rect2(space.get_center()-dimensions*.5,dimensions)

func point(world:Vector2)->Vector2:
 var rect=map_rect()
 return rect.position+(world-WORLD_BOUNDS.position)/WORLD_BOUNDS.size*rect.size

func area_caption(at:Vector2,area:String):
 var font=ThemeDB.fallback_font
 var caption:String=AREA_NAMES[area]
 var font_size=clampi(roundi(map_rect().size.x/18),15,22)
 var width=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 var center=at
 # The three northern districts meet. Label the outer two from the margins.
 if area in ["historic","tea"]:
  var direction=-1 if area=="historic" else 1
  center.x=clampf(at.x+direction*(width*.5+14),width*.5+4,size.x-width*.5-4)
  center.y+=-9 if area=="historic" else 12
  draw_line(at,center-Vector2(direction*width*.5,0),CREAM,2,true)
 var baseline=center+Vector2(-width*.5,font_size*.32)
 draw_string_outline(font,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,INK)
 draw_string(font,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,CREAM)

func landmark(at:Vector2,index:int,radius:float):
 match index:
  0:draw_texture_rect(NOTICE,Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2),false)
  1:
   draw_circle(at,radius,INK,true,-1,true)
   draw_circle(at,radius*.68,Color("b9d894"),true,-1,true)
  2:
   draw_circle(at,radius,INK,true,-1,true)
   draw_circle(at,radius*.68,Color("65b5b7"),true,-1,true)

func draw_key():
 var titles=["Town Notices","Festival Green","Tidepool Cove"]
 var side=side_key()
 var font_size=20 if side else clampi(floori(size.x/37),12,18)
 var row_height=38
 var left=(map_rect().end.x+size.x-166)*.5 if side else 10.0
 for i in titles.size():
  var at=Vector2(left,size.y*.5+(i-1)*row_height) if side else Vector2(left+i*(size.x-20)/3,size.y-21)
  landmark(at+Vector2(10,0),i,10)
  draw_string(ThemeDB.fallback_font,at+Vector2(26,font_size*.35),titles[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,CREAM)
func _draw():
 if farm==null:return
 var style=StyleBoxFlat.new();style.bg_color=Color(.10,.20,.18,.65);style.border_color=Color(.88,.81,.61,.65);style.set_border_width_all(1);style.set_corner_radius_all(9)
 draw_style_box(style,Rect2(Vector2.ZERO,size))
 var captions={}
 for area in COLORS:
  var origin=Vector2.ZERO if area=="farm" else farm.TOWN_ORIGIN if area=="town" else farm.REGION_ORIGINS[area]
  var polygon=PackedVector2Array()
  if area=="harbor":
   for vertex in farm.regions.harbor.land_outline:polygon.append(point(origin+vertex))
   draw_region_shape(origin,farm.regions.harbor.HARBOR_HEADLAND,Color("abb483"))
   draw_region_shape(origin,COVE.land(),Color(COLORS.harbor))
  else:
   for vertex in preload("res://OutdoorContinuity.gd").footprint(farm,area):polygon.append(point(vertex))
  draw_colored_polygon(polygon,Color(COLORS[area]))
  var center=Vector2.ZERO
  for p in polygon:center+=p
  center/=polygon.size()
  if expanded:captions[area]=center
  if area=="farm":
   var river=PackedVector2Array()
   for vertex in farm.world_outline(farm.RIVER_OUTLINE):
    river.append(point(Vector2(clampf(vertex.x,farm.FARM_BOUNDS.position.x,farm.FARM_BOUNDS.end.x),vertex.y)))
   draw_colored_polygon(river,Color("7abcca"))
  if area in farm.regions:
   for water in water_shapes(area):
    var outline=PackedVector2Array()
    for vertex in water:outline.append(point(origin+vertex))
    draw_colored_polygon(outline,Color("7abcca"))
  if area=="harbor":
   draw_region_shape(origin,COVE.pool(),Color("65b5b7"))
   if expanded:landmark(point(origin+COVE.CENTER),2,5)
  var routes=farm.town.street_routes() if area=="town" else preload("res://WideRoads.gd").ROUTES.get(area,[])
  for route in routes:
   draw_line(point(origin+route[0]),point(origin+route[1]),Color(.95,.88,.65,.6),1 if not expanded else 2,true)
 var court=point(farm.TOWN_ORIGIN+farm.town.G.project(farm.town.station_calendar))
 landmark(court,0,8 if expanded else 5.5)
 if expanded:
  var green=point(farm.TOWN_ORIGIN+farm.town.G.project(farm.town.G.rect(farm.town.data.plaza).get_center()))
  landmark(green,1,6)
  for area in captions:area_caption(captions[area],area)
  draw_key()
 var location=world_location()
 var p=point(location)
 draw_circle(p,6 if expanded else 4,Color("fff6dc"));draw_circle(p,3 if expanded else 2,Color("c36548"))
 draw_string(ThemeDB.fallback_font,Vector2(7,16),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff2cd"))

# Interior coordinates are separate from the outdoor world. Use the same live
# entrance records as movement, so every shop marker stays at its real building.
func world_location()->Vector2:
 if farm.inside_house or (farm.location=="shop" and farm.shop_name=="Upper Floor"):return farm.farmhouse.DOOR_POSITION
 if farm.location=="shop":
  for door in preload("res://DoorEntry.gd").doors(farm):
   if door.name==farm.shop_name:return door.point
  return farm.TOWN_ORIGIN+farm.town.return_point(farm.shop_name)
 return farm.player.position

# Ponds and larger water bodies both appear at their actual world positions.
func water_shapes(area:String)->Array:
 if not farm.regions.has(area):return []
 var region=farm.regions[area]
 var shapes:Array=region.water_polygons.duplicate()
 if not region.pond_outline.is_empty():shapes.append(region.pond_outline)
 return shapes
