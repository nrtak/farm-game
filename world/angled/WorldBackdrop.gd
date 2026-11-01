extends Node2D
var farm
var grass=preload("res://world/town/grass.png")
func _ready():
 z_index=-4090
 texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
 var seasonal=ShaderMaterial.new();seasonal.shader=preload("res://SeasonScenery.gdshader");material=seasonal
 farm.season_scenery.materials.append(seasonal)
 seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
func _draw():
 var bounds=Rect2(-5000,-6000,11000,10000)
 draw_rect(bounds,Color("8eae62"))
 draw_texture_rect(grass,bounds,true,Color(.95,.98,.90,.26))

 preload("res://world/angled/TerrainFinish.gd").grass_variation(self,PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]))
 # The farm's southern river continues beyond the viewport, with no distant land strip.
 var water=PackedVector2Array([Vector2(-5000,1880),Vector2(6000,1880),Vector2(6000,7000),Vector2(-5000,7000)])
 preload("res://world/angled/TerrainFinish.gd").water(self,water)
