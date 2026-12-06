extends Node2D
# Visuals use the same retained obstacles as navigation. No additional collision.
const C=preload("res://OutdoorContinuity.gd")
var tree_cover:Array[Rect2]=[]
const B=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
var farm
var segments:Array=[]
var built=false
func _ready():call_deferred("build")
func clear(point:Vector2)->bool:return C.walkable(farm,point)
func obvious_water(area:String,p:Vector2)->bool:
 if area=="farm":return p.y>1770
 if area=="town":return farm.town.G.river_distance(farm.town.G.unproject(p),farm.town.data)<90
 var region=farm.regions[area]
 var waters=region.water_polygons.duplicate()
 if not region.pond_outline.is_empty():waters.append(region.pond_outline)
 if area=="harbor":
  # Sand already has a visible shoreline. Mark only dry inland boundaries.
  if not Geometry2D.is_point_in_polygon(p,region.land_outline):return true
  for i in range(region.land_outline.size()):
   if p.distance_to(Geometry2D.get_closest_point_to_segment(p,region.land_outline[i],region.land_outline[(i+1)%region.land_outline.size()]))<65:return true
 for shape in waters:
  if Geometry2D.is_point_in_polygon(p,shape):return true
  for i in range(shape.size()):
   if p.distance_to(Geometry2D.get_closest_point_to_segment(p,shape[i],shape[(i+1)%shape.size()]))<65:return true
 return false
# Sample the lower canopy and roots in world space. Town trees inherit a
# different transform, so local sprite width alone cannot locate them here.
func under_tree(point:Vector2)->bool:
 for cover in tree_cover:
  if not cover.has_point(point):continue
  var offset=(point-cover.get_center())/(cover.size*.5)
  if offset.length_squared()<=1.0:return true
 return false
func outline(area:String,points:PackedVector2Array):
 var origin=C.origin_for(farm,area)
 for i in range(points.size()):
  var a=points[i];var b=points[(i+1)%points.size()]
  if area=="tea" and is_equal_approx(a.x,b.x) and a.x>farm.regions.tea.land_size().x-25:continue
  var count=maxi(1,ceili(a.distance_to(b)/48))
  var normal=(b-a).normalized().orthogonal()*30
  for n in range(count):
   var start=a.lerp(b,float(n)/count);var finish=a.lerp(b,float(n+1)/count);var middle=(start+finish)*.5
   if obvious_water(area,middle):continue
   # The foot of the northern ridge marks this edge all the way past the mine.
   if area=="mountain" and middle.y<35 and is_equal_approx(a.y,b.y):continue
   if under_tree(origin+start.lerp(finish,.25)) and under_tree(origin+start.lerp(finish,.75)):continue
   var left=clear(origin+middle+normal);var right=clear(origin+middle-normal)
   # A neighbouring area can make BOTH sides walkable: never fence that seam.
   if left==right:continue
   # Do not bridge an opening or the end of a clipped approach corridor.
   var side=normal if left else -normal
   if not clear(origin+start+side) or not clear(origin+finish+side):continue
   segments.append({"area":area,"a":origin+start,"b":origin+finish,"safe":origin+middle+side,"blocked":origin+middle-side})
func rect_outline(area:String,r:Rect2):
 outline(area,PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]))
func build():
 if built:return
 built=true
 for tree:Sprite2D in get_tree().get_nodes_in_group(&"mature_landscape_trees"):
  if not farm.is_ancestor_of(tree):continue
  var bounds:Rect2=tree.global_transform*tree.get_rect()
  tree_cover.append(Rect2(bounds.position+bounds.size*Vector2(-.06,.10),bounds.size*Vector2(1.12,1.26)))
 for area in ["mountain","tea","harbor"]:
  var region=farm.regions[area]
  if not region.walk_outline.is_empty():outline(area,region.walk_outline)
  else:rect_outline(area,Rect2(Vector2.ZERO,region.land_size()).grow(-24))
 rect_outline("farm",farm.FARM_BOUNDS.grow(-farm.PLAYER_RADIUS))
 outline("town",farm.town.land_outline)
 tree_cover.clear()
 for entry in segments:
  var piece=FencePiece.new();piece.a=entry.a;piece.b=entry.b
  piece.z_as_relative=false;piece.z_index=clampi(1000+int((B*((entry.a+entry.b)*.5)).y*.1),1,4000)
  add_child(piece)
func _process(_delta):
 visible=not farm.inside_house and farm.location in C.AREAS
class FencePiece extends Node2D:
 var a:Vector2
 var b:Vector2
 func _draw():preload("res://world/angled/YardFence.gd").paint(self,a,b,Vector2(0,-42))
