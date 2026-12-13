extends Node2D
var farm
var surfaces:Array=[]
var waters:Array=[]
const FINISH=preload("res://world/angled/TerrainFinish.gd")
const ROADS=preload("res://WideRoads.gd")
const LAYOUT=preload("res://ApprovedMapLayout.gd")
func _ready():
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 z_index=-900;texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal)
 seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
 call_deferred("build")
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
func lane(a:Vector2,b:Vector2,width:float):
 if a.distance_to(b)<1:return
 var side=(b-a).normalized().orthogonal()*(width*.5+8)
 var shape=PackedVector2Array([a+side,b+side,b-side,a-side])
 var changed=true
 while changed:
  changed=false
  for i in range(surfaces.size()):
   var merged=Geometry2D.merge_polygons(shape,surfaces[i])
   if merged.size()==1:shape=merged[0];surfaces.remove_at(i);changed=true;break
 surfaces.append(shape)
func build():
 for area in ["farm","mountain","tea","historic"]:
  var origin=Vector2.ZERO if area=="farm" else farm.REGION_ORIGINS[area]
  var routes=ROADS.ROUTES[area]
  for route in routes:
   var width=76 if area=="historic" and route in ROADS.SHRINE_LAWN_WALK else 180
   lane(origin+route[0],origin+route[1],width)
  for door:Vector2 in LAYOUT.doors(area).values():
   var best=door;var distance=INF
   for route in routes:
    var nearest=Geometry2D.get_closest_point_to_segment(door,route[0],route[1])
    if nearest.distance_to(door)<distance:best=nearest;distance=nearest.distance_to(door)
   lane(origin+door,origin+best,95)
 # A narrow shared apron along the grass margin, clear of the first beds.
 var well=preload("res://FarmResources.gd").WELL
 lane(Vector2(1485,well.y),farm.SHIPPING_BOX+Vector2(90,0),66)
 var pasture=preload("res://AnimalPasture.gd")
 lane(farm.BARN_DOOR+Vector2(0,70),pasture.GATE+Vector2(0,96),105)
 lane(pasture.FIELD_GATE-Vector2(72,0),pasture.FIELD_GATE+Vector2(105,-12),80)
 lane(well-Vector2(0,70),well,114)
 lane(farm.SHIPPING_BOX-Vector2(0,78),farm.SHIPPING_BOX,218)
 var t=farm.TOWN_ORIGIN;var g=farm.town.G
 # Paths meet paving well inside town, where scattered intact stones replace a dissolve.
 lane(t+g.project(Vector2(1300,420)),farm.REGION_ORIGINS.mountain+Vector2(800,1080),180)
 lane(t+g.project(Vector2(360,420)),farm.REGION_ORIGINS.historic+Vector2(950,1080),180)
 lane(t+g.project(Vector2(1300,1460)),Vector2(1485,440),180)
 lane(farm.REGION_ORIGINS.mountain+Vector2(1450,900),farm.REGION_ORIGINS.tea+Vector2(180,675),180)
 # Banks cover the decorative path shoulders wherever a lane skirts a pond.
 for area in ["mountain","tea","historic"]:
  var region=farm.regions[area]
  var polygons=[region.pond_outline] if area=="tea" else region.water_polygons
  for polygon in polygons:
   var world=polygon.duplicate()
   for i in range(world.size()):world[i]+=farm.REGION_ORIGINS[area]
   waters.append(world)
 for i in range(surfaces.size()):surfaces[i]=FINISH.rounded(surfaces[i])
 queue_redraw()
func _draw():
 for surface in surfaces:FINISH.dirt(self,surface)
 preload("res://world/overhead/TeaPark.gd").draw_walk(self,farm.REGION_ORIGINS.tea)
 for water in waters:FINISH.shore_water(self,water)
 var river:PackedVector2Array=farm.river_surface()
 FINISH.water(self,river)
 var south_start=farm.RIVER_NORTH_BANK.size()+1
 FINISH.shoreline(self,river.slice(0,south_start),Vector2.ZERO,false,true)
 FINISH.shoreline(self,river.slice(south_start),Vector2.ZERO,false,true)
