extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	assert(f.plots.size()==112,"Entire main field has planting beds")
	for y in range(900,1461,80):
		for x in range(810,2111,100):
			var found:=false
			for plot in f.plots:
				if plot.position==Vector2(x,y): found=true
			assert(found,"Visible soil bed exists")
			assert(f.is_walkable(Vector2(x,y)),"Soil bed can be reached")
	assert(not f.interior.is_walkable(Vector2(650,210)),"House wall is blocked")
	assert(f.interior.is_walkable(f.interior.ENTRY),"House entry remains open")
	var basis=f.perspective.BASIS
	for raw in [Vector2(360,300),Vector2(1300,910),Vector2(1700,1300)]:
		assert((basis*f.town.G.project(raw)+f.town.G.ORIGIN).distance_to(preload("res://world/town/TownDisplayGeometry.gd").project(raw))<.01,"Town preserves rendered artwork proportions in shared coordinates")
	for npc in f.regions.tea.npcs:
		assert(f.regions.tea.is_walkable(npc.position),"Tea residents stand on ground")
	for name in preload("res://InteriorPlan.gd").ROOMS:
		var room=f.shops[name]
		assert(room.is_walkable(room.ENTRY),"Room exit is open")
		for npc in room.residents: assert(room.is_walkable(npc.position),"Interior resident stands on floor")
	assert(preload("res://Cast.gd").HOMES.Jiro.distance_to(preload("res://Cast.gd").HOMES.Yuta)>200,"Firefighters have separate posts")
	var pasture=preload("res://AnimalPasture.gd")
	f.interior_progress.greenhouse=true
	f.interior_progress.story={"intro":true}
	f.close_dialogue()
	f.travel_to("farm",f.Yard.HOME_DOOR+Vector2(0,110),false)
	await physics_frame
	assert(f.polish.segment_clear(f.player.position,Vector2(1485,660)))
	assert(f.polish.segment_clear(Vector2(1485,660),f.FARM_EXIT))
	assert(f.polish.segment_clear(f.BARN_DOOR,pasture.GATE+Vector2(0,150)))
	assert(f.polish.segment_clear(pasture.FIELD_GATE-Vector2(155,0),pasture.FIELD_GATE+Vector2(155,0)))
	assert(f.polish.segment_clear(Vector2(2200,570),Vector2(2200,1740)))
	assert(f.polish.segment_clear(Vector2(2200,1740),Vector2(2820,1740)))
	for fence in pasture.FENCES:
		assert(not f.is_walkable(fence.get_center()) and f.polish.blocked(fence.get_center()))
	for i in range(8):
		var place=pasture.point(i)
		assert(pasture.BOUNDS.grow(-60).has_point(place) and f.polish.clear_position(place))
		f.polish.plan(place)
		assert(not f.polish.path.is_empty() and f.polish.path[-1].distance_to(place)<45,"Every animal has a tap route from Home")
	for level in range(4):
		preload("res://FarmPlots.gd").fill(f,level)
		assert(f.plots.size()==112+level*3)
		for bed in f.plots:
			assert(f.polish.clear_position(bed.position) and bed.position.x+100<pasture.BOUNDS.position.x)
	# Former east-column slots must retain their contents through a save,
	# including when a player has unlocked the nine restoration beds.
	f.interior_progress.restoration=3
	var plots=preload("res://FarmPlots.gd")
	var previous=plots.positions_for(3,true)
	var moved=0
	for i in previous.size():
		if previous[i].x>2420:
			f.plots[i].stage=3
			f.plots[i].crop="Potato"
			moved+=1
	assert(moved==14)
	f.save_game(false)
	f.load_game()
	assert(f.plots.size()==121)
	for i in previous.size():
		if previous[i].x>2420:
			assert(f.plots[i].position.y==1460 and f.plots[i].stage==3 and f.plots[i].crop=="Potato","Relocated crops retain their save slots")
	print("PASS: saved beds, both pasture gates, 8 animal paths, all land expansions, complete soil grid, house walls, town proportions, grounded tea residents and distinct interior floor plans")
	quit()
