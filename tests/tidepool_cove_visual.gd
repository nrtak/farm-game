extends SceneTree
func _initialize():call_deferred("run")
func run():
 var output=OS.get_cmdline_user_args()[0]
 root.size=Vector2i(1311,603)
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=780;f.day=1;f.season_scenery.update(f.day)
 f.travel_to("harbor",Vector2(-420,200),false);f.toast_time=0
 await create_timer(.7).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/tidepool-cove.png")
 f.perspective.set_process(false)
 var center=f.REGION_ORIGINS.harbor+Vector2(-470,-150)
 var view=preload("res://world/angled/TidepoolCove.gd").B.scaled(Vector2.ONE*.98)
 view.origin=Vector2(655,320)-view*center
 f.get_viewport().canvas_transform=view
 f.hud.hide();await create_timer(.3).timeout;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output+"/tidepool-overview.png")
 print("PASS: tidepool cove gameplay and overview captured");quit()
