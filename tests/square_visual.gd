extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f = load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	root.size = Vector2i(1170,540)
	f.clock_minutes=800
	f.travel_to("town",f.town.G.project(f.town.G.rect(f.town.data.plaza).get_center()),false)
	f.camera.position_smoothing_enabled=false
	f.town.tick_ambient(0.1,800,false,f.shops,f.regions)
	await create_timer(0.6).timeout
	f.toast_time=0
	f.refresh_hud()
	f.camera.force_update_scroll()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/town-square-v2.png")
	f.open_noticeboard()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/noticeboard-v2.png")
	print("PASS: square visual capture")
	quit()
