extends RefCounted
const AREAS=["farm","town","mountain","tea","harbor","historic"]
# Only stitch close edges. Distant corners can face each other across open water.
const JOIN_MARGIN:=32.0
static func connected(area:String,other:String)->bool:return area in AREAS and other in AREAS
static func corridor(area:String,p:Vector2)->bool:
 match area:
  "town":return (p.y>230 and p.y<370 and (absf(p.x-1300)<65 or absf(p.x-360)<65)) or (p.x>120 and p.x<270 and absf(p.y-910)<65) or (p.y>1490 and p.y<1630 and absf(p.x-1300)<65)
  "mountain":return (absf(p.x)<90 and absf(p.y-1080)<65) or (p.x>=1450 and p.x<=1640 and absf(p.y-900)<78) or (p.y>1050 and p.y<1240 and absf(p.x-800)<78)
  "tea":return p.x>=-40 and p.x<=130 and absf(p.y-675)<78
  "harbor":return p.x>1450 and p.x<1640 and absf(p.y-585)<78
  "historic":return (p.y>1050 and p.y<1240 and absf(p.x-950)<78) or (absf(p.x-1600)<100 and absf(p.y-1080)<65)
 return false
static func exit_at(f,area:String,world:Vector2)->String:
 var origin=Vector2.ZERO if area=="farm" else (f.TOWN_ORIGIN if area=="town" else f.REGION_ORIGINS[area])
 var p=world-origin
 var target=""
 match area:
  "farm":
   if p.y<140 and absf(p.x-1485)<78:target="town"
  "town":
   p=f.town.G.unproject(p)
   if p.y<275 and absf(p.x-1300)<65:target="mountain"
   elif p.y<275 and absf(p.x-360)<65:target="historic"
   elif p.x<165 and absf(p.y-910)<65:target="harbor"
   elif p.y>=1585 and absf(p.x-1300)<65:target="farm"
  "mountain":
   if p.x<0 and p.x>-80 and absf(p.y-1080)<65:target="historic"
   elif p.x>=1600 and absf(p.y-900)<78:target="tea"
   elif p.y>=1200 and absf(p.x-800)<78:target="town"
  "tea":
   if p.x<0 and absf(p.y-675)<78:target="mountain"
  "harbor":
   if p.x>=1600 and absf(p.y-585)<78:target="town"
  "historic":
   if p.x>=1600 and p.x<1680 and absf(p.y-1080)<65:target="mountain"
   elif p.y>=1200 and absf(p.x-950)<78:target="town"
 return target

static func cross(f)->bool:
 if f.location not in AREAS or f.inside_house:return false
 var target=area_at(f,f.player.position)
 if target==f.location:target=""
 if target.is_empty():target=exit_at(f,f.location,f.player.position)
 if target.is_empty():
  var current=node_for(f,f.location)
  if not current.is_walkable(f.player.position-origin_for(f,f.location)):
   target=area_at(f,f.player.position)
   if target==f.location:target=""
 if target.is_empty():return false
 if f.festival_active:f.end_festival()
 if (f.location=="farm" and target=="town") or (f.location=="town" and target=="farm"):
  var fade=f.perspective.door_transition
  if fade.elapsed>=fade.DURATION and not f.get_meta("calm_scenery",false):fade.begin()
 f.location=target
 f.player.collision_mask=21
 load("res://DailyErrands.gd").visit(f,target)
 f.perspective.cancel_outdoor_pan()
 f.refresh_hud();f.save_game(false)
 f.polish.resume_crossing()
 return true

