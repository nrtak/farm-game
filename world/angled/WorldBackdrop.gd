extends Node2D
var farm
var mountains:Node2D
var grass=preload("res://world/overhead/painted-grass.png")
func _ready():
 process_priority=1001
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 z_index=-4090
 texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal)
 seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
 var north=visible and farm.perspective.near_area(Vector2(-1450,-6000),Vector2(4050,3000))
 if north and mountains==null:
  mountains=Node2D.new();add_child(mountains)
  var crests=[[Vector2(-415,-3130),1550.0,true],[Vector2(520,-3115),1530.0,false],[Vector2(1610,-3068),1720.0,true]]
  preload("res://world/overhead/MountainRange.gd").plant(mountains,crests,-825)
 elif not north and mountains!=null:
  mountains.free();mountains=null
# One coast continues under the cove and around the harbor, then turns west before the farm.
# Its offshore edges are outside every outdoor camera view.
static func western_water(f)->PackedVector2Array:
 var harbor:Vector2=f.REGION_ORIGINS.harbor
 var shore=PackedVector2Array([Vector2(-1210,-6000),Vector2(-1260,-3300),Vector2(-1330,-2720),Vector2(-1430,-2270),harbor+Vector2(420,-410),harbor+Vector2(330,-175)])
 var beach:PackedVector2Array=f.regions.harbor.land_outline
 for i in range(beach.size()-1):shore.append(harbor+beach[i])
 shore.append_array(PackedVector2Array([Vector2(-500,-350),Vector2(-810,-260),Vector2(-1190,-209),Vector2(-1750,-180),Vector2(-2570,-205),Vector2(-5300,-380),Vector2(-5300,-6000)]))
 return shore
func _draw():
 var bounds=Rect2(-5000,-6000,11000,10000)
 preload("res://world/painted/PaintedArt.gd").fill(self,PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]),"grass",400.0)
 var water=western_water(farm)
 var finish=preload("res://world/angled/TerrainFinish.gd")
 finish.water(self,water)
 finish.shoreline(self,water.slice(0,7),Vector2.ZERO,false,true)
 var first=5+farm.regions.harbor.land_outline.size()-1
 finish.shoreline(self,water.slice(first,water.size()-1),Vector2.ZERO,false,true)
