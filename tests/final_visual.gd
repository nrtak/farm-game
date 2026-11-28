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
	f.health = 100
	f.clock_minutes = 800
	f.coins = 1500
	f.harvests = 15
	for service in f.shops:
		if service == "Mine": continue
		f.enter_shop(service,true)
		await capture(f,"final-"+service.replace(" ","-"))
	f.interior.apply_upgrade(2)
	f.interior_progress.home = 2
	f.enter_house()
	f.player.position = f.ROOM_ORIGIN+Vector2(1010,450)
	await capture(f,"final-kitchen")
	f.interior_progress.home = 0
	f.interior_progress.home = 0
	f.interior_progress.home = 0
	f.InteriorLife.open_carpentry(f)
	f.InteriorLife.preview_upgrade(f,"home")
	await capture(f,"final-expansion-preview")
	f.close_dialogue()
	f.travel_to("farm",Vector2(450,1120),false)
	f.interior_progress.story = {}
	f.player.velocity = Vector2.ZERO
	f.Stewardship.check_visit(f)
	await capture(f,"final-mayor-visit")
	quit()
