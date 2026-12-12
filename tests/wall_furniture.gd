extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
 for name in f.shops:
  if name=="Mine":continue
  var room=f.shops[name]
  for y in range(560 if name=="Onsen Resort" else 340,741,25):
   for x in [480,550,620]:assert(room.is_walkable(Vector2(x,y)),"Clear central aisle: "+name)
  if name not in ["Barn","Greenhouse","Onsen Resort"]:
   for rect in room.solids:
    if name in ["School","Restaurant","Café","Fishing Shop"] and rect.position.y>300:
     assert(rect.end.x<=450 or rect.position.x>=650,"Grouped furniture stays clear of the aisle: "+name)
    else:
     assert(rect.position.y<=185 or rect.position.x==125 or rect.end.x==975,"Furniture follows a wall: "+name)
   for i in range(room.solids.size()):
    for j in range(i+1,room.solids.size()):assert(not room.solids[i].intersects(room.solids[j]),"No overlapping furniture: "+name)
  var west=[]
  for rect in room.solids:
   if rect.get_center().x<360:west.append(rect)
  west.sort_custom(func(a,b):return a.position.y<b.position.y)
  for i in range(1,west.size()):
   assert(west[i].position.y-west[i-1].end.y>=40,"Separate west furniture: "+name)
 print("PASS: all furnished rooms retain a broad central aisle; perimeter furniture and collision footprints do not overlap")
 quit()
