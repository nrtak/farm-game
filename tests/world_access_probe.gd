extends SceneTree
var f
func _initialize():call_deferred("run")
func run():
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://probe_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
 var findings=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]));var results=[]
 for record in findings:
  var pieces=record.components
  for i in range(1,pieces.size()):
   var piece=pieces[i];var b=piece.bounds;var r=Rect2(b[0],b[1],b[2],b[3]).grow(160)
   if record.label=="world":f.travel_to("farm",Vector2(1280,680),false)
   else:f.enter_shop(record.label,true)
   await physics_frame
   var width=ceili(r.size.x/16);var height=ceili(r.size.y/16);var points={};var closest=-1;var distance=INF;var wanted=Vector2(piece.sample[0],piece.sample[1])
   for y in range(height):
    for x in range(width):
     var p=r.position+Vector2(x*16+8,y*16+8)
     if not f.polish.clear_position(p):continue
     var id=y*width+x;points[id]=p
     if p.distance_squared_to(wanted)<distance:distance=p.distance_squared_to(wanted);closest=id
   var seen={};var queue=[closest];seen[closest]=true;var index=0;var escapes=false
   while index<queue.size():
    var id:int=queue[index];index+=1;var x=id%width;var y=id/width
    if x==0 or x==width-1 or y==0 or y==height-1:escapes=true
    for offset in [-1,1,-width,width]:
     var next=id+offset
     if absi(offset)==1 and absi(next%width-id%width)!=1:continue
     if not points.has(next) or seen.has(next):continue
     if not f.polish.segment_clear(points[id],points[next]):continue
     seen[next]=true;queue.append(next)
   var result={"area":piece.area,"local":piece.local,"fine_cells":queue.size(),"escapes_scan_pocket":escapes}
   results.append(result);print(JSON.stringify(result))
 var file=FileAccess.open(OS.get_cmdline_user_args()[1],FileAccess.WRITE);file.store_string(JSON.stringify(results,"  "));file.close()
 print("PASS: candidate pockets rechecked at 16-pixel spacing with physical body clearance")
 quit()
