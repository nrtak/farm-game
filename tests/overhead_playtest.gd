extends SceneTree
func _initialize():call_deferred("run")
func touch(stick,direction:Vector2,pressed:bool):
 var event=InputEventScreenTouch.new();event.index=17;event.pressed=pressed
 event.position=root.get_stretch_transform()*(stick.global_position+stick.size/2+direction*38)
 Input.parse_input_event(event)
 # Deliver the synthetic touch before stepping physics, including on slow CI frames.
 Input.flush_buffered_events()
func run():
 root.size=Vector2i(852,393)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.window_focused=true;Engine.max_fps=120
 for area in ["farm","town"]:
  for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
   f.travel_to(area,f.town.G.project(Vector2(1300,1000)) if area=="town" else Vector2(1280,750),false)
   f.close_dialogue();await physics_frame;await process_frame
   var start=f.player.position
   touch(f.joystick,direction,true)
   for frame in range(16):await physics_frame
   touch(f.joystick,direction,false)
   await physics_frame;await physics_frame
   var motion=f.perspective.BASIS*(f.player.position-start)
   print("TOUCH ",area," ",direction," moved=",motion," focused=",f.window_focused," dialogue=",f.dialogue_open)
   if motion.length()<=4:print("FAIL: touch did not move");quit(1);return
   if motion.normalized().dot(direction)<=.98:
    print("DIRECTION MISMATCH ",area," requested=",direction," motion=",motion," from=",start," to=",f.player.position," finger=",f.joystick.finger," stick=",f.joystick.direction," paths=",f.polish.path)
    quit(1);return
   var stopped=f.player.position
   for frame in range(5):await physics_frame
   if f.player.position.distance_to(stopped)>=.1:
    print("RELEASE DRIFT from=",stopped," to=",f.player.position," finger=",f.joystick.finger," direction=",f.joystick.direction," path=",f.polish.path)
    print("FAIL: Releasing stick must stop movement");quit(1);return
 for title in ["Home","Barn"]:
  var door=f.farmhouse.DOOR_POSITION if title=="Home" else f.BARN_DOOR
  f.travel_to("farm",door+Vector2(0,95),false);f.close_dialogue();f.door_retry=0
  await physics_frame;await process_frame
  touch(f.joystick,Vector2.UP,true)
  for frame in range(120):
   await physics_frame
   assert(not f.inside_house and f.location!="shop","Manual approach waits for confirmation")
   if f.shown_entrance==title:break
  assert(f.action_button.visible and f.action_button.text=="Enter\n"+title)
  f.action_button.pressed.emit()
  touch(f.joystick,Vector2.UP,false)
  print("DOOR ",title," location=",f.location," inside=",f.inside_house," point=",f.player.position," dialogue=",f.dialogue_open)
  if not (f.inside_house if title=="Home" else f.location=="shop" and f.shop_name=="Barn"):
   print("FAIL: manual entry ",title);quit(1);return
  assert(f.joystick.finger==-1 and f.joystick.direction==Vector2.ZERO,"Entry releases held touch")
 var store:Dictionary
 for b in f.town.BUILDINGS:
  if b.name=="General Store":store=b
 f.travel_to("town",store.back+Vector2(0,70),false);f.close_dialogue();f.door_retry=0
 await physics_frame;await process_frame;f.perspective._process(0)
 var face=f.get_canvas_transform()*(f.TOWN_ORIGIN+store.door)-Vector2(0,25)
 var tap=InputEventScreenTouch.new();tap.index=18;tap.pressed=true;tap.position=root.get_stretch_transform()*face;Input.parse_input_event(tap)
 await physics_frame
 var release=tap.duplicate();release.pressed=false;Input.parse_input_event(release)
 for frame in range(180):
  await physics_frame
  if f.location=="shop":break
 if not (f.location=="shop" and f.shop_name=="General Store"):
  print("FAIL: store tap ",f.location," ",f.player.position," path=",f.polish.path," dialogue=",f.dialogue_open);quit(1);return
 print("PASS: real touch events move and stop in four directions at phone size, manual home/barn entry releases controls, and painted store-door tap reaches the correct interior")
 quit()
