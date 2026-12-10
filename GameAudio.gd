extends Node
const MUSIC_BUS:="TeaBlossomMusic"
const EFFECTS_BUS:="TeaBlossomEffects"
const AMBIENCE_BUS:="TeaBlossomAmbience"
const STEPS_BUS:="TeaBlossomSteps"
var farm
var players:Array[AudioStreamPlayer]=[]
var effects:AudioStreamPlayer
var steps:AudioStreamPlayer
var ambience:AudioStreamPlayer
var current:=""
var current_season:=-1
var current_score:=""
var ambient_key:=""
var slot:=0
var fade:=1.0
var gains:=[0.0,0.0]
var initial:=[0.0,0.0]
var indoors_for:=0.0
var resume_positions:Dictionary={}
var poll:=0.0
var distance:=0.0
var step_cooldown:=0.0
var step_variant:=0
var last_step_surface:=""
var step_count:=0
var suspended:=false
var sound_cache:Dictionary={}
static func preferences(f) -> Dictionary:
	var s:Dictionary=preload("res://PlayerComfort.gd").settings(f)
	return s
static func volume(f,key:String,default:float) -> float:
	return clampf(float(preferences(f).get(key,default)),0,1)
func setup(f) -> void:
	farm=f
	for title in [MUSIC_BUS,EFFECTS_BUS,AMBIENCE_BUS,STEPS_BUS]:
		if AudioServer.get_bus_index(title)<0:
			AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,title)
	for bus in [AMBIENCE_BUS,STEPS_BUS]: AudioServer.set_bus_send(AudioServer.get_bus_index(bus),EFFECTS_BUS)
	for i in range(2):
		var player:=AudioStreamPlayer.new();player.bus=MUSIC_BUS;add_child(player);players.append(player)
	effects=AudioStreamPlayer.new();effects.bus=EFFECTS_BUS;effects.volume_db=-12;add_child(effects)
	steps=AudioStreamPlayer.new();steps.bus=STEPS_BUS;steps.volume_db=-31;add_child(steps)
	ambience=AudioStreamPlayer.new();ambience.bus=AMBIENCE_BUS;ambience.volume_db=-18;add_child(ambience)
	farm.resources.action_audio.bus=EFFECTS_BUS
	farm.regions.waterfall.ambience.bus=AMBIENCE_BUS
	apply_volumes()
static func theme(f) -> String:
	if f.inside_house or f.location=="shop": return "interior"
	if f.is_rainy_day(): return "rain"
	if f.clock_minutes>=1140 or f.clock_minutes<360: return "night"
	return "outdoors"
func apply_volumes() -> void:
	for pair in [[AMBIENCE_BUS,"ambience_volume"],[STEPS_BUS,"footstep_volume"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]),linear_to_db(maxf(.00001,volume(farm,pair[1],1.0))))
		AudioServer.set_bus_mute(AudioServer.get_bus_index(pair[0]),volume(farm,pair[1],1.0)==0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS),linear_to_db(maxf(.00001,volume(farm,"music_volume",.45))))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS),volume(farm,"music_volume",.45)==0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(EFFECTS_BUS),linear_to_db(maxf(.00001,volume(farm,"effects_volume",.65))))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(EFFECTS_BUS),volume(farm,"effects_volume",.65)==0)
static func loop_stream(path:String) -> AudioStreamWAV:
	var stream=load(path) as AudioStreamWAV
	if stream!=null:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0;stream.loop_end=int(stream.get_length()*stream.mix_rate)
	return stream
static func seasonal_score(day:int)->String:
	return ["spring","summer","autumn","winter"][clampi(int((day-1)/28)%4,0,3)]
func switch_theme(key:String) -> void:
	var season=clampi(int((farm.day-1)/28)%4,0,3)
	if current==key and current_season==season: return
	current_season=season
	var score=seasonal_score(farm.day) if key=="outdoors" else key
	current=key
	if current_score==score and players[slot].stream!=null:return
	if players[slot].playing and current_score!="":
		resume_positions[current_score]=players[slot].get_playback_position()
	current_score=score
	slot=1-slot;initial=gains.duplicate();gains[slot]=0;initial[slot]=0;fade=0
	players[slot].stop();players[slot].stream=loop_stream("res://assets/audio/music-"+score+".wav");players[slot].volume_db=-80;start_player(players[slot],float(resume_positions.get(score,0.0)))
func _process(delta:float) -> void:
	if farm==null: return
	suspended=not farm.window_focused or farm.paused_by_player or farm.choosing_character
	for player in players: player.stream_paused=suspended
	for player in [effects,steps,ambience,farm.resources.action_audio]: player.stream_paused=suspended
	if suspended:
		distance=0;step_cooldown=0
		return
	step_cooldown=maxf(0,step_cooldown-delta)
	var indoors=farm.inside_house or farm.location=="shop"
	indoors_for=indoors_for+delta if indoors else 0.0
	poll-=delta
	if poll<=0:
		poll=.25
		if volume(farm,"music_volume",.45)>0 and not farm.has_meta("valley_score"):
			# A quick visit keeps the same performance rolling through both doors.
			if not indoors or current=="" or indoors_for>=20.0:switch_theme(theme(farm))
		elif current!="":
			for player in players: player.stop();player.stream=null
			current="";gains=[0.0,0.0]
		update_ambience()
	if current!="":
		fade=minf(1,fade+delta/3.0)
		for i in range(2):
			gains[i]=lerpf(initial[i],1.0 if i==slot else 0.0,fade)
			var duck:float=.45 if farm.sleep_in_progress else (.75 if farm.dialogue_open else 1.0)
			players[i].volume_db=-10+linear_to_db(maxf(.00001,gains[i]*duck))
			if i!=slot and fade>=1 and players[i].stream!=null: players[i].stop();players[i].stream=null
