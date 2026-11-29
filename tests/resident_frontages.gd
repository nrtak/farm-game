extends SceneTree
var f
var buildings={}
const Perspective=preload("res://world/angled/WorldPerspective.gd")
var roster={}
var failures={}
var poses={}
var checks=0
var scenario=""
func _initialize():call_deferred("run")

func register(sprite,title):
	buildings[title]=sprite.global_transform*sprite.get_rect()

func standing_and_walking_bounds(person)->Rect2:
	var key=person.get_instance_id()
	if poses.has(key):return poses[key]
	var pose_bounds=Rect2()
	var old_row=int(person.frame/4)
	if person.sprite.flip_h:old_row=1
	var old_phase=posmod(person.frame,4)
	for row in range(4):
		for phase in range(4):
			person.show_frame(row,phase)
			var body=person.sprite.transform*person.sprite.get_rect()
			for foot in person.footsteps:
				if foot.visible:body=body.merge(foot.transform*foot.get_rect())
			pose_bounds=pose_bounds.merge(body)
	person.show_frame(old_row,old_phase)
	var basis=Perspective.BASIS.affine_inverse().scaled(Vector2.ONE*Perspective.OUTDOOR_RESIDENT_SCALE)
	poses[key]=basis*pose_bounds
	return poses[key]

func observe(person):
	if not person.visible:return
	var body=standing_and_walking_bounds(person)
	body.position+=person.global_position
	roster[person.first_name]=true
	checks+=1
	for title in buildings:
		if buildings[title].intersects(body):
			var key=person.first_name+" / "+title
			if not failures.has(key):failures[key]=scenario

func inspect(host):
	for actor in host.get_children():
		if actor.get_script()==preload("res://Npc.gd") and not actor.is_queued_for_deletion():observe(actor)

func run():
	f=load("res://Main.tscn").instantiate()
	f.SAVE_FILE="user://audit_"+str(Time.get_ticks_usec())+".json"
	root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
	for sprite in f.town.visuals.building_sprites:register(sprite,sprite.get_meta("overhead_building"))
	for layer in f.perspective.layers:
		for sprite in layer.props:
			if sprite.has_meta("overhead_building"):register(sprite,sprite.get_meta("overhead_building"))
			elif layer.kind=="farm" and sprite==layer.greenhouse_visual:register(sprite,"Greenhouse")
			elif sprite.has_meta("resident_shed"):register(sprite,layer.kind+" outbuilding "+str(sprite.get_index()))
	f.interior_progress.greenhouse=true
	for day in [1,6,8]:
		f.day=day
		for minute in [390,570,780,870,965,1140,1320]:
			f.clock_minutes=minute
			scenario="day %s at %s" % [day,minute]
			f.update_resident_presence()
			f.town.tick_ambient(.1,minute,f.is_rainy_day(),f.shops,f.regions)
			f.get_node("SchoolLife")._process(0)
			for tick in range(24):
				f.town.tick(.45,minute)
				inspect(f.town)
			for region in f.regions.values():
				region.tick(.2,minute);inspect(region)
	for event in SeasonalFestivals.EVENTS:
		var settings=event.duplicate()
		settings.people=SeasonalFestivals.PEOPLE[event.area]
		scenario=event.name
		f.begin_festival(settings)
		for elapsed in [0.0,1.0,2.5]:
			f.festival_elapsed=elapsed;f.animate_festival()
			for record in f.festival_people:observe(record.npc)
		f.end_festival()
	for scene in f.CharacterScenes.SCENES:
		scenario=scene
		f.start_scene(scene)
		for record in f.scene_actors:observe(record.npc)
		while f.active_scene!="":f.advance_scene()
	for occasion in ["Wedding","Beach walk","Shrine garden"]:
		scenario=occasion
		var moment=preload("res://RelationshipMoment.gd").new()
		moment.begin(f,"Seira",occasion,"Testing")
		for actor in moment.actors:observe(actor)
		moment.finish();await process_frame
	f.travel_to("farm",f.farmhouse.DOOR_POSITION+Vector2.DOWN*120,false)
	f.window_focused=true
	for child in f.get_children():
		if child.get_script()!=preload("res://PlayerComfort.gd"):continue
		for kind in ["home","second_story","barn","greenhouse","land","irrigation"]:
			scenario="construction "+kind
			f.interior_progress.construction={"kind":kind,"days":2}
			child._process(.3)
			f.perspective._process(0)
			assert(is_equal_approx(child.worker.scale.x,Perspective.OUTDOOR_RESIDENT_SCALE/Perspective.BASIS.x.x))
			observe(child.worker)
	f.interior_progress.erase("construction")
	scenario="morning farm visit"
	f.day=9;f.clock_minutes=420;f.friendship.Mika=5
	assert(preload("res://ResidentRoutine.gd").maybe_visit(f))
	f.perspective._process(0)
	observe(f.farm_visitor)
	f.close_dialogue()
	var expected=["Seira","Shohei","Akira","Taro"]+f.town.EXTRA_DIALOGUE.keys()+preload("res://SchoolLife.gd").NAMES
	for group in preload("res://Cast.gd").GROUPS:expected.append_array(group)
	for name in expected:
		if not roster.has(name):failures["Missing "+name]="coverage"
	print("CAST ",roster.keys()," SAMPLES ",checks," OVERLAPS ",failures)
	if not failures.is_empty():quit(1);return
	print("PASS: ",roster.size()," named outdoor characters clear across schedules, festivals, scenes and farm work")
	quit()
