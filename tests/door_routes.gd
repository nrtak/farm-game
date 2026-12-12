extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false);f.choose_character("boy")
	f.interior_progress.story={"intro":true}
	f.travel_to("town",Vector2(1200,950),false)
	await physics_frame
	for building in f.town.BUILDINGS:
		var target:Vector2=f.TOWN_ORIGIN+building.door
		f.polish.plan(target)
		assert(not f.polish.path.is_empty(),"Town route to "+building.name)
		assert(f.polish.path[-1].distance_to(target)<45,"Door proximity: "+building.name)
		var previous:Vector2=f.player.position
		for point in f.polish.path:
			for sample in range(9):
				if not f.polish.clear_position(previous.lerp(point,sample/8.0)):print("BAD SEGMENT ",previous-f.TOWN_ORIGIN," -> ",point-f.TOWN_ORIGIN)
				assert(f.polish.clear_position(previous.lerp(point,sample/8.0)),"Route segment body clearance: "+building.name)
			previous=point
	for room in preload("res://InteriorArtwork.gd").ROOMS:
		f.enter_shop(room,true)
		await physics_frame
		# The bath ticket counter moved to the dry aisle beside the enlarged pool.
		for destination in [f.shops[room].counter_point,f.shops[room].ENTRY]:
			var goal:Vector2=f.SHOP_ORIGIN+destination
			assert(f.polish.clear_position(goal),"Dry destination: "+room)
			f.polish.plan(goal)
			assert(not f.polish.path.is_empty(),"Interior route to "+str(destination)+": "+room)
			var previous:Vector2=f.player.position
			for point in f.polish.path:
				assert(f.polish.clear_position(point) and f.polish.segment_clear(previous,point),"Interior body clearance: "+room)
				previous=point
			assert(previous.distance_to(goal)<5,"Interior route reaches "+str(destination)+": "+room)
			f.player.position=previous
			f.polish.path.clear()
	print("PASS: every town doorway and detailed interior counter/exit has a body-clear walking route")
	quit()
