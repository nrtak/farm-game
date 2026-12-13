extends Node2D
const B=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
const CENTER=Vector2(935,585)
# The original painted basin is displayed upright; its water collider uses the same transform.
const BASIN_SIZE=Vector2(1536,1024)
const BASIN_WIDTH=175.0
const WATER_PIXELS=[Vector2(65,355),Vector2(240,300),Vector2(350,290),Vector2(450,240),Vector2(600,235),Vector2(735,208),Vector2(840,230),Vector2(1035,220),Vector2(1240,295),Vector2(1395,375),Vector2(1460,480),Vector2(1390,610),Vector2(1180,750),Vector2(1000,815),Vector2(760,820),Vector2(530,755),Vector2(380,660),Vector2(305,535),Vector2(155,485),Vector2(65,435)]
const ACCESS_START=Vector2(640,515)
const ACCESS_END=Vector2(690,675)
const ACCESS_WIDTH=150.0
var farm
var origin:Vector2
var area_art=preload("res://world/overhead/AreaArt.gd").new()
static var water_shape:PackedVector2Array
static func basin_point(pixel:Vector2)->Vector2:return CENTER+(pixel-BASIN_SIZE*.5)*(BASIN_WIDTH*2/BASIN_SIZE.x)
static func pool()->PackedVector2Array:
 if water_shape.is_empty():
  var outline=PackedVector2Array()
  for pixel in WATER_PIXELS:outline.append(basin_point(pixel))
  water_shape=Geometry2D.offset_polygon(outline,6.0)[0]
 return water_shape
func _ready():
 process_priority=1001 # Use the current camera bounds, including after a warp.
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 z_as_relative=false;z_index=-990;texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 origin=farm.REGION_ORIGINS.harbor;position=origin
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal);seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
 var body=StaticBody2D.new();body.collision_layer=16;body.collision_mask=0
 var water=CollisionPolygon2D.new();water.polygon=pool();body.add_child(water);add_child(body)
 var basin=Sprite2D.new();area_art.bind(basin,"res://world/angled/tidepool-cove-v1.png");basin.centered=false;basin.use_parent_material=true
 var ratio=BASIN_WIDTH/BASIN_SIZE.x
 basin.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*CENTER-BASIN_SIZE*ratio*.5)
 basin.z_as_relative=false;basin.z_index=-980;basin.set_meta("painted_tidepool_basin",true);add_child(basin)
 # Direct travel can change regions before the next rendered frame.
 farm.regions.harbor.visibility_changed.connect(sync_art)
 # Low coastal clusters frame the back of the cove. The broad access and
 # southern viewing sand remain open, with no extra collision bodies.
 for foot in [Vector2(892,440),Vector2(1118,474)]:
  if not garden_clear(foot):continue
  for offset in [Vector2(-15,5),Vector2(18,-8)]:
   var at=foot+offset
   if not garden_clear(at):continue
   var plant=preload("res://world/overhead/PaintedGarden.gd").create(2,at,B,origin,25)
   plant.set_meta("cove_garden",at);add_child(plant)
func _process(_delta):sync_art()
func sync_art():
 if not is_inside_tree() or not is_instance_valid(farm.perspective):return
 visible=farm.location=="harbor" or (not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS and farm.perspective.near_area(origin+CENTER-Vector2(240,200),Vector2(480,400)))
 area_art.set_loaded(visible)
static func garden_clear(point:Vector2)->bool:
 if Geometry2D.is_point_in_polygon(point,pool()):return false
 if point.distance_to(Geometry2D.get_closest_point_to_segment(point,ACCESS_START,ACCESS_END))<180:return false
 var water=pool()
 for i in range(water.size()):
  if point.distance_to(Geometry2D.get_closest_point_to_segment(point,water[i],water[(i+1)%water.size()]))<35:return false
 return true
