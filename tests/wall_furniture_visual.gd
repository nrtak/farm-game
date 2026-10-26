extends SceneTree
var f
var output:String
func _initialize():call_deferred("run")
func shot(name:String):
 f.toast_time=0;f.refresh_hud();await create_timer(.25).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/"+name+".png")
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output);root.size=Vector2i(1311,603)
 f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.interior_progress.story={"intro":true}
 f.set_location(true,f.ROOM_ORIGIN+Vector2(500,580));await shot("Home")
 for room in f.shops:
  if room in ["Mine","Mountain Carpentry"]:continue
  f.enter_shop(room,true);f.close_dialogue();f.player.position=f.SHOP_ORIGIN+Vector2(550,580);await shot(room)
 print("PASS: interior wall alignment screenshots captured");quit()
