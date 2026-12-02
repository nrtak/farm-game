extends RefCounted
# Pick the visible fruit, whose artwork rises above its soil anchor.
static func tapped_ripe(f,world:Vector2)->int:
 var greenhouse=f.location=="shop" and f.shop_name=="Greenhouse"
 if not greenhouse and (f.location!="farm" or f.inside_house):return -1
 var plots:Array=preload("res://FarmBuildings.gd").greenhouse(f) if greenhouse else f.plots
 var basis=f.perspective.presentation_basis()
 var best=-1
 var score=INF
 for i in range(plots.size()):
  var bed:Dictionary=plots[i]
  if bed.stage!=3:continue
  var foot=Vector2(bed.position[0],bed.position[1])+f.SHOP_ORIGIN if greenhouse else bed.position
  var offset:Vector2=basis*(world-foot)
  if absf(offset.x)>27 or offset.y< -45 or offset.y>6:continue
  var gap=(offset+Vector2(0,18)).length_squared()
  if gap<score:best=i;score=gap
 return best

static func find(f) -> int:
 if f.location!="farm" or f.inside_house: return -1
 var desired:int=[0,1,3][clampi(f.selected_tool,0,2)]
 var best:=-1;var fallback:=-1;var best_distance:=115.0 if desired==3 else 78.0;var fallback_distance:=78.0
 for i in range(f.plots.size()):
  var distance:float=f.player.position.distance_to(f.plots[i].position)
  if distance<fallback_distance: fallback=i;fallback_distance=distance
  if int(f.plots[i].stage)==desired and distance<best_distance: best=i;best_distance=distance
 return best if best>=0 else fallback