func update_ambience() -> void:
	var key:=""
	if not farm.inside_house and farm.location!="shop" and farm.location!="waterfall" and volume(farm,"effects_volume",.65)>0:
		key="rain" if farm.is_rainy_day() else ("night" if farm.clock_minutes>=1140 else "nature")
	if key==ambient_key: return
	ambient_key=key;ambience.stop();ambience.stream=null
	if key!="": ambience.stream=loop_stream("res://assets/audio/ambience-"+key+".wav");start_player(ambience)
func play_effect(kind:String) -> void:
	if farm==null or not farm.window_focused or volume(farm,"effects_volume",.65)<=0: return
	if not sound_cache.has(kind): sound_cache[kind]=load("res://assets/audio/sfx-"+kind+".wav")
	effects.stream=sound_cache[kind];start_player(effects)
func footstep_surface() -> String:
	if farm.inside_house:return "wood"
	if farm.location=="shop":return "stone" if farm.shop_name in ["Mine","Blacksmith","Fire Station","Tea Processing Shed","Clinic","Veterinarian","Restaurant","Café","Greenhouse"] else "wood"
	if farm.location=="town":
		var design:Vector2=farm.town.G.unproject(farm.player.position-farm.TOWN_ORIGIN)
		return "stone" if farm.town.G.on_road(design,farm.town.data) else "grass"
	var point:Vector2=farm.player.position-farm.polish.area_origin()
	if farm.location=="harbor":
		return "wood" if Rect2(470,245,950,124).has_point(point) or farm.regions.harbor.pier_area.has_point(point) else "sand"
	if farm.location=="farm":
		for plot in farm.plots:
			if point.distance_to(plot.position)<52:return "dirt"
	for route in preload("res://WideRoads.gd").ROUTES.get(farm.location,[]):
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point,route[0],route[1]))<preload("res://WideRoads.gd").sixty(farm.location):return "dirt"
	return "grass"
func walked(amount:float) -> void:
	if amount<=.01 or farm.dialogue_open or farm.sleep_in_progress or not farm.window_focused or farm.paused_by_player or farm.choosing_character or volume(farm,"effects_volume",.65)<=0 or volume(farm,"footstep_volume",1.0)<=0:
		distance=0;return
	distance+=amount
	var stride=105.0 if farm.running else 80.0
	if distance<stride or step_cooldown>0:return
	distance=fmod(distance,stride);step_cooldown=.25 if farm.running else .34
	last_step_surface=footstep_surface();step_variant=(step_variant+1)%3
	var key="step-"+last_step_surface+"-"+str(step_variant+1)
	if not sound_cache.has(key):sound_cache[key]=load("res://assets/audio/sfx-"+key+".wav")
	steps.stream=sound_cache[key];steps.pitch_scale=[.985,1.015,1.0][step_variant]
	step_count+=1;start_player(steps)
static func menu(f) -> void:
	f.close_dialogue();var c=f.make_modal("Music & sound");f.dialogue_panel.get_child(0).offset_top=-minf(460,f.get_viewport_rect().size.y-28)
	f.dialogue_text.text="Turn music and sound effects on or off, or adjust their volume."
	f.dialogue_text.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=180;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;c.add_child(scroll)
	var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
	for entry in [["music_volume","Music",.45],["effects_volume","All effects",.65],["ambience_volume","Nature ambience",1.0],["footstep_volume","Footsteps",1.0]]:
		var switch:=CheckButton.new();preload("res://ButtonArt.gd").apply(switch);switch.text=entry[1]+" on";switch.add_theme_color_override("font_color",Color("493b2d"));switch.button_pressed=volume(f,entry[0],entry[2])>0;list.add_child(switch)
		for color_key in ["font_pressed_color","font_hover_color","font_hover_pressed_color"]: switch.add_theme_color_override(color_key,Color("493b2d"))
		var key:String=entry[0];var label:=Label.new();label.add_theme_color_override("font_color",Color("493b2d"));list.add_child(label)
		var slider:=HSlider.new();slider.name=key;slider.min_value=0;slider.max_value=100;slider.step=5;slider.value=volume(f,key,entry[2])*100;slider.custom_minimum_size=Vector2(250,44);list.add_child(slider)
		label.text="%s · %d%%" % [entry[1],slider.value]
		var title:String=entry[1]
		slider.value_changed.connect(func(value):
			var prefs=preferences(f)
			var previous=volume(f,key,entry[2])
			if value==0 and previous>0:prefs[key+"_before_mute"]=previous
			prefs[key]=value/100.0
			switch.set_pressed_no_signal(value>0)
			label.text="%s · %d%%" % [title,value]
			f.sound.apply_volumes())
		switch.toggled.connect(func(on):
			slider.value=100.0*volume(f,key+"_before_mute",entry[2]) if on else 0.0
			f.save_game(false))
		slider.drag_ended.connect(func(_changed): f.save_game(false))
	c.add_child(f.make_button("Back to Settings",func(): f.save_game(false);preload("res://PlayerComfort.gd").open_settings(f)))
func _exit_tree() -> void:
	for player in players+[effects,steps,ambience]:
		if is_instance_valid(player): player.stop();player.stream=null
	sound_cache.clear()

static func start_player(player:AudioStreamPlayer,offset:float=0.0) -> void:
	# Headless validation has no audio output; avoid queuing playback on its dummy mixer.
	if DisplayServer.get_name()!="headless": player.play(offset)
