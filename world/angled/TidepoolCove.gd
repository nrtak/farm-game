extends Node2D
const B=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
const FINISH=preload("res://world/angled/TerrainFinish.gd")
const CENTER=Vector2(-610,-180)
# Water outline measured from the painted basin, including the northern shelves
# and western outflow. Physics and route planning share this same polygon.
const WATER_OUTLINE=[Vector2(-934.7,-382.7),Vector2(-894.6,-495.6),Vector2(-893.0,-498.1),Vector2(-837.5,-497.3),Vector2(-828.0,-494.7),Vector2(-464.4,-370.1),Vector2(-460.6,-367.5),Vector2(-437.7,-331.0),Vector2(-272.3,-29.5),Vector2(-272.4,-4.6),Vector2(-282.2,14.0),Vector2(-424.0,99.4),Vector2(-471.7,78.8),Vector2(-716.0,-31.8),Vector2(-719.9,-34.3),Vector2(-918.3,-175.5)]
const PALMS=[Vector2(-930,-430),Vector2(30,-120)]
const COAST=[Vector2(360,140),Vector2(180,-120),Vector2(0,-350),Vector2(-220,-570),Vector2(-700,-650),Vector2(-1080,-480),Vector2(-1200,-220),Vector2(-1200,-80),Vector2(-1000,120),Vector2(-700,290),Vector2(-380,300),Vector2(-150,210),Vector2(70,260),Vector2(220,350),Vector2(370,400)]
var farm
var origin:Vector2
static func land()->PackedVector2Array:return PackedVector2Array(COAST)
static var water_shape:PackedVector2Array
static func pool()->PackedVector2Array:
 if water_shape.is_empty():water_shape=Geometry2D.offset_polygon(PackedVector2Array(WATER_OUTLINE),6.0)[0]
 return water_shape
static func walkable(point:Vector2)->bool:
 for palm in PALMS:
  if point.distance_to(palm)<27:return false
 for offset in [Vector2.ZERO,Vector2(13,0),Vector2(-13,0),Vector2(0,13),Vector2(0,-13)]:
  if not Geometry2D.is_point_in_polygon(point+offset,land()):return false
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
 var rim=PackedVector2Array(WATER_OUTLINE)
 for i in range(rim.size()):
  for t in [0.0,.5]:
   var foot=rim[i].lerp(rim[(i+1)%rim.size()],t).lerp(CENTER,.025)
   add_child(paint.create("coastal-painted",3,foot,B,origin,42+fposmod(foot.x,12)))
 for i in range(12):
  var foot=CENTER+Vector2(cos(i*2.399)*190,sin(i*2.399)*100)
  if not Geometry2D.is_point_in_polygon(foot,pool()):continue
  var coral=paint.create("coastal-painted",4,foot,B,origin,30+posmod(i*7,18));coral.z_index=-980;coral.modulate=Color(.70,.92,.95,.88);add_child(coral)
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
func _draw():
 var sea=PackedVector2Array([Vector2(-10000,-10000),Vector2(250,-10000),Vector2(250,-750),Vector2(350,-500),Vector2(450,-300),Vector2(480,-150),Vector2(380,0),Vector2(0,0),Vector2(0,1600),Vector2(-10000,1600)])
 FINISH.shore_water(self,sea,origin)
 FINISH.natural(self,land(),origin,"sand",land())
 FINISH.shoreline(self,PackedVector2Array(COAST),origin,true)
 FINISH.shore_water(self,pool(),origin)
 FINISH.timber(self,Vector2(370,300),Vector2(100,225),62,origin)
 # Shells and tiny pebbles mark the open sand around the protected basin.
 var rng=RandomNumberGenerator.new();rng.seed=928
 for i in range(110):
  var p=Vector2(rng.randf_range(-1180,250),rng.randf_range(-620,330))
  if not walkable(p):continue
  draw_circle(p,rng.randf_range(1.5,4),Color("b4aa83"))
  if i%7==0:draw_arc(p,5,PI,TAU,8,Color("f0e1b6"),2,true)
