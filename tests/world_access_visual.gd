extends SceneTree
var f
var output
func _initialize():call_deferred("run")
func shot(name:String,center:Vector2,zoom:float):
 f.toast_time=0;f.close_dialogue();f.refresh_hud();f.message_label.hide();f.perspective.cancel_outdoor_pan();f.update_walk(0,false,Vector2.DOWN);f.perspective._process(0)
 f.perspective.set_process(false)
 var view=f.perspective.BASIS.scaled(Vector2.ONE*zoom);view.origin=f.get_viewport_rect().size*.5-view*(f.REGION_ORIGINS.harbor+center);root.canvas_transform=view
 await create_timer(.15).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(output+"/"+name+".png")==OK)
 print("CAPTURE: "+name);f.perspective.set_process(true)
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output);root.size=Vector2i(1311,740)
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://access_visual_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.interior_progress.story={"intro":true};f.clock_minutes=780
 f.travel_to("harbor",Vector2(-120,200),false);await shot("painted-cove",Vector2(-340,-90),1.25)
 f.player.position=f.REGION_ORIGINS.harbor+Vector2(180,290);await shot("wide-entrance",Vector2(100,190),1.65)
 print("PASS: actual painted cove and wider entrance captured");quit()
