extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	root.size=Vector2i(874,402)
	var f=preload("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy")
	f.close_dialogue()
	f.window_focused=true
	f.interior_progress.story={"intro":true}
	f.day=1;f.clock_minutes=780;f.health=100
	var comfort=f.get_node("VillageDetails")
	var repeats
	for child in f.get_children():
		if child.get_script()==preload("res://PlayerComfort.gd"):repeats=child
	assert(is_instance_valid(repeats))
	var target=preload("res://CropTarget.gd")
	f.travel_to("farm",f.plots[0].position,false)
	f.close_dialogue()
	f.seeds=10
	for tool in [0,1,2]:
		var stage=[0,1,3][tool]
		for i in range(f.plots.size()):f.plots[i].stage=stage if i<3 else 2
		f.resources.action_time=0
		f.clear_item_moment()
		target.auto_select(f)
		assert(f.nearest==0 and f.selected_tool==tool)
		f.refresh_hud()
		f.action_button.button_down.emit()
		repeats._process(.25)
		assert(f.plots[0].stage==stage,"Short touches wait for release")
		repeats._process(.16)
		assert(f.plots[0].stage!=stage and f.plots[1].stage==stage)
		repeats._process(.45)
		assert(f.plots[1].stage==stage,"Busy animation blocks repeated charging")
		f.resources.action_time=0;f.clear_item_moment()
		repeats._process(.3)
		assert(f.plots[1].stage!=stage and f.plots[2].stage==stage,"Second bed is close, third is out of reach")
		f.resources.action_time=0;f.clear_item_moment()
		var before=f.health
		f.action_button.button_up.emit()
		f.action_button.pressed.emit()
		assert(f.health==before and f.repeating_tool==-1,"Release must not charge again")
	assert(f.produce.Turnip==2 and f.seeds==8 and f.resources.state().water==22)
	# Route the gesture through the viewport too, including the actual release.
	f.plots[0].stage=0
	target.auto_select(f)
	f.refresh_hud()
	f.phone_ui._process(0)
	await process_frame
	f.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	var finger=f.action_button.get_global_rect().get_center()
	for down in [true,false]:
		var touch=InputEventScreenTouch.new()
		touch.position=finger
		touch.index=1
		touch.pressed=down
		root.push_input(touch,true)
		if down:
			assert(f.repeating_tool==0 and f.seeds==8,"Touch began on the plant button")
			repeats._process(.42)
	assert(f.seeds==7 and f.repeating_tool==-1 and f.plots[0].stage==1,"Touch release must not repeat")
	f.resources.action_time=0;f.clear_item_moment()
	f.plots[0].stage=1;f.resources.state().water=0
	target.auto_select(f)
	f.action_button.button_down.emit()
	repeats._process(.5)
	assert(f.plots[0].stage==1 and f.repeating_tool==-1,"Empty watering can ends hold")
	f.action_button.button_up.emit()
	f.action_button.pressed.emit()
	f.shipping_queue.Turnip=7
	f.tea_shipping=2
	comfort._process(.2)
	assert(comfort.queued==9 and comfort.freight!=null)
	assert(comfort.lights.size()>=20 and comfort.boats.size()==2 and not comfort.wind.is_empty())
	preload("res://PlayerComfort.gd").settings(f).reduce_motion=true
	f.travel_to("harbor",Vector2(300,555),false)
	f.perspective._process(.1)
	comfort._process(.15)
	for b in comfort.boats:assert(b[0].position==b[1])
	f.clock_minutes=780
	f.update_resident_presence()
	var restaurant=f.shops.Restaurant
	for n in restaurant.residents:
		if not n.visible:continue
		assert(restaurant.is_walkable(n.position))
		if n.first_name in ["Jiro","Shohei"]:
			for table in restaurant.solids:
				assert(not table.grow(30).has_point(n.position),"Keep customers beside the chairs")
	assert(f.resident_room("Jiro")=="Restaurant" and f.resident_room("Shohei")=="Restaurant")
	f.clock_minutes=875
	assert(f.resident_room("Jiro")!="Restaurant" and f.resident_room("Shohei")!="Restaurant")
	f.day=8;f.clock_minutes=930
	f.travel_to("town",f.town.G.project(Vector2(1300,910)),false)
	f.update_resident_presence()
	comfort._process(.2)
	var umbrellas=0
	for gear in comfort.rain_gear:
		if gear.visible:umbrellas+=1
	assert(umbrellas>0 and f.is_rainy_day())
	f.day=1;f.clock_minutes=910
	f.update_resident_presence()
	comfort._process(.2)
	for gear in comfort.rain_gear:assert(not gear.visible)
	var school=f.get_node("SchoolLife")
	school._process(0)
	assert(school.people[1].get_parent()==f.town)
	for tick in range(180):school._process(.1)
	for n in school.people:assert(f.town.is_npc_walkable(n.position))
	print("PASS: held field actions, resource limits, shipment count, reduced motion, dinner schedules, umbrellas and playground")
	f.queue_free()
	await process_frame
	quit()
