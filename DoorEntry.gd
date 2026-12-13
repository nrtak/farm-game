extends RefCounted
# Taps and the named entrance prompt share the live doorway positions.
const HALF_WIDTH=64.0
const ENTRY_RADIUS=68.0
static func doors(f)->Array:
 var result=[{"name":"Home","point":f.farmhouse.DOOR_POSITION,"out":Vector2.DOWN},{"name":"Barn","point":f.BARN_DOOR,"out":Vector2.DOWN}]
 if f.interior_progress.get("greenhouse",false):result.append({"name":"Greenhouse","point":f.FarmBuildings.GREENHOUSE_DOOR,"out":Vector2.DOWN})
 for b in f.town.BUILDINGS:
  var direction={"N":Vector2.UP,"E":Vector2.RIGHT,"S":Vector2.DOWN,"W":Vector2.LEFT}[b.facing]
  result.append({"name":b.name,"point":f.TOWN_ORIGIN+b.door,"out":(f.town.G.project(direction)-f.town.G.project(Vector2.ZERO)).normalized()})
 for name in f.REGIONAL_ROOMS:
  var entry=f.REGIONAL_ROOMS[name]
  result.append({"name":name,"point":f.REGION_ORIGINS[entry[0]]+entry[1],"out":Vector2.DOWN})
 return result
static func on_landing(f,door:Dictionary,reach:float)->bool:
 var outward:Vector2=door.out
 var offset:Vector2=f.player.position-door.point
 var front=offset.dot(outward)
 return front>=-10 and front<=reach and absf(offset.dot(outward.orthogonal()))<=HALF_WIDTH
static func offered(f)->String:
 if f.inside_house or f.location not in preload("res://OutdoorContinuity.gd").AREAS or f.festival_active or f.fishing_active or f.door_retry>0:return ""
 var facing=Vector2.DOWN.rotated(f.facing_direction*PI/4)
 for door in doors(f):
  if not on_landing(f,door,96) or facing.dot(-door.out)<-.15:continue
  if f.polish.segment_clear(f.player.position,door.point):return door.name
 return ""
static func walking_in(f,door:Dictionary,motion:Vector2)->bool:
 var offset:Vector2=f.player.position-door.point
 return within_entry(offset,door.out,ENTRY_RADIUS) and approaching(offset,motion,door.out) and f.polish.segment_clear(f.player.position,door.point)
static func within_entry(offset:Vector2,out:Vector2,radius:float)->bool:
 return offset.dot(out)>=-1.0 and offset.length_squared()<=radius*radius
static func approaching(offset:Vector2,motion:Vector2,out:Vector2)->bool:
 return motion.dot(out)<=0.05 and motion.normalized().dot(-offset.normalized() if offset.length_squared()>1 else -out)>0.1
static func wants(f,door:Dictionary)->bool:
 # A route past a shop only enters when its destination is on the doorstep.
 return not f.polish.path.is_empty() and within_entry(f.polish.path[-1]-door.point,door.out,ENTRY_RADIUS) and within_entry(f.player.position-door.point,door.out,ENTRY_RADIUS) and f.polish.segment_clear(f.player.position,door.point)
static func tap_target(f,world:Vector2)->Vector2:
 var basis=preload("res://world/angled/WorldPerspective.gd").BASIS
 var best=world;var distance=INF
 var available=doors(f)
 # A tap on the painted sign uses the same physical landing as its door.
 for sign in f.get_tree().get_nodes_in_group(&"door_nameboards"):
  if sign.walker!=f.player or not sign.is_visible_in_tree():continue
  if not sign.sign_area.grow(8).has_point(sign.to_local(world)):continue
  for door in available:
   if sign.global_position.distance_to(door.point)<4:return door.point
 for door in available:
  var offset=basis*(world-door.point)
  if absf(offset.x)>50 or offset.y< -85 or offset.y>21:continue
  if offset.length_squared()<distance:best=door.point;distance=offset.length_squared()
 return best
