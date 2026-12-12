extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false);f.choose_character("boy")
	f.interior_progress.story={"intro":true}
	var art=preload("res://InteriorArtwork.gd")
	var layouts=preload("res://TownInteriorLayout.gd")
	for kind in layouts.FURNITURE:
		assert(art.texture(kind).resource_path.ends_with("-v3.png"),"New artwork active: "+kind)
		f.enter_shop(kind,true)
		await physics_frame
		var room=f.shops[kind]
		for npc in room.residents: assert(room.is_walkable(npc.position),"Resident grounded: "+kind)
		for furnishing in room.solids: assert(not room.is_walkable(furnishing.get_center()),"Furniture solid: "+kind)
		# Side bays contain room-specific furniture. Verify the full central aisle
		# and a continuous player route from the entrance to the service counter.
		f.player.position=f.SHOP_ORIGIN+room.ENTRY
		f.polish.plan(f.SHOP_ORIGIN+room.counter_point)
		assert(not f.polish.path.is_empty(),"Route to service counter: "+kind)
		var previous:Vector2=f.player.position
		for waypoint:Vector2 in f.polish.path:
			assert(f.polish.segment_clear(previous,waypoint),"Route avoids furniture: "+kind)
			previous=waypoint
		assert(previous.distance_to(f.SHOP_ORIGIN+room.counter_point)<1,"Route reaches counter: "+kind)
		f.polish.path.clear()
		for x in [500,550,600]:
			for y in range(350,691,20): assert(f.polish.clear_position(f.SHOP_ORIGIN+Vector2(x,y)),"Clear aisle: "+kind)
		assert(not room.is_walkable(Vector2(350,740)),"South wall blocks walking: "+kind)
		assert(room.is_walkable(room.ENTRY),"Door corridor remains open: "+kind)
		f.player.position=f.SHOP_ORIGIN+room.counter_point
		assert(f.interaction_action()=="counter","Service reachable: "+kind)
	print("PASS: all ten revised town interiors use new artwork, solid furnishings, grounded residents and clear service aisles")
	quit()
