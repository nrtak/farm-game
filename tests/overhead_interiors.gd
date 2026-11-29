extends SceneTree
func _initialize():call_deferred("run")
func touch(stick,direction:Vector2,pressed:bool):
 var event=InputEventScreenTouch.new();event.index=17;event.pressed=pressed
 event.position=root.get_stretch_transform()*(stick.global_position+stick.size/2+direction*38)
 Input.parse_input_event(event)
 # Deliver the synthetic touch before stepping physics, including on slow CI frames.
 Input.flush_buffered_events()
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
 var b=f.perspective.INDOOR_BASIS
 assert(b.x.y==0 and b.y.x==0,"Interior floors have straight north-up rows and columns")
 for size in [Vector2i(1311,603),Vector2i(852,393)]:
  root.size=size;await process_frame
  for room in ["Home"]+f.shops.keys():
   if room=="Home":f.enter_house()
   else:f.enter_shop(room,true)
   await process_frame;f.perspective._process(0)
   assert(f.perspective.presentation_basis()==b,"Interiors use the wider north-up camera")
   var origin=f.ROOM_ORIGIN if room=="Home" else f.SHOP_ORIGIN
   var floor_rect=f.interior.FLOOR if room=="Home" else Rect2(110,170,880,620)
   var view=f.get_canvas_transform()
   var viewport_size=f.get_viewport_rect().size
   for corner in [floor_rect.position,Vector2(floor_rect.end.x,floor_rect.position.y),floor_rect.end,Vector2(floor_rect.position.x,floor_rect.end.y)]:
    assert(Rect2(Vector2.ZERO,viewport_size).has_point(view*(origin+corner)),"Whole room floor visible on both review sizes: "+room)
   var exit_point=f.interior.EXIT if room=="Home" else Vector2(550,780)
   assert(Rect2(Vector2.ZERO,viewport_size).grow(-8).has_point(view*(origin+exit_point)),"South exit remains visible: "+room)
   for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
    var velocity=f.perspective.movement_velocity(f.perspective.manual_direction(direction),200)
    assert((b*velocity).normalized().dot(direction)>.999,"Interior controls follow screen direction")
   var farmer=f.farmer.get_global_transform_with_canvas()
   assert(absf(farmer.x.y)<.01 and absf(farmer.y.x)<.01,"Character remains upright in every interior")
   for layer in f.perspective.layers:
    if not layer.active():continue
    for prop in layer.props:
     var bounds=prop.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,prop.texture.get_size())
     assert(bounds.position.y>=0,"Furniture tops remain on screen: "+room)
   var host=f.interior if room=="Home" else f.shops[room]
   for x in range(int(floor_rect.position.x)+20,int(floor_rect.end.x)-20,40):
    var point=Vector2(x,floor_rect.position.y+20)
    if not host.is_walkable(point):continue
    f.player.position=origin+point;f.perspective._process(0)
    var actor_bounds=f.farmer.get_global_transform_with_canvas()*f.farmer.get_rect()
    assert(actor_bounds.position.y>=8 and actor_bounds.end.y<=viewport_size.y,"Full farmer remains visible near north wall: "+room)
 f.enter_shop("Police Box",true);f.close_dialogue();f.window_focused=true;f.clock_minutes=780;Engine.max_fps=120
 f.set_physics_process(true)
 for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
  f.player.position=f.SHOP_ORIGIN+Vector2(550,530);f.polish.path.clear();f.joystick.reset_stick()
  await physics_frame;await process_frame
  var start=f.player.position;touch(f.joystick,direction,true)
  for frame in range(16):await physics_frame
  touch(f.joystick,direction,false);await physics_frame;await physics_frame
  var motion=b*(f.player.position-start)
  assert(motion.length()>4 and motion.normalized().dot(direction)>.98,"Real touch moves in the requested overhead direction")
  assert(f.joystick.finger==-1 and f.joystick.direction==Vector2.ZERO,"Finger lift cleared indoor joystick")
  var stopped=f.player.position
  for frame in range(5):await physics_frame
  assert(f.player.position.distance_to(stopped)<.1,"Interior touch release stops the farmer: %s to %s, velocity %s, path %s" % [stopped,f.player.position,f.player.velocity,f.polish.path])
 for room in ["Police Box","Home"]:
  if room=="Home":f.enter_house()
  else:f.enter_shop(room,true)
  f.close_dialogue();f.door_retry=0;await physics_frame;await process_frame
  touch(f.joystick,Vector2.DOWN,true)
  for frame in range(120):
   await physics_frame
   if f.location!="shop" and not f.inside_house:break
  touch(f.joystick,Vector2.DOWN,false)
  assert(f.location!="shop" and not f.inside_house,"Real touch reaches the visible south exit: "+room)
 print("PASS: north-up home and all 27 interiors, complete floors and furniture tops/exit visible at desktop/phone sizes, upright farmer, real touch movement/release and south-door exits")
 quit()
