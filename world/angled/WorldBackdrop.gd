extends Node2D
var farm
var grass=preload("res://world/overhead/painted-grass.png")
func _ready():
 z_index=-4090
 texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal)
 seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
 var crests=[[Vector2(-415,-3130),1550.0,true],[Vector2(520,-3115),1530.0,false],[Vector2(1610,-3068),1720.0,true]]
 preload("res://world/overhead/MountainRange.gd").plant(self,crests,-825)
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
# One coast continues under the cove and past the harbor to the river mouth.
# Its offshore edges are outside every outdoor camera view.
static func western_water(f)->PackedVector2Array:
 var harbor:Vector2=f.REGION_ORIGINS.harbor
 var shore=PackedVector2Array([Vector2(-1210,-6000),Vector2(-1260,-3300),Vector2(-1330,-2720),Vector2(-1430,-2270),harbor+Vector2(420,-410),harbor+Vector2(330,-175)])
 var beach:PackedVector2Array=f.regions.harbor.land_outline
 for i in range(beach.size()-1):shore.append(harbor+beach[i])
 shore.append_array(PackedVector2Array([Vector2(-300,-260),Vector2(-307,20),Vector2(-278,160),Vector2(-163,288),Vector2(-48,465),Vector2(32,660),Vector2(58,910),Vector2(65,1450),Vector2(63,2040),Vector2(20,2430),Vector2(-60,4000),Vector2(-5300,4000),Vector2(-5300,-6000)]))
 return shore
func _draw():
 var bounds=Rect2(-5000,-6000,11000,10000)
 preload("res://world/painted/PaintedArt.gd").fill(self,PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]),"grass",400.0)
 var water=western_water(farm)
 var finish=preload("res://world/angled/TerrainFinish.gd")
 finish.water(self,water)
 finish.shoreline(self,water.slice(0,6),Vector2.ZERO,false,true)
 # The beach paints its own surf. Keep both banks open at the river mouth.
 var end_of_beach=5+farm.regions.harbor.land_outline.size()-1
 var bank=water.slice(end_of_beach,water.size()-2)
 var north=bank.slice(0,bank.size()-3)
 north.append(farm.river_surface()[0])
 finish.shoreline(self,north,Vector2.ZERO,false,true)
 var south=bank.slice(bank.size()-3)
 south.insert(0,farm.river_surface()[-1])
 finish.shoreline(self,south,Vector2.ZERO,false,true)
