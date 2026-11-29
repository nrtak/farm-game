extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var farm = load("res://Main.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	farm.choose_character("boy")
	farm.interior_progress.story = {"intro":true}
	farm.close_dialogue()
	farm.window_focused = true
	var stick = farm.joystick
	for sample in [[.72,false],[.80,true],[.72,true],[.63,false],[.72,false]]:
		stick.update_knob(stick.size/2 + Vector2.RIGHT*(stick.stick_radius-12)*sample[0]/stick.sensitivity)
		assert(stick.wants_run == sample[1], "Steady thumb movement preserves pace")
	stick.reset_stick()
	assert(stick.direction == Vector2.ZERO and not stick.wants_run)
	farm.enter_shop("Police Box",true)
	farm.close_dialogue()
	var room = farm.shops["Police Box"]
	var start = farm.SHOP_ORIGIN + Vector2(550,640)
	var goal = farm.SHOP_ORIGIN + Vector2(550,440)
	for scenario in ["brief","detour","closed"]:
		farm.player.position = start
		await physics_frame
		farm.polish.plan(goal)
		assert(not farm.polish.path.is_empty(), "Start with a clear planned walk")
		var width = 28 if scenario=="detour" else 600
		room.obstacle(Rect2(550-width/2,570,width,12))
		var obstacle = room.get_child(-1)
		var paused_frames = 0
		for frame in range(240):
			await physics_frame
			if farm.polish.stalled_time > 0:
				paused_frames += 1
			if scenario=="brief" and paused_frames==6 and is_instance_valid(obstacle):
				obstacle.queue_free()
			if farm.polish.path.is_empty():break
		assert(paused_frames>0, "Route actually met the obstacle: "+scenario)
		assert(farm.polish.path.is_empty(), "Route eventually resolves: "+scenario)
		if scenario=="closed":
			assert(farm.player.position.y>goal.y+90, "A closed route stops before the barrier")
		else:
			assert(farm.player.position.distance_to(goal)<9, "Reach the original destination: "+scenario)
		if is_instance_valid(obstacle):obstacle.queue_free()
		await physics_frame
	print("PASS: joystick pace and release, short obstruction recovery, physical detour and bounded blocked-route stop")
	quit()
