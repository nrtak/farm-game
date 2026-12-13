extends Node2D

const YARD := preload("res://FarmYard.gd")
const WELL := YARD.WELL
const WELL_BASE := YARD.WELL_BASE
const WATER_CAPACITY := 24
const WOOD_SPOTS := {"farm": [Vector2(280,1100),Vector2(630,1710),Vector2(1980,1680),Vector2(380,795)], "mountain": [Vector2(620,670),Vector2(1030,740),Vector2(880,970)]}
var farm
var action_time := 0.0
var action_kind := ""
var target := Vector2.ZERO
var last_view := ""
var action_audio: AudioStreamPlayer
var sounds := {}
func setup(game) -> void:
	farm = game
	z_index = 190
	action_audio = AudioStreamPlayer.new()
	action_audio.volume_db = -16
	add_child(action_audio)
	for kind in ["water","seed","axe","mine","harvest"]:
		sounds[kind] = load("res://assets/audio/"+kind+".wav")
func state() -> Dictionary:
	if not farm.interior_progress.get("resources") is Dictionary:
		farm.interior_progress.resources = {"water":WATER_CAPACITY,"lumber":0,"chopped":{},"irrigation":0}
	var data: Dictionary = farm.interior_progress.resources
	data.water = clampi(int(data.get("water",WATER_CAPACITY)),0,WATER_CAPACITY)
	data.lumber = clampi(int(data.get("lumber",0)),0,9999)
	data.irrigation = clampi(int(data.get("irrigation",0)),0,2)
	if not data.get("chopped") is Dictionary: data.chopped = {}
	return data
func wood_index() -> int:
	if farm.inside_house or not WOOD_SPOTS.has(farm.location): return -1
	var origin: Vector2 = farm.REGION_ORIGINS.mountain if farm.location == "mountain" else Vector2.ZERO
	for i in range(WOOD_SPOTS[farm.location].size()):
		var key: String = farm.location+str(i)
		if farm.day-int(state().chopped.get(key,-10)) < 4: continue
		if farm.location=="farm" and not farm.is_walkable(WOOD_SPOTS.farm[i]): continue
		if farm.player.position.distance_to(origin+WOOD_SPOTS[farm.location][i]) < 90: return i
	return -1
func interaction() -> String:
	if farm.location == "farm" and not farm.inside_house and farm.player.position.y<=YARD.FIELD_EDGE and farm.player.position.distance_to(WELL) < 135: return "refill_water"
	return "chop_wood" if wood_index() >= 0 else ""
func refill() -> void:
	state().water = WATER_CAPACITY
	play("water",WELL)
	farm.say("Watering can refilled: 24 / 24.")
	farm.save_game(false)
func chop() -> void:
	var index := wood_index()
	if index < 0 or action_time > 0: return
	if farm.health < 3*preload("res://WeatherLife.gd").work_multiplier(farm): farm.say("Rest before chopping wood."); return
	var origin: Vector2 = farm.REGION_ORIGINS.mountain if farm.location == "mountain" else Vector2.ZERO
	state().chopped[farm.location+str(index)] = farm.day
	state().lumber += 3
	farm.health -= 3*preload("res://WeatherLife.gd").work_multiplier(farm)
	play("axe",origin+WOOD_SPOTS[farm.location][index])
	farm.show_item_moment("Lumber")
	farm.say("Collected 3 lumber. Stored in your materials supply for construction.")
	farm.save_game(false)
func play(kind: String, point: Vector2) -> void:
	if kind in ["water","seed","harvest"] and not farm.item_moment.visible:
		farm.update_walk(0,false,point-farm.player.position)
	action_kind = kind
	target = point
	action_time = 0.65
	if sounds.has(kind) and DisplayServer.get_name() != "headless":
		action_audio.stream = sounds[kind]
		action_audio.play()
	queue_redraw()
func irrigate() -> void:
	var level: int = state().irrigation
	if level == 0: return
	for i in range(farm.plots.size()):
		if level == 1 and i >= 15: continue
		if farm.plots[i].stage == 1: farm.plots[i].stage = 2
