extends Control
var farm
var expanded=false
const COLORS={"farm":"b3bd75","town":"d6c6a0","mountain":"8d9e81","tea":"78a975","historic":"97b399","harbor":"cbbf91"}
func _ready():
 mouse_filter=Control.MOUSE_FILTER_STOP
 tooltip_text="World map · your location"
func _gui_input(event):
 if not expanded and ((event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
  farm.open_map();accept_event()
func _process(_delta):queue_redraw()
func point(world:Vector2)->Vector2:
 return Vector2(10,10)+(world-Vector2(-3300,-3250))/Vector2(7400,5350)*(size-Vector2(20,20))
func _draw():
 if farm==null:return
 var style=StyleBoxFlat.new();style.bg_color=Color(.10,.20,.18,.65);style.border_color=Color(.88,.81,.61,.65);style.set_border_width_all(1);style.set_corner_radius_all(9)
 draw_style_box(style,Rect2(Vector2.ZERO,size))
 for area in COLORS:
  var origin=Vector2.ZERO if area=="farm" else farm.TOWN_ORIGIN if area=="town" else farm.REGION_ORIGINS[area]
  var polygon=PackedVector2Array()
  if area=="harbor":
   for vertex in farm.regions.harbor.land_outline:polygon.append(point(origin+vertex))
   var beach=PackedVector2Array()
   for vertex in preload("res://world/angled/TidepoolCove.gd").land():beach.append(point(origin+vertex))
   draw_colored_polygon(beach,Color("94996d"))
  else:
   for vertex in preload("res://OutdoorContinuity.gd").footprint(farm,area):polygon.append(point(vertex))
  draw_colored_polygon(polygon,Color("94996d"))
  var center=Vector2.ZERO
  for p in polygon:center+=p
  center/=polygon.size()
  var title={"farm":"Farm","town":"Village","mountain":"Highlands","tea":"Tea Country","historic":"Shrine & Falls","harbor":"Harbor"}[area]
  if expanded:draw_string(ThemeDB.fallback_font,center+Vector2(-32,0),title,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff2cd"))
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
   var cove=preload("res://world/angled/TidepoolCove.gd")
   draw_circle(point(origin+cove.CENTER),3 if not expanded else 8,Color("65b5b7"))
   if expanded:draw_string(ThemeDB.fallback_font,point(origin+cove.CENTER)+Vector2(-24,-13),"Tidepool Cove",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff2cd"))
  var routes=farm.town.street_routes() if area=="town" else preload("res://WideRoads.gd").ROUTES.get(area,[])
  for route in routes:
   draw_line(point(origin+route[0]),point(origin+route[1]),Color(.95,.88,.65,.6),1 if not expanded else 2,true)
 var court=point(farm.TOWN_ORIGIN+farm.town.G.project(farm.town.station_calendar))
 var icon_size=19 if expanded else 11
 draw_texture_rect(preload("res://assets/ui-town-info.svg"),Rect2(court-Vector2.ONE*icon_size*.5,Vector2.ONE*icon_size),false)
 if expanded:
  draw_string(ThemeDB.fallback_font,court+Vector2(-95,-9),"Town Notices",HORIZONTAL_ALIGNMENT_RIGHT,88,13,Color("fff2cd"))
  var green=point(farm.TOWN_ORIGIN+farm.town.G.project(farm.town.G.rect(farm.town.data.plaza).get_center()))
  draw_circle(green,4,Color("b9d894"))
  draw_string(ThemeDB.fallback_font,green+Vector2(-39,16),"Festival Green",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("fff2cd"))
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
