extends SceneTree
func _initialize():call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
	var b=f.perspective.BASIS
	for area in ["farm","harbor","tea","mountain","historic","waterfall"]:
		var p=Vector2(800,750)
		if f.regions.has(area):p=f.regions[area].safe_point(p)
		f.travel_to(area,p,false);await process_frame;f.perspective._process(0)
		var screen=f.get_canvas_transform()*f.player.position
		var anchor=f.get_viewport_rect().size/2+Vector2(0,65)
		if area=="waterfall":
			# The old waterfall destination now lands beside the shrine's western bank.
			var scale_x=f.get_canvas_transform().x.length()
			var shift=f.perspective.outdoor_frame_offset(f.get_viewport_rect().size.x/scale_x)
			assert(shift>=0 and shift<=280,"West-bank framing stays within the outdoor camera limit")
			anchor.x-=shift*scale_x
		assert(screen.distance_to(anchor)<.1,"Camera tracks the player at "+area)
		for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,1).normalized(),Vector2(-1,1).normalized()]:
			assert((b*f.perspective.manual_direction(d)).normalized().dot(d)>.999,"Screen-aligned control")
			var velocity:Vector2=f.perspective.movement_velocity(f.perspective.manual_direction(d),200)
			assert(is_equal_approx((b*velocity).length(),100),"Equal projected walking speed in every direction")
			var slow:Vector2=f.perspective.movement_velocity(f.perspective.manual_direction(d*.4),200)
			assert(is_equal_approx((b*slow).length(),40),"Analog pressure still controls walking pace")
			assert((b*velocity).normalized().dot(d)>.999,"Velocity stays screen-aligned")
			var path_velocity:Vector2=f.perspective.movement_velocity(d,200)
			assert(is_equal_approx((b*path_velocity).length(),100),"Tap paths use the same projected pace")
		assert((b*f.farmer.transform).y.normalized().dot(Vector2.DOWN)>.999,"Upright farmer")
		assert(f.get_canvas_transform().affine_inverse()*screen==f.player.position or (f.get_canvas_transform().affine_inverse()*screen).distance_to(f.player.position)<.01)
	f.travel_to("town",f.town.arrival("farm"),false);await process_frame;f.perspective._process(0)
	assert(not f.camera.enabled and (b*f.perspective.manual_direction(Vector2.RIGHT)).normalized().dot(Vector2.RIGHT)>.999)
	var town_screen=f.get_canvas_transform()*f.player.position
	assert(town_screen.distance_to(f.get_viewport_rect().size/2+Vector2(0,65))<.1,"Town shares the regional camera anchor")
	f.running=false
	assert(is_equal_approx((b*f.perspective.movement_velocity(f.perspective.manual_direction(Vector2.RIGHT),f.movement_speed())).length(),100),"Town shares the connected outdoor walking pace")
	assert(f.perspective.movement_velocity(Vector2.ZERO,145)==Vector2.ZERO)
	for room in f.shops:
		f.enter_shop(room,true);await process_frame
		var count=0
		for layer in f.perspective.layers:
			if layer.active():count+=1
		assert(count==1,"Exactly one scene visible: "+room)
	print("PASS: world camera, screen controls, upright sprites, scene isolation and every interior");quit()