static func route(f,target:Vector2)->Array:
 if exit_at(f,f.location,target).is_empty() and f.polish.area_node().is_walkable(target-f.polish.area_origin()):return []
 var origins={"farm":Vector2.ZERO,"town":f.TOWN_ORIGIN}
 for area in ["mountain","tea","harbor","historic"]:origins[area]=f.REGION_ORIGINS[area]
 var destination=""
 for area in AREAS:
  var node=f if area=="farm" else (f.town if area=="town" else f.regions[area])
  if exit_at(f,area,target).is_empty() and node.is_walkable(target-origins[area]):destination=area;break
 if destination.is_empty() or destination==f.location:return []
 var graph={"farm":["town"],"town":["farm","mountain","historic","harbor"],"mountain":["town","tea","historic"],"tea":["mountain"],"historic":["town","mountain"],"harbor":["town"]}
 var queue=[[f.location]]
 var seen=[f.location]
 var next=""
 while not queue.is_empty():
  var chain=queue.pop_front()
  if chain[-1]==destination:next=chain[1];break
  for area in graph[chain[-1]]:
   if area not in seen:seen.append(area);queue.append(chain+[area])
 if next.is_empty():return []
 var points={"farm-town":[Vector2(1485,180),Vector2(1485,120)],"mountain-town":[Vector2(800,1160),Vector2(800,1220)],"mountain-tea":[Vector2(1560,900),Vector2(1620,900)],"tea-mountain":[Vector2(40,675),Vector2(-20,675)],"mountain-historic":[Vector2(40,1080),Vector2(-30,1080)],"historic-mountain":[Vector2(1560,1080),Vector2(1630,1080)],"historic-town":[Vector2(950,1160),Vector2(950,1220)],"harbor-town":[Vector2(1560,585),Vector2(1620,585)]}
 if f.location=="town":
  var raw={"farm":[Vector2(1300,1545),Vector2(1300,1600)],"mountain":[Vector2(1300,315),Vector2(1300,260)],"historic":[Vector2(360,315),Vector2(360,260)],"harbor":[Vector2(205,910),Vector2(150,910)]}[next]
  return [f.TOWN_ORIGIN+f.town.G.project(raw[0]),f.TOWN_ORIGIN+f.town.G.project(raw[1])]
 var pair=points[f.location+"-"+next]
 return [origins[f.location]+pair[0],origins[f.location]+pair[1]]

static func origin_for(f,area:String)->Vector2:
 return Vector2.ZERO if area=="farm" else (f.TOWN_ORIGIN if area=="town" else f.REGION_ORIGINS[area])
static func node_for(f,area:String):
 return f if area=="farm" else (f.town if area=="town" else f.regions[area])
static func footprint(f,area:String)->PackedVector2Array:
 if f.outdoor_footprints.has(area):return f.outdoor_footprints[area]
 var origin=origin_for(f,area)
 var poly:PackedVector2Array
 if area=="town":
  poly=f.town.land_outline.duplicate()
 elif area in ["historic","tea"]:
  poly=node_for(f,area).walk_outline.duplicate()
 else:
  var land:Rect2=f.FARM_BOUNDS if area=="farm" else Rect2(Vector2.ZERO,node_for(f,area).land_size())
  poly=PackedVector2Array([land.position,Vector2(land.end.x,land.position.y),land.end,Vector2(land.position.x,land.end.y)])
 if area=="harbor":
  poly=Geometry2D.merge_polygons(poly,f.regions.harbor.HARBOR_HEADLAND)[0]
 for i in range(poly.size()):poly[i]+=origin
 var bounds=Rect2(poly[0],Vector2.ZERO)
 for vertex in poly:bounds=bounds.expand(vertex)
 f.outdoor_footprints[area]=poly
 f.outdoor_search_bounds[area]=bounds.grow(JOIN_MARGIN+1)
 return poly
static func area_at(f,world:Vector2)->String:
 var nearby=[]
 var inside=false
 # Count distinct neighbouring maps. Duplicating the current map turns its
 # outer ocean edge into a false two-map passage.
 var areas=AREAS.duplicate()
 if f.location in areas:areas.erase(f.location);areas.push_front(f.location)
 for area in areas:
  if area not in AREAS:continue
  var poly=footprint(f,area)
  if not f.outdoor_search_bounds[area].has_point(world):continue
  var node=node_for(f,area);var local=world-origin_for(f,area)
  if Geometry2D.is_point_in_polygon(world,poly):
   if node.is_walkable(local) or (area!="farm" and node.is_walkable(local,true)):return area
   # A footprint's water and buildings never become grass merely because another map is close.
   inside=true
   continue
  var nearest=poly[0];var distance=INF
  for i in range(poly.size()):
   var p=Geometry2D.get_closest_point_to_segment(world,poly[i],poly[(i+1)%poly.size()])
   if p.distance_squared_to(world)<distance:nearest=p;distance=p.distance_squared_to(world)
  if distance<JOIN_MARGIN*JOIN_MARGIN:
   var center=Vector2.ZERO
   for vertex in poly:center+=vertex/float(poly.size())
   var inset=nearest.move_toward(center,22)
   var sample=inset-origin_for(f,area)
   if node.is_walkable(sample) or (area!="farm" and node.is_walkable(sample,true)):nearby.append([area,distance,nearest-world])
 # Bridge a gap only when walkable banks face the point from opposite sides.
 # Outside a shared corner both closest banks point back into the world.
 if not inside and nearby.size()>1:
  nearby.sort_custom(func(a,b):return a[1]<b[1])
  for i in range(nearby.size()-1):
   for j in range(i+1,nearby.size()):
    if nearby[i][2].dot(nearby[j][2])<0.0:return nearby[i][0]
 return ""
static func walkable(f,world:Vector2)->bool:
 return not area_at(f,world).is_empty()
