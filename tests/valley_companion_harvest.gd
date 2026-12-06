extends SceneTree
var failures=[]
func check(ok:bool,message:String):
	if not ok:failures.append(message);push_error(message)
func _initialize():call_deferred("run")
func photo(name_:String):
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--photos="):
			await create_timer(.8).timeout
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--photos=")+"/"+name_+".png")
func run():
	var v=preload("res://world/river_valley/RiverValley.tscn").instantiate()
	root.add_child(v)
	await process_frame
	v.set_physics_process(false)
	var ranch:Vector2=v.facades["Ranch"]
	v.actor.position=ranch+Vector2(-16,7)
	v.pointer_target(ranch+Vector2(16,7))
	for frame in range(100):v._physics_process(1.0/60)
	check(not v.visitor_layer.visible,"Walking past the Ranch must stay outdoors")
	v.pointer_target(v.facade_rects["Ranch"].get_center())
	for frame in range(120):
		v._physics_process(1.0/60)
		if v.visitor_layer.visible:break
	check(v.visitor_layer.visible and v.game.shop_name=="Ranch","A tap from the side must walk up and enter the Ranch")
	var f=v.game
	f.set_physics_process(false)
	f.day=7
	f.clock_minutes=750
	f.interior_progress.erase("dog")
	preload("res://FarmDog.gd").adopt(f,"Sora")
	f.close_dialogue()
	var bed:Dictionary=f.plots[0]
	bed.crop="Turnip";bed.stage=3
	f.plots[1].crop="Turnip";f.plots[1].stage=3
	f.health=100;f.produce["Turnip"]=0
	f.set_location(false,f.farmhouse.DOOR_POSITION+Vector2(0,100))
	v.leave_place()
	v.actor.position=v.start_point
	v.update_camera();v.refresh()
	check(v.companion.visible and v.walkable(v.companion.position),"Adopted puppy missing beside farmhouse")
	await photo("farm-puppy")
	v.actor.position=v.companion.position+Vector2.DOWN*3
	v.refresh()
	check(v.action.text=="Dog care","Approaching the puppy offers care instead of house entry")
	v.action.pressed.emit()
	var meals=f.dialogue_panel.find_children("*","Button",true,false).filter(func(b):return b.text=="Feed one dog meal")
	check(v.visitor_layer.visible and meals.size()==1,"The thumb button opens the adopted dog's care menu")
	if not meals.is_empty():meals[0].pressed.emit()
	v._physics_process(.01)
	check(not v.visitor_layer.visible and f.interior_progress.dog.food==9 and f.interior_progress.dog.fed==f.day,"A meal persists and returns to the same farmyard")
	v.pointer_target(v.companion.position-Vector2(0,4))
	check(v.visitor_layer.visible and f.dialogue_open,"Tapping the nearby dog also opens care")
	f.close_dialogue();v._physics_process(.01)
	v.actor.position=v.facades.Home+Vector2(0,5)
	v.refresh();v.enter_place()
	f.get_node("FarmDog")._process(.05)
	check(f.inside_house and not f.get_node("FarmDog").visible,"The daytime farmyard dog cannot also appear in the house")
	f.leave_house();v.leave_place()
	check(v.companion.visible,"The daytime dog is still in the farmyard after a round trip")
	v.actor.position=v.start_point
	v.pointer_target(v.field.feet[0]-Vector2(0,2))
	v.pointer_target(v.start_point)
	v._physics_process(1.0/60)
	check(v.pending_crop<0 and bed.stage==3,"New movement must cancel the harvest")
	v.pointer_target(v.field.feet[0]-Vector2(0,2))
	for i in range(200):
		v._physics_process(1.0/60)
		if v.pending_crop<0:break
	check(bed.stage==0 and f.plots[1].stage==3 and f.produce["Turnip"]==1,"Tap must harvest exactly the chosen ripe plant")
	var saved=preload("res://Farm.gd").read_farm_save(f.SAVE_FILE)
	check(saved.plots[0].stage==0 and saved.interior_progress.dog.adopted and saved.interior_progress.dog.food==9,"Harvest, adoption and the day's meal must survive save")
	v.sync_farm(f.interior_progress,f.plots,7,1200)
	check(not v.companion.visible,"Outdoor dog must shelter at night")
	v.actor.position=v.facades.Home+Vector2(0,5)
	v.refresh();v.enter_place()
	f.clock_minutes=1200
	f.get_node("FarmDog")._process(.05)
	check(f.get_node("FarmDog").visible,"Dog must be present inside the farmhouse")
	await photo("home-puppy")
	f.leave_house()
	f.day=7;f.clock_minutes=750
	f.set_location(false,f.plots[1].position+Vector2(76,8))
	f.perspective._process(0)
	var screen:Vector2=f.get_canvas_transform()*(f.plots[1].position+Vector2(0,-30))
	f.polish.tap(screen)
	check(f.plots[1].stage==0 and f.produce["Turnip"]==2,"Tapping visible fruit in the farm must pick it")
	f.interior_progress.greenhouse=true
	f.enter_shop("Greenhouse",true)
	var gh=preload("res://FarmBuildings.gd").greenhouse(f)[0]
	gh.crop="Turnip";gh.stage=3
	f.player.position=f.SHOP_ORIGIN+Vector2(gh.position[0]+50,gh.position[1])
	f.perspective._process(0)
	screen=f.get_canvas_transform()*(f.SHOP_ORIGIN+Vector2(gh.position[0],gh.position[1]-22))
	f.polish.tap(screen)
	check(gh.stage==0 and f.produce["Turnip"]==3,"Greenhouse crop tap must harvest the selected bed")
	print("Companion and harvest checks: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
