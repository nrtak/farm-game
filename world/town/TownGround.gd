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
 var court=PackedVector2Array()
 for vertex in data.station_paving:court.append(G.project(vertex))
 var shapes=[court]
 for a in data.roads+data.aprons:shapes.append(G.polygon(G.rect(a)))
 for shape in shapes:
  var changed=true
  while changed:
   changed=false
   for i in range(paving.size()):
    var merged=Geometry2D.merge_polygons(shape,paving[i])
    if merged.size()==1:shape=merged[0];paving.remove_at(i);changed=true;break
  paving.append(shape)
func quad(r:Rect2,c:Color):draw_colored_polygon(G.polygon(r),c)
func stone(tile:Rect2,tone:Color,wear:float):
 var art=preload("res://world/painted/PaintedArt.gd")
 # Most stones share a pale limestone family; occasional warm/grey pieces
 # become accents instead of a random four-colour checkerboard.
 var r=art.region("paving-stones",0 if wear<.92 else 1).grow(-8)
 var dimensions=art.sheet("paving-stones").get_size()
 var uv=PackedVector2Array([r.position/dimensions,(r.position+Vector2(r.size.x,0))/dimensions,r.end/dimensions,(r.position+Vector2(0,r.size.y))/dimensions])
 draw_polygon(G.polygon(tile),PackedColorArray([Color.WHITE.lerp(tone,.18)]),uv,art.sheet("paving-stones"))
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
 for row in range(66):
  var y=150+row*24
  var course=[34,42,38,46,36][row%5]
  for x in range(35,2170,course):
   var p=Vector2(x+(course*.48 if row%2==0 else 0),y)
   var center=p+Vector2(course*.5,12)
   if not G.on_road(center,data):continue
   var depth=transition_depth(center)
   var coverage=minf(smoothstep(-110,170,depth),smoothstep(-5,32,verge_depth(center)))
   var wear=sin(p.x*12.9898+p.y*78.233)*43758.5453;wear-=floor(wear)
   var patch=sin(p.x*.037+sin(p.y*.019))*cos(p.y*.031)
   if wear>clampf(coverage+patch*(1.0-coverage)*.32,0,1):continue
   var tone=Color("e0cbae").lerp(Color("c9bea9"),.5+.5*sin(p.x*.008+p.y*.005))
   var buried=1.0-coverage
   tone=tone.lerp(Color("bfa276"),buried*.65+maxf(0,patch)*.10)
   var tile=Rect2(p+Vector2(wear*.7,wear*.8),Vector2(course-1.0-wear*.5,23.0-wear*.6))
   # Individual stones extend past the old cut line; no clipped half bricks.
   quad(tile.grow(.2),Color("c4b294"));stone(tile,tone,wear)
   if buried>.03 or wear>.84:
    var a=G.project(tile.position+Vector2(1,1));var b=G.project(tile.position+Vector2(tile.size.x-2,1))
    draw_line(a,b,tone.lightened(.12),.7,true)
    var dust=tile.position+Vector2(2+wear*7,5)
    draw_circle(G.project(dust),.65+buried,Color(.65,.52,.34,.20+buried*.42))
   if buried>.08:
    # Sparse exposed earth and tiny verge growth sit between whole stones.
    var root=G.project(tile.end-Vector2(2,2))
    draw_circle(root,1.2+buried*2,Color(.65,.54,.35,buried*.38))
    if wear>.68:draw_line(root,root+Vector2(-1,-3),Color(.44,.52,.28,buried*.65),1,true)
func verge_depth(p:Vector2)->float:
 var projected=G.project(p);var distance=10000.0
 # The merged perimeter excludes internal joins at road/apron intersections.
 for shape in paving:
  for i in range(shape.size()):
   var a=shape[i];var b=shape[(i+1)%shape.size()]
   var closest=Geometry2D.get_closest_point_to_segment(projected,a,b)
   var candidate=projected.distance_to(closest)
   if candidate>=distance:continue
   var normal=(b-a).normalized().orthogonal()*2
   # Polygon unions can retain a hole or overlap at a T junction. Boundaries
   # with paving on BOTH sides are internal seams, not an exposed verge.
   if G.on_road(G.unproject(closest+normal),data) and G.on_road(G.unproject(closest-normal),data):continue
   distance=candidate
 return distance/.767
func transition_depth(p:Vector2)->float:
 if absf(p.x-1300)<110:
  if p.y<540:return p.y-280
  if p.y>1350:return 1585-p.y
 if absf(p.x-360)<85 and p.y<600:return p.y-275
 if p.x<500 and p.y>850 and p.y<1100:return p.x-165
 return 1000.0
