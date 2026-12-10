extends Node2D
# Visuals use the same retained obstacles as navigation. No additional collision.
const C=preload("res://OutdoorContinuity.gd")
var tree_cover:Array[Rect2]=[]
const B=Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
var farm
const Garden=preload("res://world/overhead/PaintedGarden.gd")
var segments:Array=[]
var wild_margin:Node2D
var sea:PackedVector2Array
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
 for area in ["mountain","tea"]:
  var region=farm.regions[area]
  if not region.walk_outline.is_empty():outline(area,region.walk_outline)
  else:rect_outline(area,Rect2(Vector2.ZERO,region.land_size()).grow(-24))
 rect_outline("farm",farm.FARM_BOUNDS.grow(-farm.PLAYER_RADIUS))
 outline("town",farm.town.land_outline)
 tree_cover.clear()
 wild_margin=Node2D.new()
 wild_margin.name="WildMargin"
 add_child(wild_margin)
 sea=preload("res://world/angled/WorldBackdrop.gd").western_water(farm)
 var cells={}
 for edge in segments:
  var outward:Vector2=(edge.blocked-edge.safe).normalized()
  var midpoint:Vector2=(edge.a+edge.b)*.5
  var rng=RandomNumberGenerator.new()
  rng.seed=hash(Vector2i(midpoint.round()))
  # Mark the first impassable step with low rocks and ground cover.
  var clump=Node2D.new()
  add_child(clump)
  var bend=sin(midpoint.x*.013+midpoint.y*.022)
  var reach=13.0+14.0*(1.0+bend)
  var foot=midpoint+outward*reach
  var stone=Garden.create(4 if bend>.20 else 2,foot,B,Vector2.ZERO,rng.randf_range(26,41))
  stone.flip_h=rng.randf()<.5
  clump.add_child(stone)
  # Uneven pockets of brush join the edge to the deeper wood.
  for depth in [46,88]:
   var shoulder=foot+outward*depth+outward.orthogonal()*rng.randf_range(-24,24)
   if not outside_land_and_water(shoulder):continue
   var shrub=Garden.create(4 if bend>.45 else 2,shoulder,B,Vector2.ZERO,rng.randf_range(38,57))
   shrub.flip_h=rng.randf()<.5
   clump.add_child(shrub)
  for step in range(1,10):
   var center=midpoint+outward*(step*118.0)
   for offset in [-1,0,1]:
    var cell=Vector2i(((center+outward.orthogonal()*offset*105.0)/118.0).floor())
    cells[cell]=true
 for cell:Vector2i in cells:
  var rng=RandomNumberGenerator.new()
  rng.seed=hash(cell)
  var foot=(Vector2(cell)+Vector2(rng.randf_range(.16,.84),rng.randf_range(.16,.84)))*118
  if not outside_land_and_water(foot):continue
  # Keep large canopies well back from paths, beaches and gates.
  var tall=rng.randf()<.65 and outside_land_and_water(foot+Vector2(0,-97)) and outside_land_and_water(foot+Vector2(77,0)) and outside_land_and_water(foot-Vector2(77,0))
  var index=0 if tall else (4 if rng.randf()<.72 else 2)
  var width=rng.randf_range(65,99) if tall else rng.randf_range(42,61)
  var plant=Garden.create(index,foot,B,Vector2.ZERO,width)
  plant.flip_h=rng.randf()<.5
  plant.modulate=Color.WHITE.darkened(rng.randf_range(.01,.14))
  wild_margin.add_child(plant)

func outside_land_and_water(point:Vector2)->bool:
 if Geometry2D.is_point_in_polygon(point,sea):return false
 for area in C.AREAS:
  var poly=C.footprint(farm,area)
  if farm.outdoor_search_bounds[area].has_point(point) and Geometry2D.is_point_in_polygon(point,poly):return false
 return true

func _process(_delta):
 visible=not farm.inside_house and farm.location in C.AREAS
