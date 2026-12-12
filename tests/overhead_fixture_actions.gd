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
 var pool:Rect2=preload("res://FarmBuildings.gd").ONSEN_POOL
 var room=f.shops["Onsen Resort"]
 check(not room.is_walkable(pool.get_center()),"Filled bath is solid for walking")
 for point in [Vector2(pool.get_center().x,pool.end.y+34),Vector2(pool.end.x+35,pool.get_center().y)]:
  f.player.position=f.SHOP_ORIGIN+point
  check(room.is_walkable(point) and f.interaction_action()=="onsen_bath","Approach the same large bath from the promenade or side aisle")
 f.player.position=f.SHOP_ORIGIN+room.counter_point
 check(room.is_walkable(room.counter_point) and f.interaction_action()=="counter","Ticket counter has its own dry landing")
 f.player.position=f.SHOP_ORIGIN+Vector2(pool.get_center().x,pool.end.y+34)
 if f.interaction_action()=="onsen_bath":
  f.health=50;f.coins=100;var clock=f.clock_minutes;f.refresh_hud();f.action_button.pressed.emit()
  var choices=[];buttons(f.dialogue_panel,choices);var found=false
  for button in choices:
   if button.text.begins_with("Take a soak"):found=true;button.pressed.emit();break
  check(found and f.health==85 and f.coins==60 and f.clock_minutes==clock,"Actual bath button charges once, restores health and leaves indoor time frozen")
  for node in root.find_children("*","",true,false):
   if node.get_script()==preload("res://OnsenSequence.gd"):node.finish()
 f.close_dialogue();f.travel_to("farm",Vector2(1280,680),false);await process_frame;await process_frame
 for control in f.hud.get_children():
  if control.get_script()==preload("res://WorldMiniMap.gd"):check(control.is_visible_in_tree(),"Outdoor minimap returns when leaving the building")
 if failures.is_empty():print("PASS: visible TV/calendar, clear indoor display, usable bed front/side, aligned bath action and paid soak, outdoor minimap restored")
 quit(0 if failures.is_empty() else 1)
