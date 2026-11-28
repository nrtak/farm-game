extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(1311,603)
 var args=OS.get_cmdline_user_args()
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
 f.clock_minutes=780;f.day=1;f.season_scenery.update(1);f.interior_progress.story={"intro":true}
 for node in root.find_children("*","",true,false):
  if node.get_script()==preload("res://Npc.gd") or node.get_script()==preload("res://AmbientPet.gd"):
   node.set_physics_process(false);node.set_process(false)
 f.travel_to("mountain",Vector2(950,550),false);f.toast_time=0;f.perspective.cancel_outdoor_pan()
 f.update_walk(0,false,Vector2.DOWN)
 await create_timer(1).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(args[0])==OK)
 root.size=Vector2i(852,393);await process_frame;f.layout_ui()
 await create_timer(.4).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(args[0].replace(".png","-phone.png"))==OK)
 print("PASS: Highlands artwork captured in actual playable scene")
 quit()
