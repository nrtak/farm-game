extends SceneTree
var failures:Array[String]=[]
func check(ok:bool,reason:String):
	if not ok:failures.append(reason);print("FAIL: "+reason)
func _initialize():call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate()
	root.add_child(f)
	await process_frame
	f.set_physics_process(false)
	f.choose_character("boy");f.close_dialogue()
	f.interior_progress.story={"intro":true}
	f.clock_minutes=480
	check(not f.shop_opening_hours().has("Mountain Carpentry"),"Directory only lists the active workshop")
	f.enter_shop("Carpentry")
	check(f.location=="shop" and f.shop_name=="Carpentry","Village workshop opens in the morning")
	f.close_dialogue()
	f.travel_to("mountain",Vector2(700,690),false)
	f.open_map()
	check(f.dialogue_text.text=="You are here · Highlands","Map header matches the district label")
	f.close_dialogue()
	f.clock_minutes=780
	for room in f.ShopScript.SALES:
		f.enter_shop(room,true)
		await physics_frame
		var target:Vector2=f.SHOP_ORIGIN+f.shops[room].sales_mat.get_center()
		f.polish.plan(target)
		check(not f.polish.path.is_empty() and f.polish.path[-1].distance_to(target)<5,room+" counter reachable")
		f.player.position=target
		check(f.polish.clear_position(target) and f.interaction_action()=="counter",room+" counter has priority on its mat")
		f.interact()
		check(f.dialogue_open,room+" counter opens its service")
		if room in ["Inn","Mountain Lodge"]:
			var rest:Button
			for button in f.dialogue_panel.find_children("*","Button",true,false):
				if button.text=="Rest · ¥30":rest=button
			check(is_instance_valid(rest),room+" offers rest")
			if rest:
				f.health=50;f.coins=30;rest.pressed.emit()
				check(f.health==80 and f.coins==0 and f.dialogue_text.text.begins_with("Rested"),room+" charges for a rest and confirms it")
				rest.pressed.emit()
				check(f.health==80 and f.dialogue_text.text=="A rest costs ¥30.",room+" explains the rest price when funds run out")
		f.close_dialogue()
	f.travel_to("harbor",Vector2(860,300),false)
	await physics_frame
	for target in [Vector2(850,-170),Vector2(1400,-210),Vector2(1380,350)]:
		f.polish.plan(f.REGION_ORIGINS.harbor+target)
		check(not f.polish.path.is_empty() and f.polish.path[-1].distance_to(f.REGION_ORIGINS.harbor+target)<5,"Open harbor headland route "+str(target))
		f.player.position=f.REGION_ORIGINS.harbor+target
	for point in [Vector2(60,720),Vector2(85,1095),Vector2(610,349)]:
		check(not f.polish.clear_position(f.REGION_ORIGINS.historic+point),"Far waterfall bank stays closed")
	for person in preload("res://Relationships.gd").STORIES:
		f.character_choice="boy" if f.Cast.is_love_interest(person,"boy") else "girl"
		var s=preload("res://Relationships.gd").state(f,person)
		var column=f.make_modal(person,true)
		check(column.get_child(0).has_node("StatusHeart"),person+" has a passive heart")
		s.status="married"
		column=f.make_modal(person,true)
		var view=f.dialogue_panel.get_child(0).get_node("ConversationPages")
		check(view.picture.material is ShaderMaterial and view.picture.material.get_shader_parameter("warmth")==1.0,person+" has an affectionate expression")
		f.close_dialogue()
	root.size=Vector2i(874,402)
	f.day=8;f.clock_minutes=870;f.friendship.Emi=4
	f.enter_shop("Mountain Lodge",true)
	f.start_conversation(f.shops["Mountain Lodge"].residents[0])
	for frame in 6:await process_frame
	var emi=f.dialogue_panel.get_child(0).get_node("ConversationPages")
	check(not emi.next.visible and emi.close.visible and f.dialogue_text.max_lines_visible>=f.dialogue_text.get_line_count(),"Emi's rainy afternoon greeting fits in one view")
	var art=preload("res://CharacterArt.gd")
	check(emi.picture.texture==art.portrait("Emi",true) and emi.picture.texture.get_height()>730,"Emi's boots fit in the standing portrait")
	check(f.dialogue_lines.size()==1 and emi.keepsake.visible and emi.role.visible,"One short greeting, with the role and favorite separate")
	check(emi.keepsake.get_child(-1).text=="Potato" and not f.dialogue_text.text.contains("potato"),"Favorite appears once as an illustrated note")
	f.close_dialogue()
	for dimensions in [Vector2i(568,320),Vector2i(844,390),Vector2i(390,844)]:
		root.size=dimensions
		var column=f.make_modal("Seira",true)
		var view=f.dialogue_panel.get_child(0).get_node("ConversationPages")
		f.dialogue_text.add_theme_font_size_override("font_size",25)
		f.dialogue_text.text="Here is the story of our valley. ".repeat(28)+"This is the last sentence."
		column.add_child(f.make_button("Hear more",func():pass))
		for i in range(6):await process_frame
		var read_until=0
		for i in range(90):
			check(f.dialogue_text.lines_skipped<=read_until,"No lines skipped between pages")
			read_until=maxi(read_until,f.dialogue_text.lines_skipped+f.dialogue_text.max_lines_visible)
			check(view.panel.get_global_rect().encloses(view.next.get_global_rect()) or not view.next.visible,"Next fits on screen")
			if not view.next.visible:break
			view.next.pressed.emit()
		check(read_until>=f.dialogue_text.get_line_count() and view.actions.visible,"Whole conversation read before responding")
		check(view.panel.find_children("*","ScrollContainer",true,false).is_empty(),"Reading never needs scrolling")
		f.close_dialogue()
	if failures.is_empty():print("PASS: all purchase counters, open harbor headland, closed far bank, eight candidate expressions and complete phone-sized dialogue pages")
	quit(0 if failures.is_empty() else 1)
