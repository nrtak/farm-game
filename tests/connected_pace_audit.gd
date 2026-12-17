extends SceneTree
var failures:Array[String]=[]
func _initialize():
 ProjectSettings.set_setting("application/config/use_custom_user_dir",true)
 ProjectSettings.set_setting("application/config/custom_user_dir_name","FarmAuditPace-"+str(Time.get_ticks_usec()))
 DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
 call_deferred("run")
func check(condition:bool,message:String):
 if not condition:failures.append(message);print("FAIL: "+message)
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
 f.window_focused=true;f.clock_minutes=780;Engine.max_fps=120
 var walk=-1.0;var run_speed=-1.0
 for area in preload("res://OutdoorContinuity.gd").AREAS:
  f.location=area
  for running in [false,true]:
   f.running=running
   var v:Vector2=f.perspective.movement_velocity(f.perspective.manual_direction(Vector2.RIGHT),f.movement_speed())
   var pace=(f.perspective.BASIS*v).length()
   print("PACE ",area," running=",running," projected=",pace)
   if area=="farm":
    if running:run_speed=pace
    else:walk=pace
   else:check(is_equal_approx(pace,run_speed if running else walk),"Walking/running pace changes at "+area+" boundary (running="+str(running)+")")
 for area in ["farm","town"]:
  f.travel_to(area,Vector2(1280,750) if area=="farm" else f.town.G.project(Vector2(1300,1000)),false)
  f.close_dialogue();f.window_focused=true;f.joystick.direction=Vector2.RIGHT*.95;f.polish.path.clear()
  f._physics_process(1.0/60.0)
  check(f.running,"Full joystick pressure must run in "+area)
  f.joystick.reset_stick()
 f.polish.path.clear();f.perspective._process(0)
 var ghost=InputEventMouseButton.new();ghost.button_index=MOUSE_BUTTON_LEFT;ghost.pressed=true;ghost.device=InputEvent.DEVICE_ID_EMULATION
 ghost.position=f.get_canvas_transform()*(f.player.position+Vector2(25,0))
 f.polish._unhandled_input(ghost)
 check(f.polish.path.is_empty(),"An emulated mouse click must not restart walking after touch release")
 f.polish.path.clear()
 var cancelled=InputEventScreenTouch.new();cancelled.pressed=true;cancelled.canceled=true;cancelled.index=99
 cancelled.position=f.joystick.global_position+f.joystick.size*.5
 f.joystick._input(cancelled)
 check(f.joystick.finger==-1 and f.joystick.direction==Vector2.ZERO,"An already-cancelled touch must not capture the joystick")
 var study
 for layer in f.perspective.layers:
  if layer.kind=="mountain":
   for child in layer.get_children():
    if child.get_script()==preload("res://world/overhead/PaintedHighlands.gd"):study=child
 check(study!=null and study.material in f.season_scenery.materials,"Painted Highlands shoreline must share the seasonal scenery treatment")
 for layer in f.perspective.layers:
  if layer.kind in ["home","room"]:continue
  for prop in layer.get_children():
   if prop is Sprite2D and prop.material==null:check(prop.use_parent_material,"Outdoor prop must follow its area's seasonal colors: "+layer.kind)
 check(f.town.visuals.use_parent_material,"Town artwork must inherit the town's seasonal colors")
 for prop in f.town.visuals.get_children():
  if prop is Sprite2D and prop.material==null:check(prop.use_parent_material,"Town prop must follow seasonal colors")
 var map=preload("res://WorldMiniMap.gd").new();map.farm=f
 var shapes=map.call("water_shapes","tea") if map.has_method("water_shapes") else f.regions.tea.water_polygons
 check(shapes.size()==1 and shapes[0]==f.regions.tea.pond_outline,"Tea pond must appear on the world map")
 map.free()
 root.size=Vector2i(852,393);await process_frame
 f.travel_to("mountain",Vector2(700,690),false);f.close_dialogue();f.refresh_hud()
 for frame in range(3):await process_frame
 check(f.message_label.get_line_count()<=f.message_label.max_lines_visible,"Highlands arrival message must fit the phone hint panel")
 preload("res://PlayerComfort.gd").set_pin(f,"Tea parcel → Naomi")
 for show_map in [false,true]:
  preload("res://PlayerComfort.gd").settings(f).show_minimap=show_map
  for frame in range(3):await process_frame
  check(f.quest_label.is_visible_in_tree() and f.quest_label.text=="Tea parcel → Naomi","Pinned request must remain visible after HUD updates")
  var pin_rect=f.quest_label.get_global_rect()
  check(not pin_rect.intersects(f.phone_ui.minimap.get_global_rect()),"Pinned request must not cover the minimap")
 f.open_backpack();await process_frame
 check(not f.quest_label.is_visible_in_tree(),"Pinned request must hide behind a menu")
 if failures.is_empty():print("PASS: consistent connected-world pace, town touch running, seasonal shoreline, mapped tea pond, readable phone arrival and persistent pinned request")
 quit(0 if failures.is_empty() else 1)
