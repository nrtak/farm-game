extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f = load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	assert(f.town.visitors.size() == 5 and f.town.pets.size() == 5)
	f.town.tick_ambient(0.1, 480, false, f.shops, f.regions)
	for step in range(1200):
		f.town.tick_ambient(0.1, 480, false, f.shops, f.regions)
		for npc in f.town.visitors: assert(npc.get_parent().is_walkable(npc.position),npc.first_name+" at "+str(npc.position))
		for pet in f.town.pets: assert(pet.get_parent().is_walkable(pet.position))
	for npc in f.town.visitors:
		f.start_conversation(npc)
		assert(f.dialogue_lines.size() >= 2)
		f.close_dialogue()
	for room in preload("res://InteriorPlan.gd").ROOMS:
		var staff=f.shops[room].residents
		if staff.size()>=2:
			assert(absf(staff[0].position.x-staff[1].position.x)>100,"Separate host and guest labels: "+room)
	f.town.tick_ambient(0.1, 800, true, f.shops, f.regions)
	for visitor in f.town.visitors:
		for other in visitor.get_parent().get_children():
			if other==visitor or other.get_script()!=preload("res://Npc.gd"):continue
			var separation=(visitor.position-other.position).abs()
			assert(separation.x>80 or separation.y>185,"Rain shelter crowding: "+visitor.first_name+" and "+other.first_name)
	for npc in f.town.visitors:
		assert(npc.get_parent() != f.town)
		assert(npc.get_parent().is_walkable(npc.position),npc.first_name+" at "+str(npc.position))
	f.clock_minutes=1320
	f.get_node("SchoolLife")._process(0)
	f.town.tick_ambient(0.1,1320,false,f.shops,f.regions)
	var guests=f.town.visitors.duplicate()
	for person in f.get_node("SchoolLife").people:
		if person.get_parent()==f.shops.Inn:guests.append(person)
	assert(guests.size()==7)
	for guest in guests:
		assert(guest.get_parent()==f.shops.Inn and f.shops.Inn.is_walkable(guest.position))
		for other in guests+f.shops.Inn.residents:
			if guest==other:continue
			var gap=(guest.position-other.position).abs()
			assert(gap.x>80 or gap.y>185,"Inn crowding: "+guest.first_name+" and "+other.first_name)
	f.town.tick_ambient(0.1, 480, false, f.shops, f.regions)
	assert(f.town.visitors[0].get_parent() == f.regions.mountain)
	assert(f.town.visitors[1].get_parent() == f.shops["Onsen Resort"])
	assert(f.town.visitors[2].get_parent() == f.regions.harbor)
	assert(f.town.pets[4].get_parent() == f.regions.tea)
	print("PASS: five visitors, five pets, safe paths, conversations, rain shelter and return")
	quit()
