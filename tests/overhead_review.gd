extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(1311,603)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 var b=f.perspective.BASIS
 assert(b.x.y==0 and b.y.x==0,"Outdoor streets use north-up axes")
 var rules=preload("res://DoorEntry.gd")
 for door in rules.doors(f):
  var out:Vector2=door.out
  f.polish.path.clear();f.player.position=door.point+out*30+out.orthogonal()*38
  f.player.velocity=-out*100
  f.update_walk(0,true,-out)
  assert(not rules.wants(f,door),"Walking alone cannot open the door: "+door.name)
  assert(rules.offered(f)==door.name,"Named entrance across the landing: "+door.name)
  f.polish.path.assign([door.point])
  assert(rules.wants(f,door),"Tapped door accepts an off-center approach: "+door.name)
  f.polish.path.clear()
  for v in [Vector2.ZERO,out*100,out.orthogonal()*100]:
   f.player.velocity=v;assert(not rules.wants(f,door),"No idle or pass-by entry: "+door.name)
  var tap=door.point+b.affine_inverse()*Vector2(30,-30)
  assert(rules.tap_target(f,tap)==door.point,"Visible door face is tappable: "+door.name)
 for size in [Vector2i(1311,603),Vector2i(852,393)]:
  root.size=size;await process_frame
  f.travel_to("town",f.town.G.project(Vector2(1300,1000)),false);f.perspective._process(0)
  var viewport_size=f.get_viewport_rect().size
  var scale=clampf(viewport_size.y/603.0,.6,1.65)
  var foot=f.get_canvas_transform()*f.player.position
  assert(foot.distance_to(viewport_size/2+Vector2(0,65))<.1,"Camera stays on character at phone size")
  for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,1).normalized()]:
   assert((b*f.perspective.manual_direction(d)).normalized().dot(d)>.999,"Screen-aligned controls")
  for sprite in f.town.visuals.building_sprites:
   var visual_foot=sprite.get_global_transform_with_canvas()*Vector2(sprite.texture.get_width()*.5,sprite.texture.get_height())
   var target=f.get_canvas_transform()*(f.TOWN_ORIGIN+f.town.BUILDINGS[f.town.visuals.building_sprites.find(sprite)].door)
   assert(visual_foot.distance_to(target)<.1,"Painted threshold equals live entry")
 f.enter_house();await process_frame;f.perspective._process(0)
 assert(f.perspective.presentation_basis()==f.perspective.INDOOR_BASIS,"Indoor view uses the same north-up overhead axes")
 for d in [Vector2.RIGHT,Vector2.DOWN]:
  assert((f.perspective.presentation_basis()*f.perspective.manual_direction(d)).normalized().dot(d)>.999,"Indoor controls stay screen-aligned")
 f.close_dialogue();f.travel_to("farm",Vector2(1300,750),false)
 assert(f.BARN_DOOR.x>f.SHIPPING_BASE.end.x and f.polish.segment_clear(Vector2(1485,550),f.BARN_DOOR+Vector2(0,80)),"East barn has a clear lane from town")
 assert(f.polish.clear_position(f.BARN_DOOR+Vector2(0,40)),"Barn landing is body-clear")
 assert(f.polish.clear_position(f.farmhouse.DOOR_POSITION+Vector2(0,40)),"Home landing is body-clear")
 var yard=preload("res://AnimalPasture.gd")
 assert(yard.GATE.distance_to(f.BARN_DOOR)<200,"Pasture gate follows the relocated barn")
 assert(f.polish.clear_position(f.resources.WELL),"Well approach remains clear")
 assert(f.is_walkable(Vector2(1220,430)),"Former utility footprint has no invisible obstacle")
 f.joystick.finger=3;f.joystick.direction=Vector2.RIGHT
 f.joystick._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
 assert(f.joystick.direction==Vector2.ZERO and f.joystick.finger==-1,"No held control after focus loss")
 print("PASS: overhead camera and phone scaling, broad intentional entrances, visible thresholds aligned to live doors, screen-aligned indoor/outdoor controls, east barn and joystick release")
 quit()
