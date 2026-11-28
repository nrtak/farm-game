extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var f = load("res://Main.tscn").instantiate()
 root.add_child(f)
 await process_frame
 f.set_physics_process(false)
 f.choose_character("boy")
 f.camera.position_smoothing_enabled = false
 root.size = Vector2i(1170,540)
 for area in ["farm","town"]:
  f.travel_to(area, Vector2(900,1100) if area == "farm" else Vector2(1200,1750), false)
  f.toast_time = 0
  f.refresh_hud()
  f.camera.force_update_scroll()
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/feedback-"+area+".png")
 quit()
