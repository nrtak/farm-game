extends Node2D
const B=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
const FINISH=preload("res://world/angled/TerrainFinish.gd")
const CENTER=Vector2(-610,-180)
# The original painted basin is displayed upright; its water collider uses the same transform.
const BASIN_SIZE=Vector2(1536,1024)
const BASIN_WIDTH=430.0
const WATER_PIXELS=[Vector2(65,355),Vector2(240,300),Vector2(350,290),Vector2(450,240),Vector2(600,235),Vector2(735,208),Vector2(840,230),Vector2(1035,220),Vector2(1240,295),Vector2(1395,375),Vector2(1460,480),Vector2(1390,610),Vector2(1180,750),Vector2(1000,815),Vector2(760,820),Vector2(530,755),Vector2(380,660),Vector2(305,535),Vector2(155,485),Vector2(65,435)]
const ACCESS_START=Vector2(440,350)
const ACCESS_END=Vector2(-60,200)
const ACCESS_WIDTH=150.0
const PALMS=[Vector2(-930,-430),Vector2(30,-120)]
const COAST=[Vector2(450,100),Vector2(220,-160),Vector2(0,-350),Vector2(-220,-570),Vector2(-700,-650),Vector2(-1080,-480),Vector2(-1200,-220),Vector2(-1200,-80),Vector2(-1000,120),Vector2(-700,290),Vector2(-380,300),Vector2(-150,300),Vector2(70,390),Vector2(240,480),Vector2(450,520)]
var farm
var origin:Vector2
static func land()->PackedVector2Array:return PackedVector2Array(COAST)
static var water_shape:PackedVector2Array
static func basin_point(pixel:Vector2)->Vector2:return CENTER+(pixel-BASIN_SIZE*.5)*(BASIN_WIDTH*2/BASIN_SIZE.x)
static func access_contains(point:Vector2)->bool:return point.distance_to(Geometry2D.get_closest_point_to_segment(point,ACCESS_START,ACCESS_END))<=ACCESS_WIDTH*.5
static func pool()->PackedVector2Array:
 if water_shape.is_empty():
  var outline=PackedVector2Array()
  for pixel in WATER_PIXELS:outline.append(basin_point(pixel))
  water_shape=Geometry2D.offset_polygon(outline,6.0)[0]
 return water_shape
static func walkable(point:Vector2,mainland:PackedVector2Array=PackedVector2Array())->bool:
 for palm in PALMS:
  if point.distance_to(palm)<27:return false
 for offset in [Vector2.ZERO,Vector2(13,0),Vector2(-13,0),Vector2(0,13),Vector2(0,-13)]:
  # The shared edge is dry land, not a coast: allow the whole body across the union.
  if not Geometry2D.is_point_in_polygon(point+offset,land()) and not Geometry2D.is_point_in_polygon(point+offset,mainland):return false
  if Geometry2D.is_point_in_polygon(point+offset,pool()):return false
 return true
func _ready():
 z_as_relative=false;z_index=-990;texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 origin=farm.REGION_ORIGINS.harbor;position=origin
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal);seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
 var body=StaticBody2D.new();body.collision_layer=16;body.collision_mask=0
 var water=CollisionPolygon2D.new();water.polygon=pool();body.add_child(water);add_child(body)
 var paint=preload("res://world/painted/PaintedArt.gd")
 var basin=Sprite2D.new();basin.texture=preload("res://world/angled/tidepool-cove-v1.png");basin.centered=false;basin.use_parent_material=true
 var ratio=BASIN_WIDTH/BASIN_SIZE.x
 basin.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*CENTER-BASIN_SIZE*ratio*.5)
 basin.z_as_relative=false;basin.z_index=-980;basin.set_meta("painted_tidepool_basin",true);add_child(basin)
 # Low coastal clusters frame the back of the cove. The broad access and
 # southern viewing sand remain open, with no extra collision bodies.
 for foot in [Vector2(-1040,-230),Vector2(-700,-555),Vector2(-355,-495),Vector2(115,35)]:
  if not garden_clear(foot):continue
  for offset in [Vector2(-15,5),Vector2(18,-8)]:
   var at=foot+offset
   if not garden_clear(at):continue
   var plant=preload("res://world/overhead/PaintedGarden.gd").create(2,at,B,origin,25)
   plant.set_meta("cove_garden",at);add_child(plant)
 for foot in PALMS:
  var palm=Sprite2D.new();palm.use_parent_material=true;palm.texture=paint.texture("coastal-painted",0);palm.centered=false
  var size=palm.texture.get_size();var scale=96.0/size.x
  palm.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*scale,0,B*foot-Vector2(48,size.y*scale*.95))
  palm.z_as_relative=false;palm.z_index=1000+int((B*(origin+foot)).y*.1);add_child(palm)
  var trunk=StaticBody2D.new();trunk.position=foot;trunk.collision_layer=16;trunk.collision_mask=0
  var shape=CollisionShape2D.new();var circle=CircleShape2D.new();circle.radius=12;shape.shape=circle;trunk.add_child(shape);add_child(trunk)
 var sign=preload("res://world/angled/DirectionSign.gd").new();sign.destination="Tidepools";sign.points_left=true
 sign.transform=B.affine_inverse()*Transform2D(0,B*Vector2(300,140));sign.z_as_relative=false;sign.z_index=1000+int((B*(origin+Vector2(300,140))).y*.1);add_child(sign)
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS and farm.perspective.near_area(origin+Vector2(-1300,-700),Vector2(1740,1100))
static func garden_clear(point:Vector2)->bool:
 if not walkable(point):return false
 if point.distance_to(Geometry2D.get_closest_point_to_segment(point,ACCESS_START,ACCESS_END))<180:return false
 var water=pool()
 for i in range(water.size()):
  if point.distance_to(Geometry2D.get_closest_point_to_segment(point,water[i],water[(i+1)%water.size()]))<90:return false
 return true
func _draw():
 var sea=PackedVector2Array([Vector2(-10000,-10000),Vector2(250,-10000),Vector2(250,-750),Vector2(350,-500),Vector2(450,-300),Vector2(480,-150),Vector2(380,0),Vector2(0,0),Vector2(0,1600),Vector2(-10000,1600)])
 FINISH.shore_water(self,sea,origin)
 FINISH.natural(self,land(),origin,"sand",land())
 FINISH.shoreline(self,PackedVector2Array(COAST),origin,true)
 FINISH.timber(self,ACCESS_START,ACCESS_END,ACCESS_WIDTH,origin)
 # Shells and tiny pebbles mark the open sand around the protected basin.
 var rng=RandomNumberGenerator.new();rng.seed=928
 for i in range(110):
  var p=Vector2(rng.randf_range(-1180,250),rng.randf_range(-620,330))
  if not walkable(p):continue
  draw_circle(p,rng.randf_range(1.5,4),Color("b4aa83"))
  if i%7==0:draw_arc(p,5,PI,TAU,8,Color("f0e1b6"),2,true)
