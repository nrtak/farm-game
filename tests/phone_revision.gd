extends SceneTree
func _initialize():call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
	f.travel_to("tea",Vector2(270,675),false);await physics_frame
	for i in range(120):
		var previous:Vector2=f.player.position
		f.player.velocity=Vector2.LEFT*200
		f.player.move_and_slide();f.polish.constrain_motion(previous);f.check_walk_exits()
		if f.location=="mountain":break
	assert(f.location=="mountain","Walk west from tea arrival through exit")
	f.check_walk_exits();assert(f.location=="mountain","Return does not bounce back to tea")
	assert(not f.REGIONAL_ROOMS.has("Tea Processing Shed"))
	var door:Vector2=f.REGIONAL_ROOMS["Tea Farmhouse"][1]
	f.travel_to("tea",Vector2(1280,675),false);await physics_frame
	f.polish.plan(f.REGION_ORIGINS.tea+door)
	assert(not f.polish.path.is_empty(),"New tea frontage has a reachable entrance")
	f.travel_to("farm",f.SHIPPING_BOX+Vector2(0,50),false);await physics_frame
	assert(f.polish.clear_position(f.player.position),"Shipping approach clear")
	assert(f.interaction_action()=="shipping","Shipping remains usable beside fields")
	for plot in f.plots:assert(f.is_walkable(plot.position),"No utility blocks a crop bed")
	f.player.position=preload("res://FarmResources.gd").WELL
	assert(f.polish.clear_position(f.player.position),"Well approach clear")
	assert(f.resources.interaction()=="refill_water","Well refill remains reachable")
	for plot in f.plots:
		if plot.position.y!=900:continue
		f.player.position=plot.position
		assert(f.interaction_action() not in ["shipping","refill_water"],"First row stays usable")
	for base in [f.SHIPPING_BASE,f.resources.WELL_BASE]:
		assert(base.end.y<f.Yard.FIELD_EDGE and f.Yard.FIELD_EDGE-base.end.y<100)
	for step in range(11):
		var x=lerpf(f.farmhouse.DOOR_POSITION.x,1485,step*.1)
		assert(f.polish.clear_position(Vector2(x,610)),"Clear route out of Home")
		assert(f.polish.clear_position(Vector2(1485,lerpf(610,140,step*.1))),"Clear route to town")
	for point in [Vector2(1220,430),Vector2(230,430),Vector2(1800,300)]:
		assert(f.polish.clear_position(point),"No old yard obstacle")
	var tractor=f.get_node("FarmEquipmentVisual")
	assert(tractor.PARK.x>f.BARN_DOOR.x and f.polish.clear_position(tractor.PARK))
	assert(f.polish.segment_clear(tractor.PARK,tractor.DRIVE) and f.polish.segment_clear(tractor.DRIVE,tractor.TURN) and f.polish.segment_clear(tractor.TURN,tractor.FIELD_TURN),"Tractor clears pasture")
	for point in [f.Yard.HOME_BASE.get_center(),f.SHIPPING_BASE.get_center(),f.resources.WELL_BASE.get_center(),f.Yard.BARN_BASE.get_center(),preload("res://AnimalPasture.gd").FENCES[0].get_center()]:
		f.player.position=point
		f.save_game(false)
		f.load_game()
		assert(f.player.position==f.yard_arrival(point) and f.polish.clear_position(f.player.position),"Old yard save recovers at the new approach")
	print("PASS: continuous tea exit, no return bounce, tea shop access and farm utility/crop clearance")
	f.queue_free();await process_frame;quit()
