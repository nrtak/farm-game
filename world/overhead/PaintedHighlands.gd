extends Node2D
# Local art study. Geometry, exits and building entry points are unchanged.
var farm
var host
const FINISH=preload("res://world/angled/TerrainFinish.gd")
const WATER=preload("res://world/overhead/painted-water.png")
var paint:ShaderMaterial
func _ready():
 z_as_relative=false;z_index=-850;texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal)
 seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
 var ground=Polygon2D.new();ground.polygon=PackedVector2Array([Vector2.ZERO,Vector2(1600,0),Vector2(1600,1200),Vector2(0,1200)])
 paint=ShaderMaterial.new();paint.shader=preload("res://world/overhead/PaintedGround.gdshader")
 paint.set_shader_parameter("meadow_tone",preload("res://world/painted/PaintedArt.gd").MEADOW_TONE)
 paint.set_shader_parameter("grass",load("res://world/overhead/painted-grass.png"));paint.set_shader_parameter("earth",load("res://world/overhead/painted-earth.png"))
 var routes=preload("res://WideRoads.gd").ROUTES.mountain.duplicate();var widths=PackedFloat32Array()
 for route in routes:widths.append(90.0)
 for door in preload("res://ApprovedMapLayout.gd").doors("mountain").values():
  var best=door;var distance=INF
  for route in preload("res://WideRoads.gd").ROUTES.mountain:
   var nearest=Geometry2D.get_closest_point_to_segment(door,route[0],route[1])
   if door.distance_to(nearest)<distance:best=nearest;distance=door.distance_to(nearest)
  routes.append([door,best]);widths.append(48.0)
 var segments=PackedVector4Array()
 for route in routes:segments.append(Vector4(route[0].x,route[0].y,route[1].x,route[1].y))
 paint.set_shader_parameter("count",routes.size());segments.resize(16);widths.resize(16)
 paint.set_shader_parameter("routes",segments);paint.set_shader_parameter("widths",widths)
 ground.material=paint;ground.z_index=-1;add_child(ground)
 queue_redraw()
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
 paint.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
func _draw():
 for poly in host.water_polygons:
  var uv=PackedVector2Array()
  for p in poly:uv.append(p/700.0)
  draw_polygon(poly,PackedColorArray([Color.WHITE]),uv,WATER)
  FINISH.shoreline(self,poly,get_parent().position,false)
