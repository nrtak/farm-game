extends SceneTree
var f
const STEP=40
func _initialize():call_deferred("run")
func scan(bounds:Rect2,label:String):
 var width=ceili(bounds.size.x/STEP);var height=ceili(bounds.size.y/STEP);var cells={};var components=[]
 for y in range(height):
  for x in range(width):
   var point=bounds.position+Vector2(x*STEP+STEP*.5,y*STEP+STEP*.5)
   if f.polish.clear_position(point):cells[y*width+x]=point
 var seen={}
 for id in cells:
  if seen.has(id):continue
  var queue=[id];seen[id]=true;var index=0;var rect=Rect2(cells[id],Vector2.ZERO)
  while index<queue.size():
   var at:int=queue[index];index+=1;rect=rect.expand(cells[at])
   for offset in [-1,1,-width,width]:
    var next=at+offset
    if absi(offset)==1 and absi(next%width-at%width)!=1:continue
    if not cells.has(next) or seen.has(next):continue
    if not f.polish.segment_clear(cells[at],cells[next]):continue
    seen[next]=true;queue.append(next)
  if queue.size()>=1:
   var sample:Vector2=cells[id]
   var area=preload("res://OutdoorContinuity.gd").area_at(f,sample) if label=="world" else label
   var origin=preload("res://OutdoorContinuity.gd").origin_for(f,area) if label=="world" and not area.is_empty() else f.polish.area_origin()
   components.append({"cells":queue.size(),"sample":[sample.x,sample.y],"area":area,"local":[sample.x-origin.x,sample.y-origin.y],"bounds":[rect.position.x,rect.position.y,rect.size.x,rect.size.y]})
 components.sort_custom(func(a,b):return a.cells>b.cells)
 return {"label":label,"walkable_samples":cells.size(),"components":components}
func run():
 var args=OS.get_cmdline_user_args()
 var output=args[0] if args.size()>0 and not args[0].begins_with("--") else "user://connectivity.json"
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://world_access_scan_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.travel_to("farm",Vector2(1280,680),false);await physics_frame
 var continuity=preload("res://OutdoorContinuity.gd")
 var bounds=Rect2(f.player.position,Vector2.ZERO)
 for area in continuity.AREAS:
  for vertex in continuity.footprint(f,area):bounds=bounds.expand(vertex)
 var results=[scan(bounds.grow(STEP),"world")]
 print("WORLD COMPONENTS: "+JSON.stringify(results[0]))
 for room in f.shops:
  f.enter_shop(room,true);await physics_frame
  var result=scan(Rect2(f.SHOP_ORIGIN+Vector2(125,185),Vector2(850,590)),room)
  results.append(result)
  if result.components.size()>1:print("ROOM COMPONENTS: "+JSON.stringify(result))
 f.enter_house();await physics_frame
 results.append(scan(Rect2(f.ROOM_ORIGIN+f.interior.FLOOR.position,f.interior.FLOOR.size),"Home"))
 var file=FileAccess.open(output,FileAccess.WRITE);file.store_string(JSON.stringify(results,"  "));file.close()
 var isolated=[]
 for result in results:
  if result.components.size()!=1:isolated.append(result.label)
 if not isolated.is_empty():
  push_error("Disconnected walking areas in: "+", ".join(isolated))
  quit(1)
  return
 print("PASS: full joined-world body-clear connectivity scan, every shop and the farmhouse completed")
 quit()
