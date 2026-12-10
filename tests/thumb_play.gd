extends SceneTree

func _initialize():
	call_deferred("run")

func tap(control:Control,index:int=1):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.index=index
		e.pressed=down
		e.position=control.get_global_rect().get_center()
		root.push_input(e,true)

func frames():
	await process_frame
	await process_frame
	await process_frame

func nav(f):
	for child in f.dialogue_panel.get_children():
		if child.get_script()==preload("res://ThumbMenu.gd"):return child
	return null

func photo(label:String):
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--photos="):
			await create_timer(.2).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--photos=")+"/"+label+".png")

func run():
	assert(preload("res://ThumbMenu.gd").enabled())
	assert(preload("res://Farm.gd").session_save_path("").begins_with("user://test_"),"Use a separate test save")
	root.size=Vector2i(844,390)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var f=current_scene
	await frames()
	if f.choosing_character:f.choose_character("girl")
	f.close_dialogue()
	f.interior_progress.story={"intro":true}
	f.interior_progress.relationships={}
	var phone
	for n in f.get_children():
		if n.get_script()==preload("res://PhonePresentation.gd"):phone=n
	for x in [2020,2050,2080]:
		for y in range(732,781,4):
			assert(f.is_walkable(Vector2(x,y)),"South pasture crossing is open")
	f.travel_to("harbor",Vector2(935,190),false)
	for x in [910,925,940]:
		assert(f.regions.harbor.is_walkable(Vector2(x,170)),"Harbor fence opening is walkable")
	f.enter_shop("Inn",true)
	f.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	var npc=f.shops.Inn.residents[0]
	f.player.position=npc.global_position+Vector2(0,40)
	await frames()
	assert(phone.indoor_commands.people.visible and phone.indoor_commands.people.icon==preload("res://ActionArt.gd").symbol(0),"A talk bubble identifies the thumb action")
	var menu_button=f.hud.get_node("GuideButton")
	for mirrored in [true,false]:
		preload("res://PlayerComfort.gd").settings(f).right_stick=mirrored
		f.layout_ui()
		await frames()
		assert(not phone.indoor_commands.people.get_global_rect().intersects(menu_button.get_global_rect()),"Talk and Menu have separate touch targets")
		if mirrored:
			assert(not f.joystick.get_global_rect().intersects(menu_button.get_global_rect()),"Right-hand stick clears Menu")
			assert(not phone.indoor_commands.people.get_global_rect().intersects(f.joystick.get_global_rect()),"Talk clears the right-hand stick")
	await photo("talk")
	tap(phone.indoor_commands.people)
	await frames()
	assert(f.dialogue_open)
	# A complete paragraph fits on each page; keep the thumb on the same button.
	var column=f.make_modal("Seira",true)
	f.dialogue_text.text="Take the path from the shop.\n\n"+"We should visit the tea fields along the eastern road. ".repeat(9)
	for reply in ["Ask about the fields","Ask about the harvest","Say goodbye"]:
		column.add_child(f.make_button(reply,func():pass))
	await frames()
	var pages=f.dialogue_panel.get_child(0).get_node("ConversationPages")
	var reader=nav(f)
	assert(reader.selected==pages.next and reader.choose.text=="Next")
	assert(f.dialogue_text.max_lines_visible==1,"A new paragraph starts on a fresh page when it will not fit")
	f.advance_dialogue()
	assert(f.dialogue_open and pages.page==1,"The keyboard advance reads the next narrative page")
	while not pages.actions.visible:
		var before_page=pages.page
		tap(reader.choose)
		assert(pages.page==before_page+1,"One thumb press turns one page")
	assert(reader.selected==pages.buttons[0],"The first visible reply is highlighted without another tap")
	var closed_panel=f.dialogue_panel
	f.close_dialogue()
	assert(not closed_panel.visible and f.dialogue_panel==null,"Closing immediately releases the old menu")
	assert(menu_button.visible and not f.hud.get_node("PauseButton").visible,"Menu owns the bottom-right target immediately after dialogue")
	tap(menu_button)
	await frames()
	assert(f.dialogue_open and is_instance_valid(f.dialogue_panel),"Menu opens on an immediate tap after closing dialogue")
	var dock=nav(f)
	assert(dock.selected.text=="Controls & readability")
	await photo("menu")
	for i in range(5):
		var resume:Button
		for button in f.dialogue_panel.find_children("*","Button",true,false):
			if button.text=="Return to game":resume=button
		assert(resume!=null)
		tap(resume)
		assert(not f.dialogue_open)
		tap(menu_button)
		await frames()
		assert(f.dialogue_open and is_instance_valid(f.dialogue_panel) and not f.paused_by_player,"Rapid reopening must keep Menu and Pause distinct")
		dock=nav(f)
	tap(dock.choose)
	await frames()
	dock=nav(f)
	var before=preload("res://PlayerComfort.gd").settings(f).get("large_stick",false)
	tap(dock.choose)
	assert(preload("res://PlayerComfort.gd").settings(f).large_stick!=before)
	tap(dock.get_child(1))
	assert(dock.selected.text=="Right-hand joystick")
	tap(dock.get_child(0))
	assert(dock.selected.text=="Larger joystick")
	preload("res://Relationships.gd").menu(f,"Shohei")
	await frames()
	assert(f.dialogue_panel.get_child(0).get_global_rect().position.y>=0,"Relationship title stays on screen")
	await photo("friendship")
	assert(f.dialogue_panel.find_children("*","ProgressBar",true,false).size()==1)
	preload("res://Relationships.gd").state(f,"Shohei").status="interested"
	preload("res://Relationships.gd").menu(f,"Shohei")
	await frames()
	assert(f.dialogue_panel.find_children("*","ProgressBar",true,false).size()==2)
	f.close_dialogue()
	f.set_location(true,f.ROOM_ORIGIN+f.interior.CHEST_APPROACH)
	f.produce.Turnip=5
	f.open_storage_item("Turnip")
	await frames()
	dock=nav(f)
	assert(dock.selected is SpinBox)
	var amount=dock.selected
	tap(dock.choose)
	tap(dock.get_child(1))
	assert(amount.value==2)
	tap(dock.get_child(0))
	assert(amount.value==1)
	tap(dock.choose)
	assert(not dock.adjusting)
	change_scene_to_file("res://world/river_valley/RiverValley.tscn")
	await scene_changed
	var v=current_scene
	await frames()
	var touch=InputEventScreenTouch.new()
	touch.index=0;touch.pressed=true
	touch.position=v.stick.get_global_rect().get_center()+Vector2(35,0)
	root.push_input(touch,true)
	var at=v.actor.position
	for i in range(8):v._physics_process(1.0/60)
	assert(v.actor.position.x>at.x)
	tap(v.map_button,1)
	assert(v.viewing and v.stick.finger==-1 and v.stick.direction==Vector2.ZERO)
	tap(v.map_button,1)
	assert(not v.viewing)
	print("PASS: fixed Talk, independent thumbs, menu navigation, meters and open pasture and harbor routes")
	quit()
