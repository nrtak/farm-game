extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var f = load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	f.town.tick_ambient(0.1,480,false,f.shops,f.regions)
	for pet in f.town.pets: print(pet.kind," ",pet.position," ",pet.get_parent().name," ",pet.get_parent().is_walkable(pet.position))
	for npc in f.town.visitors: print(npc.first_name," ",npc.position," ",npc.get_parent().is_walkable(npc.position))
	quit()
