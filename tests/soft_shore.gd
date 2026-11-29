extends SceneTree
func _initialize():call_deferred("run")
func run():
 var finish=preload("res://world/angled/TerrainFinish.gd")
 var coast=PackedVector2Array([Vector2(-300,-100),Vector2(300,-100),Vector2(300,100),Vector2(-300,100)])
 var surface=finish.bake_surface(coast,Vector2.ZERO,"sand",coast)
 var image=surface.texture.get_image();var alpha=[]
 for y in [20,65,100,125,165]:
  var pixel=(Vector2(0,y)-surface.bounds.position)/finish.GRAIN
  alpha.append(image.get_pixel(int(pixel.x),int(pixel.y)).a)
 assert(alpha[0]>.9 and alpha[4]<.02,"Sand becomes water across a broad bank")
 assert(alpha[1]>alpha[2] and alpha[2]>alpha[3],"Sand alpha is gradual at the physical shoreline")
 assert(alpha[2]>.05 and alpha[2]<.8,"The shoreline does not hard-cut from opaque sand to water")
 print("PASS: broad wet-sand/shallow-water transition with intermediate shoreline opacity: "+str(alpha))
 quit()
