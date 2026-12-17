extends SceneTree
const Story=preload("res://VillageTraditions.gd")
var f
func _initialize():call_deferred("run")
func press(words):
	for b in f.dialogue_panel.find_children("*","Button",true,false):
		if b.text.begins_with(words) and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit()
			return
	assert(false,"Missing "+words)
func snap(key):
	await process_frame
	await process_frame
	if DisplayServer.get_name()=="headless":return
	await create_timer(.26).timeout
	await RenderingServer.frame_post_draw
	# A background screenshot run can lose OS focus during the render wait.
	f.window_focused=true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--photos="):root.get_texture().get_image().save_png(arg.trim_prefix("--photos=")+"/"+key+".png")
func run():
	root.size=Vector2i(1100,506)
	f=load("res://Main.tscn").instantiate()
	root.add_child(f)
	current_scene=f
	await process_frame
	f.set_physics_process(false)
	f.choose_character("girl")
	f.close_dialogue()
	f.window_focused=true
	f.travel_to("farm",f.farmhouse.DOOR_POSITION+Vector2(0,60),false)
	f.interior_progress={}
	f.day=1
	f.clock_minutes=570
	f.player.velocity=Vector2.ZERO
	assert(f.Stewardship.check_visit(f))
	await snap("intro")
	press("Let’s")
	f.travel_to("farm",f.plots[0].position+Vector2(-46,0),false)
	f.update_walk(0,false,Vector2.RIGHT)
	f.nearest=preload("res://CropTarget.gd").find(f)
	assert(f.nearest==0)
	f.selected_tool=0
	f.toast_time=0
	f.refresh_hud()
	await snap("first")
	f.day=8
	for i in range(5):
		f.plots[i].stage=3
		f.plots[i].crop="Turnip"
	preload("res://CropTarget.gd").auto_select(f)
	assert(f.selected_tool==2 and f.nearest==0)
	f.queue_redraw()
	f.refresh_hud()
	await snap("harvest")
	for i in range(5):f.work_plot(i,2)
	assert(f.produce.Turnip==5 and f.harvests==5)
	f.travel_to("farm",f.farmhouse.DOOR_POSITION+Vector2(0,60),false)
	preload("res://VolunteerRequests.gd").choose_delivery(f,true)
	f.Stewardship.check_visit(f)
	assert(not f.interior_progress.story.has("delivery_offer_8"),"Seira allows time to reserve the basket")
	f.close_dialogue()
	f.open_backpack()
	await snap("bag")
	press("Save 2")
	assert(f.produce.Turnip==3 and Story.saved(f).Turnip==2)
	await snap("journal")
	f.close_dialogue()
	f.ship_produce()
	assert(f.shipping_queue.Turnip==3 and f.produce.Turnip==0)
	f.close_dialogue()
	f.save_game(false)
	f.load_game()
	assert(int(Story.saved(f).Turnip)==2)
	f.day+=1
	var coins=f.coins
	assert(Story.visit(f))
	press("Hand it")
	await snap("visit")
	assert(f.coins==coins+40)
	Story.collect(f)
	assert(f.coins==coins+40)
	f.close_dialogue()
	f.clock_minutes=1100
	Story.supper(f)
	await snap("supper")
	assert(not f.player.visible)
	press("How")
	await snap("memory")
	assert(f.player.visible)
	assert(preload("res://RecipeBook.gd").available(f,"turnip_soup"))
	f.close_dialogue()
	f.clock_minutes=600
	f.enter_shop("General Store",true)
	f.open_service("General Store")
	await snap("store")
	press("+")
	press("Buy seeds")
	assert(f.coins==coins-10)
	f.close_dialogue()
	preload("res://FieldJournal.gd").new().preferences(f)
	await snap("settings")
	press("Standard")
	assert(preload("res://PlayerComfort.gd").settings(f).large_text)
	f.close_dialogue()
	f.travel_to("farm",Vector2(958,1603),false)
	f.refresh_hud()
	await snap("beds")
	f.travel_to("harbor",Vector2(863,305),false)
	await snap("shops")
	f.travel_to("harbor",Vector2(430,550),false)
	f.close_dialogue()
	f.refresh_hud()
	assert(f.polish.clear_position(f.player.position))
	assert(f.interaction_action()=="harbor_tea")
	f.interact()
	press("Let’s")
	assert(Story.boat_stage(f)==1)
	f.travel_to("tea",Vector2(685,440),false)
	f.refresh_hud()
	await snap("tea")
	f.open_service("Tea Farmhouse")
	press("First picking")
	press("Show me")
	await snap("picking")
	press("Pick the tip")
	assert(Story.boat_stage(f)==2)
	f.travel_to("harbor",Vector2(430,550),false)
	assert(f.interaction_action()=="harbor_tea")
	f.interact()
	assert(f.dialogue_open and f.dialogue_panel!=null,"The dock opens the flag picker")
	press("Moon tide")
	await snap("flags")
	press("Raise")
	f.save_game(false)
	f.load_game()
	assert(Story.boat_stage(f)==3 and int(Story.state(f).flag)==2)
	f.day+=1
	f.toast_time=0
	f.refresh_hud()
	await snap("dock")
	Story.dock(f)
	await snap("ken")
	f.close_dialogue()
	f.day+=7
	f.health=60
	Story.dock(f)
	f.close_dialogue()
	Story.dock(f)
	assert(Story.boat_stage(f)==5 and f.health==65)
	f.enter_shop("Harbor Homes",true)
	f.InteriorLife.open_room(f,"Harbor Homes")
	await snap("nets")
	for i in 3:press("Tie knot")
	assert(f.interior_progress.activities.has("Harbor Homes"))
	f.close_dialogue()
	var balance=f.coins
	f.interior_progress={"meal_request":"completed"}
	assert(Story.state(f).supper_day==f.day and f.coins==balance,"Legacy meal gets an invitation without a second payment")
	f.travel_to("farm",f.farmhouse.DOOR_POSITION+Vector2(0,60),false)
	f.interior_progress={"meal_request":"accepted"}
	f.produce.Turnip=1
	f.produce.Potato=1
	Story.reserve(f,"Potato")
	assert(Story.saved(f)=={"Turnip":1,"Potato":1})
	f.close_dialogue()
	f.door_retry=0
	f.facing_direction=4
	preload("res://PlayerComfort.gd").settings(f).manual_doors=true
	f.check_walk_exits(Vector2.UP)
	assert(not f.inside_house and f.interaction_action()=="door_enter")
	preload("res://PlayerComfort.gd").settings(f).manual_doors=false
	f.check_walk_exits(Vector2.UP)
	assert(f.inside_house)
	print("PASS: supper, protected quantities, overnight payment, recipe, store, settings, first picking, flag persistence, repeat tea and net mending")
	quit()
