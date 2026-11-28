extends RefCounted
# The live doorway definitions are shared by tapping and automatic entry.
const HALF_WIDTH=44.0
static func doors(f)->Array:
 var result=[{"name":"Home","point":f.farmhouse.DOOR_POSITION,"out":Vector2.DOWN},{"name":"Barn","point":f.BARN_DOOR,"out":Vector2.DOWN}]
 if f.interior_progress.get("greenhouse",false):result.append({"name":"Greenhouse","point":f.FarmBuildings.GREENHOUSE_DOOR,"out":Vector2.DOWN})
 for b in f.town.BUILDINGS:
  var direction={"N":Vector2.UP,"E":Vector2.RIGHT,"S":Vector2.DOWN,"W":Vector2.LEFT}[b.facing]
  result.append({"name":b.name,"point":f.TOWN_ORIGIN+b.door,"out":f.town.G.project(direction).normalized()})
 for name in f.REGIONAL_ROOMS:
  var entry=f.REGIONAL_ROOMS[name]
  result.append({"name":name,"point":f.REGION_ORIGINS[entry[0]]+entry[1],"out":Vector2.DOWN})
 return result
static func wants(f,door:Dictionary)->bool:
 var outward:Vector2=door.out
 var delta:Vector2=f.player.position-door.point
 var front=delta.dot(outward);var side=absf(delta.dot(outward.orthogonal()))
 if front< -10 or front>40 or side>HALF_WIDTH:return false
 if not f.polish.path.is_empty():return f.polish.path[-1].distance_to(door.point)<12
 return f.player.velocity.length()>1 and f.player.velocity.normalized().dot(-outward)>.65
static func tap_target(f,world:Vector2)->Vector2:
 var basis=preload("res://world/angled/WorldPerspective.gd").BASIS
 var best=world;var distance=INF
 for door in doors(f):
  var offset=basis*(world-door.point)
  if absf(offset.x)>32 or offset.y< -46 or offset.y>18:continue
  if offset.length_squared()<distance:best=door.point;distance=offset.length_squared()
 return best
