extends SceneTree
const VALLEY=preload("res://world/river_valley/RiverValley.tscn")
var failures=[]
func check(ok:bool,message:String):
	if not ok:failures.append(message);push_error(message)
func _initialize():call_deferred("run")
func run():
	var valley=VALLEY.instantiate()
	root.add_child(valley)
	await process_frame
	valley.set_physics_process(false)
	# Walk every resident's actual patrol and check depth and access at each end.
	for state in valley.residents:
		var person=state.person
		var stops=state.stops
		check(valley.segment_clear(stops[0],stops[1]),"Resident route obstructed: "+person.first_name)
		for stop in stops:
			for facade in valley.facades.values():
				check(stop.distance_to(facade)>7,"Resident standing in entrance: "+person.first_name)
	for i in range(90):valley.update_residents(.1)
	for state in valley.residents:
		check(state.person.position.distance_to(state.stops[0])>1,"Resident never moved: "+state.person.first_name)
		check(state.person.z_index==1000+roundi(state.person.position.y),"Resident depth: "+state.person.first_name)
	for deck in valley.bridge_decks:
		var center=deck.get_center()
		check(valley.segment_clear(Vector2(deck.position.x-1,center.y),Vector2(deck.end.x+1,center.y)),"Blocked bridge "+str(center))
		for y in [floori(deck.position.y)-5,ceili(deck.end.y)+5]:
			var wet_cells=0
			for x in range(floori(deck.position.x),ceili(deck.end.x)):
				var p=Vector2i(x,y)
				if valley.barriers.get_pixelv(p).r<.5:continue
				wet_cells+=1
				check(not valley.dry(Vector2(p)),"Water beside bridge should block feet")
			check(wet_cells>0,"Bridge spans running water")
	for data in valley.layout.places:
		var target=valley.from_plan(Vector2(data[1],data[2]))
		if data[0]=="Tidepool Cove":target=valley.from_plan(Vector2(428,821))
		if not valley.walkable(target):
			# A district label may sit on its building. Check the public approach.
			for y in range(1,20):
				if valley.walkable(target+Vector2(0,y)):
					target+=Vector2(0,y);break
		check(not valley.plan(target).is_empty(),"No walk from farm to "+str(data[0]))
	for name_ in valley.facades:
		valley.actor.position=valley.start_point
		var target:Vector2=valley.facades[name_]+Vector2(0,5)
		# A tap on an enlarged storefront should lead to its public doorstep.
		valley.pointer_target(valley.facade_rects[name_].get_center())
		check(not valley.path.is_empty() and valley.path[-1].is_equal_approx(target),"Storefront tap missed "+str(name_))
		var route=valley.plan(target)
		check(not route.is_empty(),"No walking route to "+str(name_))
		var last:Vector2=valley.start_point
		for p in route:
			if not valley.segment_clear(last,p):
				check(false,"Route clips an obstacle approaching "+str(name_)+" at "+str(p))
				break
			last=p
		valley.actor.position=target;valley.refresh()
		check(valley.current_door==name_,"Door unavailable: "+str(name_))
		valley._physics_process(1.0/60)
		check(valley.visitor_layer.visible,"A storefront tap should enter on arrival: "+str(name_))
		check(valley.game.inside_house if name_=="Home" else (valley.game.location=="shop" and valley.game.shop_name==valley.SERVICES.get(name_,name_)),"Wrong room for "+str(name_))
		if valley.game.inside_house:valley.game.leave_house()
		else:
			valley.game.player.position=valley.game.SHOP_ORIGIN+Vector2(550,765)
			valley.game.check_walk_exits()
		valley._physics_process(0)
		check(not valley.visitor_layer.visible and valley.actor.position.distance_to(target)<1,"Wrong return for "+str(name_))
	valley.current_resident="Seira"
	valley.enter_place()
	await process_frame
	check(valley.activity=="Conversation" and valley.game.dialogue_panel.find_child("SpeakerPortrait",true,false)!=null,"Valley greetings use the illustrated conversation panel")
	valley.game.close_dialogue()
	valley._physics_process(0)
	check(not valley.visitor_layer.visible,"Closing a greeting returns to the valley")
	valley.current_resident=""
	var torii=valley.terrain.get_node("ShrineGate")
	var torii_foot=torii.position+torii.texture.get_size()*torii.scale*Vector2(.5,.95)
	check(torii_foot.distance_to(valley.facades["Shrine Residence"])<40,"Shrine gate stands beside its building")
	for trunks in valley.tree_grid.values():
		for foot in trunks:
			check(minf(foot.x,valley.world_extent.x-foot.x)<=8,"Boundary trees keep the valley interior open")
	var valley_score=valley.music.stream
	check(valley_score!=null and valley_score.resource_path.contains("music-"),"The trial has a seasonal soundtrack")
	for station in valley.stations:
		valley.actor.position=valley.start_point
		check(not valley.plan(valley.stations[station]).is_empty(),"No route to activity "+station)
		valley.actor.position=valley.stations[station]
		valley.refresh()
		valley.enter_place()
		check(valley.visitor_layer.visible and valley.activity==station,"Activity unavailable: "+station)
		check(valley.music.stream==valley_score and valley.game.has_meta("valley_score"),"Same performance through each visit")
		if station=="Town Notices":
			var info=valley.game.dialogue_panel.find_children("*","Button",true,false)
			var calendar=info.filter(func(b):return b.text.begins_with("Calendar"))
			check(not calendar.is_empty(),"Station Square opens the notices menu")
			if not calendar.is_empty():calendar[0].pressed.emit()
			check(valley.game.dialogue_panel.find_child("CalendarDays",true,false)!=null,"Town Notices links to the live calendar")
			valley.game.close_dialogue()
			valley._physics_process(0)
			check(not valley.visitor_layer.visible,"Closing the calendar returns to the square")
		else:valley.leave_place()
		check(valley.actor.position==valley.stations[station],"Activity return moved player: "+station)
	# Walk an actual tap route from Market Street back over the middle bridge.
	valley.actor.position=valley.from_plan(Vector2(578,507))
	var target=valley.from_plan(Vector2(251,505))
	valley.path=valley.plan(target)
	var passed_bridge=false
	for frame in range(1600):
		valley._physics_process(1.0/60)
		if valley.actor.position.distance_to(valley.from_plan(Vector2(301,505)))<12:passed_bridge=true
		if valley.path.is_empty():break
	check(valley.actor.position.distance_to(target)<1 and passed_bridge,"Tap walking crossed middle bridge and reached its target")
	print("Valley trial: ",valley.facades.size()," doors; ",valley.layout.bridges.size()," bridges; ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
