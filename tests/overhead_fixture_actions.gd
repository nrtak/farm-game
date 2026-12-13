extends SceneTree
var failures:Array[String]=[]
func _initialize():
 ProjectSettings.set_setting("application/config/use_custom_user_dir",true)
 ProjectSettings.set_setting("application/config/custom_user_dir_name","FarmFixtureAudit-"+str(Time.get_ticks_usec()))
 DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
 call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures.append(message);print("FAIL: "+message)
func buttons(node,result:Array):
 if node is Button:result.append(node)
 for child in node.get_children():buttons(child,result)
func run():
 root.size=Vector2i(1170,540)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.set_location(true,f.ROOM_ORIGIN+f.interior.BED_APPROACH);f.close_dialogue();await process_frame;await process_frame
 var utilities={0:false,1:false}
 for layer in f.perspective.layers:
  if layer.kind!="home":continue
  for prop in layer.props:
   if prop.get_meta("painted_art")=="interior-overhead-utilities":utilities[prop.get_meta("art_index")]=true
 check(utilities[0] and utilities[1],"Weather TV and calendar use identifiable artwork at their live interaction points")
 for control in f.hud.get_children():
  if control.get_script()==preload("res://WorldMiniMap.gd"):check(not control.is_visible_in_tree(),"Outdoor minimap does not hide interior furniture")
 f.player.position=f.ROOM_ORIGIN+preload("res://HomeWeather.gd").APPROACH
 check(f.interaction_action()=="weather_tv","Visible TV opens weather")
 f.interact();check(f.dialogue_open,"Weather interaction still works");f.close_dialogue()
 f.player.position=f.ROOM_ORIGIN+f.interior.CALENDAR_APPROACH
 check(f.interaction_action()=="calendar","Visible calendar opens calendar")
 f.interact();check(f.dialogue_open,"Calendar interaction still works");f.close_dialogue()
 for point in [f.interior.BED_APPROACH,Vector2(f.interior.BED.get_center().x,f.interior.BED.end.y+55)]:
  f.player.position=f.ROOM_ORIGIN+point
  check(f.interior.is_walkable(point) and f.interaction_action()=="sleep","Bed is usable from its visible side and front")
 f.player.position=f.ROOM_ORIGIN+Vector2(500,650);check(f.interaction_action()!="sleep","Bed prompt stays local to the bed")
 f.enter_shop("Onsen Resort",true);f.close_dialogue();await physics_frame
 var room=f.shops["Onsen Resort"]
 var buildings=preload("res://FarmBuildings.gd")
 check(not room.is_walkable(buildings.ONSEN_GARDEN.get_center()),"Garden is reserved for ticketed visits")
 for point in [buildings.ONSEN_GATE,Vector2(530,568)]:
  f.player.position=f.SHOP_ORIGIN+point
  check(room.is_walkable(point) and f.interaction_action()=="onsen_bath","Buy a ticket from the walkway")
 f.player.position=f.SHOP_ORIGIN+room.counter_point
 check(room.is_walkable(room.counter_point) and f.interaction_action()=="counter","Ticket counter has its own dry landing")
 f.player.position=f.SHOP_ORIGIN+buildings.ONSEN_GATE
 if f.interaction_action()=="onsen_bath":
  f.health=50;f.coins=100;var clock=f.clock_minutes;f.refresh_hud();f.action_button.pressed.emit()
  var choices=[];buttons(f.dialogue_panel,choices);var found=false
  for button in choices:
   if button.text.begins_with("Take a soak"):found=true;button.pressed.emit();break
  check(found and f.health==85 and f.coins==60 and f.clock_minutes==clock,"Actual bath button charges once, restores health and leaves indoor time frozen")
  var visit=f.onsen_sequence
  check(is_instance_valid(visit),"Paying starts the outdoor bath visit")
  if is_instance_valid(visit):
   visit.set_process(false)
   f.take_onsen()
   check(f.coins==60 and f.onsen_sequence==visit,"A second tap cannot charge again")
   visit.elapsed=visit.WALK_TIME*.55;visit.pose()
   check(visit.actor.position.y<f.player.position.y and not f.farmer.visible,"Walk out on the deck")
   visit.elapsed=visit.WALK_TIME+visit.JUMP_TIME*.5;visit.pose()
   check(visit.lift>0 and visit.immersion==0,"Jump into the spring")
   visit.elapsed=visit.IN_TIME+1.0;visit.pose()
   check(visit.immersion==1 and visit.actor.position.distance_to(f.SHOP_ORIGIN+visit.GARDEN.BATH)<5,"Soak in the cedar bath")
   visit.elapsed=visit.OUT_TIME+visit.JUMP_TIME*.5;visit.pose()
   check(visit.lift>0 and visit.immersion==0,"Jump back to the walkway")
   visit.finish()
   check(f.onsen_sequence==null and f.hud.visible and f.farmer.visible and not f.paused_by_player and f.player.position==f.SHOP_ORIGIN+buildings.ONSEN_GATE,"Return control safely on the dry landing")
 f.close_dialogue();f.travel_to("farm",Vector2(1280,680),false);await process_frame;await process_frame
 var phone=f.phone_ui
 if phone.thumb_layout:
  check(phone.route_tab.is_visible_in_tree() and not phone.minimap.visible,"Map shortcut returns on leaving the building")
  preload("res://PlayerComfort.gd").settings(f).show_minimap=true
  await process_frame;await process_frame
  check(not phone.route_tab.visible,"Pinned map replaces the shortcut when there is room")
 check(phone.minimap.is_visible_in_tree(),"Outdoor minimap returns when leaving the building")
 if failures.is_empty():print("PASS: visible TV/calendar, clear indoor display, usable bed front/side, aligned bath action and paid soak, outdoor minimap restored")
 quit(0 if failures.is_empty() else 1)
