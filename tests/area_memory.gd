extends SceneTree

const TOWN_ART = "res://world/overhead/entry-doors.png"
const FARM_ART = "res://world/overhead/farm-and-harbor.png"
const MACHINES = "res://world/painted/workshop-machines.png"
const FALLS = "res://world/angled/wide-waterfall-v1.png"
const TEA_HILLS = "res://world/angled/tea-hills-v2.png"
const TEA_TABLE = "res://world/angled/tea-production-v1.png"

func _initialize():
	call_deferred("run")

func run():
	root.size = Vector2i(874, 402)
	var farm = load("res://Main.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	farm.set_physics_process(false)
	farm.choose_character("boy")
	farm.close_dialogue()
	farm.interior_progress.story = {"intro":true}
	farm.clock_minutes = 780
	farm.coins = 470
	farm.plots[0].stage = 3
	var view = farm.perspective
	# Test resource ownership, independent of platform-specific memory counters.
	for trip in range(2):
		farm.travel_to("farm", Vector2(1240,1340), false)
		await process_frame
		await process_frame
		assert(ResourceLoader.has_cached(FARM_ART))
		assert(not ResourceLoader.has_cached(TOWN_ART))
		assert(not ResourceLoader.has_cached(MACHINES))
		for room in view.room_views.values():
			assert(room.get_child_count() == 0 and room.props.is_empty())

		farm.travel_to("town", farm.town.G.project(Vector2(1300,910)), false)
		await process_frame
		await process_frame
		assert(ResourceLoader.has_cached(TOWN_ART))
		assert(not ResourceLoader.has_cached(FARM_ART))

		farm.enter_shop("Blacksmith", true)
		await process_frame
		await process_frame
		assert(view.current_room.props.size() == 3)
		for layer in view.outdoor_layers:
			assert(not layer.has_meta(&"terrain_surfaces"), "An indoor visit releases outdoor terrain")
		assert(ResourceLoader.has_cached(MACHINES))
		assert(not ResourceLoader.has_cached(TOWN_ART))
		farm.enter_house()
		await process_frame
		await process_frame
		assert(not ResourceLoader.has_cached(MACHINES))
		assert(not view.current_room.props.is_empty())
		farm.leave_house()
		await process_frame
		await process_frame
		assert(view.current_room == null)
		assert(farm.coins == 470 and farm.plots[0].stage == 3)
	# The picker releases the other farmer. Only active visits need nature art.
	assert(not ResourceLoader.has_cached("res://assets/characters/walk-girl-v2.png"))
	assert(not ResourceLoader.has_cached("res://world/angled/harvest-tractor-v1.png"))
	assert(not ResourceLoader.has_cached("res://assets/nature-friends-v1.png"))
	farm.travel_to("mountain", Vector2(520,550), false)
	await process_frame
	await process_frame
	assert(ResourceLoader.has_cached("res://assets/nature-friends-v1.png"))
	assert(not ResourceLoader.has_cached("res://world/angled/village-expansion-v1.png"))
	assert(farm.interaction_action() != "onsen_bath")
	var mountain = view.outdoor_layers.filter(func(layer):return layer.kind == "mountain")[0]
	var bath = mountain.get_node("CedarBath")
	var resort = mountain.props.filter(func(p):return p.get_meta("overhead_building","") == "Onsen Resort")[0]
	var facade = resort.transform * resort.get_rect()
	assert(bath.position.y < facade.get_center().y and bath.z_index < resort.z_index)
	assert(bath.position.x < facade.position.x, "Bath remains visible to the west of the roof")
	assert(not farm.regions.mountain.is_walkable(bath.position))
	for x in range(520,1100,10):
		assert(farm.regions.mountain.is_walkable(Vector2(x,550)), "Front path stays open")
	# A neighboring district may be active even though its landmarks are off screen.
	for stop in [["historic",Vector2(965,430),FALLS],["tea",Vector2(448,220),TEA_TABLE],["tea",Vector2(1450,510),TEA_HILLS]]:
		farm.travel_to(stop[0],stop[1],false)
		await process_frame
		await process_frame
		assert(ResourceLoader.has_cached(stop[2]),"Nearby landmark loads before it is visible: "+stop[2])
		farm.travel_to("mountain",Vector2(940,410),false)
		await process_frame
		await process_frame
		for path in [FALLS,TEA_HILLS,TEA_TABLE]:
			assert(not ResourceLoader.has_cached(path),"Distant landmark released on the mountain: "+path)
	var fade = view.door_transition
	for calm in [false, true]:
		farm.travel_to("farm", Vector2(1485,210), false)
		farm.set_meta("calm_scenery", calm)
		view._process(0)
		fade._process(1)
		farm.player.position = Vector2(1485,120)
		farm.check_walk_exits()
		assert(farm.location == "town")
		assert(fade.shade.visible == (not calm))
		fade._process(1)
		assert(not fade.shade.visible and fade.old_frame == null)
	print("PASS: distant area and room art released on repeated trips, game state retained")
	quit()
