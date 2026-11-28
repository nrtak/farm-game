extends SceneTree
var f
var output:String
func _initialize():call_deferred("run")
func capture(name:String,facing:Vector2=Vector2.DOWN):
 f.close_dialogue();f.toast_time=0;f.refresh_hud();f.message_label.hide();f.perspective.cancel_outdoor_pan()
 f.update_walk(0,false,facing)
 await create_timer(.35).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(output+"/"+name+".png")==OK)
 print("CAPTURE: "+name)
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://overhead_audit_capture_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.interior_progress.story={"intro":true};f.clock_minutes=780
 for node in root.find_children("*","",true,false):
  if node.get_script()==preload("res://Npc.gd") or node.get_script()==preload("res://AmbientPet.gd"):node.set_physics_process(false);node.set_process(false)
 root.size=Vector2i(1311,603);f.set_location(true,f.ROOM_ORIGIN+Vector2(620,570));await capture("home-utilities")
 f.interior_progress.home=2;f.interior.apply_upgrade(2);f.set_location(true,f.ROOM_ORIGIN+Vector2(1010,580))
 root.size=Vector2i(1024,768);await capture("expanded-home-tablet")
 root.size=Vector2i(852,393);await capture("expanded-home-phone")
 root.size=Vector2i(1311,603);await capture("expanded-home-wide")
 for room in ["School","Fishing Shop","Veterinarian"]:
  f.enter_shop(room,true);f.player.position=f.SHOP_ORIGIN+f.shops[room].safe_point(Vector2(550,610))
  await capture(room.to_lower().replace(" ","-"))
 f.interior_progress.greenhouse=true;f.enter_shop("Greenhouse",true);f.player.position=f.SHOP_ORIGIN+Vector2(280,232.5)
 await capture("greenhouse-refill",Vector2.LEFT)
 f.resources.state().water=0;f.refresh_hud();f.action_button.pressed.emit()
 await create_timer(.35).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(output+"/greenhouse-menu.png")==OK)
 print("CAPTURE: greenhouse-menu")
 f.enter_shop("Onsen Resort",true);f.player.position=f.SHOP_ORIGIN+Vector2(745,597.5)
 await capture("bath-approach")
 f.interior_progress.home=0;f.interior.apply_upgrade(0);f.set_location(true,f.ROOM_ORIGIN+Vector2(825,510))
 await capture("bed-front")
 print("PASS: actual package captures for expanded home, east furniture and greenhouse refill")
 quit()
