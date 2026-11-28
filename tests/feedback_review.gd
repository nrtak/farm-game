extends SceneTree
func _initialize(): call_deferred("run")
func capture(f, name):
	f.toast_time = 0
	f.refresh_hud()
	f.camera.force_update_scroll()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+name+".png")
func run():
	var f = load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	f.camera.position_smoothing_enabled = false
	root.size = Vector2i(1170,540)
	f.town.tick_ambient(0.1,660,false,f.shops,f.regions)
	for area in ["farm","historic","harbor","town"]:
		f.travel_to(area, Vector2(900,850) if area == "farm" else (Vector2(1200,910) if area == "town" else Vector2(800,550)),false)
		await capture(f,"review-"+area)
	f.travel_to("historic", Vector2(600,550),false)
	f.start_conversation(f.regions.historic.npcs[0])
	await capture(f,"review-portrait")
	quit()
