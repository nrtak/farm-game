extends SceneTree

const VALLEY=preload("res://world/river_valley/RiverValley.tscn")
var errors:Array[String]=[]

func _initialize():call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		errors.append(message)
		push_error(message)

func mouse_click(position:Vector2):
	for pressed in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		event.position=position
		root.push_input(event,true)

func walk(v,limit:int=1000):
	for i in range(limit):
		v._physics_process(1.0/60)
		if v.visitor_layer.visible or (v.path.is_empty() and v.pending_crop<0):break

func photo(label:String):
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--photos="):
			await create_timer(.5).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--photos=")+"/"+label+".png")

func run():
	root.size=Vector2i(844,390)
	var save_path=preload("res://Farm.gd").session_save_path("")
	if not save_path.begins_with("user://test_"):
		push_error("This check requires a separate test save.");quit(1);return
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":26,"character":"girl","day":7,"clock_minutes":780,"coins":500,"interior_progress":{"story":{"intro":true,"won":true}},"plots":[{"stage":3,"crop":"Turnip","growth":2}]}))
	file.close()
	var v=VALLEY.instantiate()
	root.add_child(v)
	await process_frame
	await process_frame
	v.set_physics_process(false)
	check(v.actor.first_name=="girl","Saved farmer should appear outdoors")
	var map_pos:Vector2=v.map_button.get_global_rect().get_center()
	mouse_click(map_pos)
	check(v.viewing,"Map button should open the overview")
	v.pointer_target(Vector2(-10,-10))
	check(v.viewing and v.path.is_empty(),"An unreachable destination should keep the map open")
	mouse_click(v.map_button.get_global_rect().get_center())
	check(not v.viewing,"Back button should return to the farm")
	check(v.map_button.custom_minimum_size.y>=56 and v.action.custom_minimum_size.y>=56,"Phone buttons should have generous touch targets")
	var foot:Vector2=v.field.feet[0]
	v.pointer_target(foot-Vector2(0,2))
	check(v.pending_crop==0 and not v.path.is_empty(),"Crop tap starts a harvest route")
	v.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	v.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	check(v.pending_crop==-1 and v.path.is_empty(),"A mobile interruption cancels the pending harvest")
	mouse_click(v.get_canvas_transform()*(foot-Vector2(0,2)))
	walk(v)
	if not is_instance_valid(v.game):
		check(false,"A tap through the HUD must harvest the crop");quit(1);return
	var f=v.game
	f.set_physics_process(false)
	check(f.produce.Turnip==1,"One tap should pick one turnip")
	check(f.character_choice==v.actor.first_name and f.interior_progress.story.won,"Interior must preserve the farmer and the village vote")
	v.pointer_target(v.shipping_landing-Vector2(0,7))
	walk(v)
	check(v.visitor_layer.visible and v.activity=="Ship goods" and f.dialogue_open,"Crate tap should open the shipping box")
	if not v.visitor_layer.visible:quit(1);return
	f.ship_produce()
	check(f.shipping_queue.Turnip==1 and f.produce.Turnip==0,"Shipping should move just the carried harvest into the queue")
	f.close_dialogue()
	v._physics_process(0)
	check(not v.visitor_layer.visible and v.action.text=="Ship goods","Closing shipping should return to the crate")
	await photo("farm-phone")
	v.actor.position=v.stations["Fish from pier"]
	v.refresh();v.enter_place()
	f.begin_fishing()
	check(f.fishing_active,"Cast should start from the pier")
	v.leave_place()
	v.actor.position=v.facades.Home+Vector2(0,5)
	v.refresh();v.enter_place()
	check(not f.fishing_active and f.inside_house,"Leaving a cast must restore normal indoor controls")
	var coins:int=f.coins
	f.finish_sleep_day()
	var saved=f.read_farm_save(save_path)
	check(f.coins==coins+f.CROPS.Turnip.sale and f.shipping_queue.Turnip==0 and saved.coins==f.coins,"Morning payment must clear the queue and persist")
	check(saved.character=="girl" and saved.interior_progress.story.won,"Saving must retain the original avatar and village vote")
	f.leave_house();v.leave_place()
	v.actor.position=v.facades["General Store"]+Vector2(0,9)
	v.update_camera();v.refresh()
	check(v.map_button.get_global_rect().get_center().is_equal_approx(map_pos),"Map control should stay put between districts")
	await process_frame
	await process_frame
	check(absf(v.action.get_global_rect().end.x-v.map_button.get_global_rect().end.x)<1,"Action button must stay at the right edge when hints disappear")
	await photo("town-phone")
	if errors.is_empty():print("PASS: River Valley mobile interruption, phone controls, harvest, shipping, casting and morning payout")
	else:print("Phone controls and daily loop: ",errors.size()," failures")
	quit(0 if errors.is_empty() else 1)
