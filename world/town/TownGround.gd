extends Node2D
const G=preload("res://world/town/TownDisplayGeometry.gd")
var data:Dictionary
var grass:Texture2D
var paving:Array=[]
var stone_texture:Texture2D
const FINISH=preload("res://world/angled/TerrainFinish.gd")
func _ready():
 var fade=ShaderMaterial.new();fade.shader=preload("res://SeasonScenery.gdshader");material=fade
 z_as_relative=false;z_index=-850
 data=G.layout();grass=load("res://world/town/grass.png");texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED;queue_redraw()
 data.aprons.append_array([[1240,165,120,310],[310,165,100,310],[55,900,250,145],[1240,1475,120,240]])
 for a in data.roads+data.aprons+[data.plaza]:
  var shape=G.polygon(G.rect(a))
  var changed=true
  while changed:
   changed=false
   for i in range(paving.size()):
    var merged=Geometry2D.merge_polygons(shape,paving[i])
    if merged.size()==1:shape=merged[0];paving.remove_at(i);changed=true;break
  paving.append(shape)
func quad(r:Rect2,c:Color):draw_colored_polygon(G.polygon(r),c)
func stone(tile:Rect2,tone:Color,wear:float):
 if stone_texture==null:
  var noise=FINISH.noise_at(512,.06);var grit=FINISH.noise_at(901,.37)
  var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
  for y in range(128):
   for x in range(128):
    var shade=.94+noise.get_noise_2d(x,y)*.13+grit.get_noise_2d(x,y)*.055
    image.set_pixel(x,y,Color(shade,shade,shade,1))
  stone_texture=ImageTexture.create_from_image(image)
 var poly=G.polygon(tile)
 var uv=PackedVector2Array([tile.position/128.0,(tile.position+Vector2(tile.size.x,0))/128.0,tile.end/128.0,(tile.position+Vector2(0,tile.size.y))/128.0])
 draw_polygon(poly,PackedColorArray([tone.lightened(.06),tone,tone.darkened(.04),tone]),uv,stone_texture)
 if wear>.48:
  draw_line(poly[0]+Vector2(1,0),poly[1]-Vector2(1,0),tone.lightened(.13),.55,true)
func _draw():
 if data==null or data.is_empty():return
 var rng=RandomNumberGenerator.new();rng.seed=817
 for i in range(450):
  var point=Vector2(rng.randf_range(230,1850),rng.randf_range(290,1540))
  if G.on_road(point,data):continue
  var p=G.project(point)
  if sin(point.x*.021)+cos(point.y*.017)<1.0:continue
  draw_line(p,p+Vector2(1,-5),Color("6b8846"),1.5,true)
  draw_circle(p+Vector2(1,-5),2,Color("e8d7a2") if i%2 else Color("d5a7b6"))
 # Earth continues through the paving joints and grows into the verge.
 # Convert to shared world units so the dirt pattern meets neighbouring paths.
 draw_set_transform_matrix(global_transform.affine_inverse())
 for shape in paving:
  var world=PackedVector2Array()
  for point in FINISH.rounded(shape):world.append(global_transform*point)
  FINISH.dirt(self,world)
 draw_set_transform_matrix(Transform2D.IDENTITY)
 # Low planting beds occupy the unused backs of the blocks, never the streets.
 for row in [500,780,1060,1340]:
  for x in [1080,1430,1770]:
   var bed=Rect2(x,row-62,110,28)
   if G.on_road(bed.get_center(),data):continue
   quad(bed.grow(3),Color("857253"));quad(bed,Color("718b4c"))
   for n in range(8):
    var flower=G.project(Vector2(x+8+n*13,row-49))
    draw_circle(flower,3.5,Color("4f713c"))
    draw_circle(flower+Vector2(0,-2),1.8,Color("efd0a0") if n%2==0 else Color("dca0b4"))
 for y in range(150,1730,10):
  for x in range(45,2170,14):
   var p=Vector2(x+(7 if y%20==0 else 0),y)
   var center=p+Vector2(7,5)
   if not G.on_road(center,data):continue
   var depth=transition_depth(center)
   var coverage=smoothstep(-110,170,depth)
   var wear=sin(p.x*12.9898+p.y*78.233)*43758.5453;wear-=floor(wear)
   var patch=sin(p.x*.037+sin(p.y*.019))*cos(p.y*.031)
   if wear>clampf(coverage+patch*(1.0-coverage)*.32,0,1):continue
   var colors=[Color("e6cea8"),Color("dcc199"),Color("c9bca7"),Color("eed8b2"),Color("cbb6a0"),Color("e4c7a0")]
   var tone=colors[rng.randi_range(0,colors.size()-1)]
   var buried=1.0-coverage
   tone=tone.lerp(Color("bfa276"),buried*.65+maxf(0,patch)*.10)
   var tile=Rect2(p+Vector2(wear*.7,0),Vector2(13.2-wear*.5,9.2))
   # Individual stones extend past the old cut line; no clipped half bricks.
   quad(tile.grow(.35),Color("b9a486"));stone(tile,tone,wear)
   if buried>.03 or wear>.84:
    var a=G.project(tile.position+Vector2(1,1));var b=G.project(tile.position+Vector2(tile.size.x-2,1))
    draw_line(a,b,tone.lightened(.12),.7,true)
    var dust=tile.position+Vector2(2+wear*7,5)
    draw_circle(G.project(dust),.65+buried,Color(.65,.52,.34,.20+buried*.42))
func transition_depth(p:Vector2)->float:
 if absf(p.x-1300)<110:
  if p.y<540:return p.y-280
  if p.y>1350:return 1585-p.y
 if absf(p.x-360)<85 and p.y<600:return p.y-275
 if p.x<500 and p.y>850 and p.y<1100:return p.x-165
 return 1000.0