func _process(delta: float) -> void:
	if farm == null: return
	var view: String = farm.location+str(farm.inside_house)+str(farm.day)+str(farm.interior_progress.get("greenhouse",false))
	if view != last_view:
		last_view = view
		queue_redraw()
	if action_time > 0:
		action_time = maxf(0,action_time-delta)
		# Player-local gestures redraw separately from static field decorations.
		if action_kind not in ["water","seed","harvest"]:queue_redraw()
func _draw() -> void:
	if farm == null or farm.inside_house: return
	if WOOD_SPOTS.has(farm.location):
		var origin: Vector2 = farm.REGION_ORIGINS.mountain if farm.location == "mountain" else Vector2.ZERO
		for i in range(WOOD_SPOTS[farm.location].size()):
			if farm.day-int(state().chopped.get(farm.location+str(i),-10)) < 4: continue
			var p: Vector2 = origin+WOOD_SPOTS[farm.location][i]
			if farm.location=="farm" and not farm.is_walkable(p): continue
			var limb:Texture2D=preload("res://assets/fallen-oak.png")
			var width:=82.0+4*(i%3)
			var size:=Vector2(width,width*limb.get_height()/limb.get_width())
			draw_set_transform(p,[-.14,.18,-.28,.08][i%4])
			draw_texture_rect(limb,Rect2(Vector2(-size.x*.5,-size.y*.73)+Vector2(1,3),size),false,Color(.14,.10,.06,.32))
			draw_texture_rect(limb,Rect2(Vector2(-size.x*.5,-size.y*.73),size),false)
			draw_set_transform_matrix(Transform2D.IDENTITY)

	if farm.location == "farm" and farm.interior_progress.get("greenhouse",false) and not farm.has_meta("overhead_review"):
		draw_set_transform(YARD.GREENHOUSE_DOOR-Vector2(650,1580))
		draw_rect(Rect2(400,1310,500,250),Color("88714d"))
		draw_colored_polygon(PackedVector2Array([Vector2(400,1370),Vector2(650,1245),Vector2(900,1370)]),Color("9bbcaf"))
		for x in range(420,880,85):
			draw_rect(Rect2(x,1380,70,150),Color("add1c4"))
			draw_rect(Rect2(x,1380,70,150),Color("6c887c"),false,5)
		draw_rect(Rect2(610,1470,80,90),Color("718d80"))
		draw_string(ThemeDB.fallback_font,Vector2(578,1615),"Greenhouse",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("493b2d"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if farm.location == "farm" and state().irrigation > 0:
		for i in range(farm.plots.size()):
			if i%5 != 0 or (state().irrigation == 1 and i>=15): continue
			var p: Vector2 = farm.plots[i].position+Vector2(-45,-30)
			draw_line(p+Vector2(0,10),p-Vector2(0,10),Color("6b7c7b"),5)
			draw_line(p-Vector2(12,10),p+Vector2(12,-10),Color("879b97"),5)
	if action_time <= 0 or action_kind in ["water","seed","harvest"]: return
	var p: Vector2 = farm.player.position+Vector2(45,-65)
	var phase := (0.65-action_time)/0.65
	var side := -1.0 if target.x<farm.player.position.x else 1.0
	p.x = farm.player.position.x+45*side
	if action_kind == "pet":
		var heart := target+Vector2(0,-100-phase*35)
		draw_circle(heart+Vector2(-7,-5),9,Color("d9968c"))
		draw_circle(heart+Vector2(7,-5),9,Color("d9968c"))
		draw_colored_polygon(PackedVector2Array([heart+Vector2(-15,0),heart+Vector2(15,0),heart+Vector2(0,18)]),Color("d9968c"))
	elif action_kind in ["axe","mine"]:
		var end := p+Vector2(cos(phase*PI)*35*side,-sin(phase*PI)*55)
		draw_line(p,end,Color("98734c"),9)
		if action_kind == "axe": draw_colored_polygon(PackedVector2Array([end+Vector2(-8,-15),end+Vector2(20,-12),end+Vector2(24,12),end+Vector2(-8,10)]),Color("a6b4b2"))
		else: draw_arc(end+Vector2(0,15),25,PI,TAU,12,Color("9cadad"),9)
		for i in range(4): draw_circle(target+Vector2((i-2)*12,-phase*35),3,Color("d6bc8b"))
	else:
		draw_arc(target,25,PI,TAU,12,Color("eee2b3"),4)
		draw_line(p,target.lerp(p,1-phase),Color("edbd8f"),10)
