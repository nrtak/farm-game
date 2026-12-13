extends Node
var farm
var speech: Button
var speaker:Node2D
var clock: Label
var indoor_commands=preload("res://IndoorCommands.gd").new()
var held: Button
var held_art
var tools_button:Button
var thumb_layout:=preload("res://ThumbMenu.gd").enabled()
var displayed_item := ""
var minimap:Control
var route_tab:Button
var character_panel:Panel
var avatar:TextureRect
var avatar_frame=AtlasTexture.new()
func setup(f):
	farm=f;process_priority=1100
	f.hud.add_child(indoor_commands);indoor_commands.setup(f)
	var track=StyleBoxFlat.new();track.bg_color=Color("d4c59e");track.set_corner_radius_all(4)
	f.health_bar.add_theme_stylebox_override("background",track)
	minimap=preload("res://WorldMiniMap.gd").new();minimap.farm=f;f.hud.add_child(minimap)
	character_panel=Panel.new();character_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;character_panel.add_theme_stylebox_override("panel",f.parchment());f.hud.add_child(character_panel);f.hud.move_child(character_panel,0)
	avatar=TextureRect.new();avatar.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;avatar.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;avatar.mouse_filter=Control.MOUSE_FILTER_IGNORE;character_panel.add_child(avatar)

	speech=f.make_button("Talk",talk_to_neighbor);f.hud.add_child(speech);speech.custom_minimum_size=Vector2(126,62)
	speech.add_theme_constant_override("icon_max_width",34)
	speech.add_theme_font_size_override("font_size",20)
	speech.hide()
	if thumb_layout:
		tools_button=f.make_button("Tools",open_tools);f.hud.add_child(tools_button)
		route_tab=f.make_button("Map",f.open_map)
		route_tab.icon=preload("res://PlayerComfort.gd").menu_icon(3)
		route_tab.accessibility_name="Open world map"
		f.hud.add_child(route_tab)
		var paper=preload("res://ButtonArt.gd").panel()
		paper.bg_color=Color("fff5dcf4")
		paper.border_color=Color("a88253")
		paper.set_corner_radius_all(13)
		f.date_label.add_theme_stylebox_override("normal",paper)
		character_panel.add_theme_stylebox_override("panel",paper)
		f.date_label.add_theme_color_override("font_color",Color("294f40"))
		f.pocket_label.add_theme_color_override("font_color",Color("294f40"))
	clock=Label.new();clock.add_theme_font_size_override("font_size",20);clock.add_theme_color_override("font_color",Color("493b2d"));clock.add_theme_stylebox_override("normal",f.parchment());f.hud.add_child(clock)
	held_art=preload("res://ItemMoment.gd").new();held_art.show_caption=false;held_art.scale=Vector2.ONE*.55;f.hud.add_child(held_art)
	held=f.make_button("",func(): f.held_gift="");f.hud.add_child(held)
func _process(_delta):
	if farm==null:return
	var f=farm
	f.date_label.text="%s %d · Year %d\n%s%s" % [f.SEASONS[int((f.day-1)/28)%4],(f.day-1)%28+1,int((f.day-1)/112)+1,"Ⅱ " if f.inside_house or f.location=="shop" else "",f.clock_text()]
	var font=f.date_label.get_theme_font("font")
	var text_width=font.get_string_size(f.date_label.text.split("\n")[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f.date_label.get_theme_font_size("font_size")).x
	f.date_label.size=Vector2(text_width+(70 if thumb_layout else 28),64)
	clock.hide()
	f.weather_icon.position=f.date_label.position+Vector2(text_width+31,19) if thumb_layout else f.date_label.position+Vector2(text_width+36,10)
	var bag=f.hud.get_node("CharacterButton")
	var panel_width=220.0
	character_panel.position=Vector2(f.get_viewport_rect().size.x-panel_width-24,100);character_panel.size=Vector2(panel_width,72)
	character_panel.visible=not f.dialogue_open and not f.choosing_character
	f.pocket_label.visible=character_panel.visible
	avatar.hide()
	# The farmer sprite already holds the current walk-frame region.
	if f.farmer.region_enabled:
		avatar_frame.atlas=f.farmer.texture;avatar_frame.region=f.farmer.region_rect;avatar.texture=avatar_frame
	bag.position=character_panel.position+Vector2(136,8);bag.size=Vector2(76,48)
	f.pocket_label.position=character_panel.position+Vector2(14,10);f.pocket_label.size=Vector2(116,28)
	f.health_bar.position=character_panel.position+Vector2(14,46);f.health_bar.size=Vector2(108,8)
	f.health_label.show();f.health_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);f.health_label.position=Vector2(0,9);f.health_label.size=Vector2(108,13);f.health_label.add_theme_font_size_override("font_size",10)
	f.health_bar.tooltip_text="Energy %d / 100" % int(f.health)
	var map=f.hud.get_node("MapButton");map.hide()
	minimap.position=Vector2(f.date_label.position.x,132);minimap.size=Vector2(145,115)
	minimap.visible=character_panel.visible and not f.inside_house and f.location!="shop"
	var pin:String=preload("res://PlayerComfort.gd").settings(f).get("pin","")
	f.quest_label.visible=not pin.is_empty() and not f.dialogue_open and not f.choosing_character and not f.sleep_in_progress
	if f.quest_label.visible:
		f.quest_label.text=pin;f.quest_label.max_lines_visible=1;f.quest_label.clip_text=true
		f.quest_label.position=f.date_label.position+Vector2(0,f.date_label.size.y+8)
		f.quest_label.size=Vector2(minf(360,f.get_viewport_rect().size.x-f.quest_label.position.x-24),f.quest_label.get_minimum_size().y)
		minimap.position.y=maxf(132,f.quest_label.get_global_rect().end.y+8)
	var action:String=f.interaction_action()
	if action in ["talk","talk_region","talk_shop"] or f.action_button.disabled:f.action_button.hide()
	if f.location=="farm" and action=="" and f.repeating_tool<0:
		if f.nearest<0 or (f.plots[f.nearest].stage==2 and f.tool_origin==Vector2.INF and not preload("res://PlayerComfort.gd").settings(f).get("manual_tools",false)):
			f.action_button.hide()
	var quiet=action in ["","talk","talk_region","talk_shop","service","regional_door","enter","leave","return_town","historic","north","west","east","town","road"]
	if quiet and f.toast_time<=0 and not f.paused_by_player and f.health>=25:f.message_label.hide()
	held.visible=not f.held_gift.is_empty() and not f.dialogue_open and not f.choosing_character and not f.paused_by_player and f.window_focused
	held.text="Holding: "+f.held_gift+"  ×";held.position=Vector2((f.get_viewport_rect().size.x-230)/2,70);held.size=Vector2(230,42)

	if thumb_layout:layout_thumb_controls(f,bag)
	held_art.visible=held.visible
	if held_art.visible:
		if displayed_item!=f.held_gift:held_art.show_item(f.held_gift);displayed_item=f.held_gift
		held_art.position=f.get_viewport().canvas_transform*f.player.position+Vector2(20,-40)
	indoor_commands.refresh()
	if indoor_commands.visible:f.action_button.hide()
	speaker=nearby_speaker(action)
	speech.visible=is_instance_valid(speaker)
	if speech.visible:place_speech()

func nearby_speaker(action:String)->Node2D:
	var f=farm
	if f.dialogue_open or f.choosing_character or f.paused_by_player or f.sleep_in_progress or f.confirming_sleep or not f.window_focused:return null
	# The indoor service buttons still work even when a visitor stands by the till.
	if f.location=="shop" and not f.inside_house:
		return f.shops[f.shop_name].nearest_resident(f.player.position-f.SHOP_ORIGIN)
	if action=="talk":return f.town.nearest_npc(f.player.position-f.TOWN_ORIGIN)
	if action=="talk_region":return f.regions[f.location].nearest_npc(f.player.position-f.REGION_ORIGINS[f.location])
	return null

func place_speech():
	var giving=farm.held_gift!=""
	speech.text="Give gift" if giving else "Talk"
	speech.tooltip_text=("Give "+farm.held_gift+" to " if giving else "Talk to ")+speaker.first_name
	speech.accessibility_name=speech.tooltip_text
	speech.icon=preload("res://ActionArt.gd").symbol(2 if giving else 0)
	speech.size=speech.get_combined_minimum_size()
	var view=farm.get_viewport_rect().size
	var margin=farm.hud_insets(view)
	var actor=speaker.sprite.get_global_transform_with_canvas()*speaker.sprite.get_rect()
	var farmer=farm.farmer.get_global_transform_with_canvas()*farm.farmer.get_rect()
	var above=Vector2(actor.get_center().x-speech.size.x*.5,actor.position.y-speech.size.y-34)
	var side=actor.position.y+8
	var best=INF
	for anchor in [above,Vector2(actor.end.x+12,side),Vector2(actor.position.x-speech.size.x-12,side),Vector2(above.x,actor.end.y+6)]:
		var point=anchor.clamp(Vector2(margin.x,margin.y),view-Vector2(margin.z,margin.w)-speech.size)
		var box=Rect2(point,speech.size)
		var cost=point.distance_to(anchor)
		if box.intersects(actor) or box.intersects(farmer):cost+=500
		for hud_item in [indoor_commands,farm.joystick,character_panel,farm.date_label,minimap,held,route_tab,tools_button,farm.hud.get_node("GuideButton"),farm.hud.get_node("CharacterButton")]:
			if is_instance_valid(hud_item) and hud_item.visible and box.intersects(hud_item.get_global_rect()):cost+=1000
		if cost<best:
			best=cost
			speech.position=point.round()
		if best==0:break

func talk_to_neighbor():
	if not speech.visible or not is_instance_valid(speaker):return
	if nearby_speaker(farm.interaction_action())!=speaker:return
	if farm.location=="shop":
		if indoor_commands.can_use():farm.start_conversation(speaker)
	else:farm.interact()

func layout_thumb_controls(f,bag):
	var view=f.get_viewport_rect().size
	var insets=f.hud_insets(view)
	var right=view.x-insets.z
	var bottom=view.y-insets.w
	var active=not f.dialogue_open and not f.choosing_character and not f.sleep_in_progress
	var mirrored=preload("res://PlayerComfort.gd").settings(f).get("right_stick",false)
	var menu=f.hud.get_node("GuideButton")
	menu.text="Menu"
	menu.position=Vector2(right-100,bottom-60)
	menu.size=Vector2(100,60)
	menu.visible=active and not f.paused_by_player
	bag.position=Vector2(right-201,bottom-60)
	bag.size=Vector2(94,60)
	bag.visible=menu.visible
	var pause=f.hud.get_node("PauseButton")
	pause.visible=active and f.paused_by_player
	pause.position=menu.position
	pause.size=menu.size
	f.hud.get_node("SaveButton").hide()
	character_panel.size.x=132
	character_panel.position.x=right-character_panel.size.x
	character_panel.position.y=insets.y
	f.pocket_label.position=character_panel.position+Vector2(14,7)
	f.health_bar.position=character_panel.position+Vector2(14,40)
	var action_bottom=menu.position.y-8
	f.action_button.position.y=action_bottom-f.action_button.size.y
	if mirrored:
		f.joystick.position.y=action_bottom-f.joystick.size.y
		f.action_button.position.x=insets.x
	f.tool_bar.hide()
	var in_fields=f.location=="farm" and (f.nearest>=0 or Rect2(720,770,1490,870).has_point(f.player.position))
	tools_button.visible=menu.visible and in_fields and not f.inside_house and not preload("res://AnimalPasture.gd").BOUNDS.grow(80).has_point(f.player.position)
	var full_map=preload("res://PlayerComfort.gd").settings(f).get("show_minimap",false)
	var outside=menu.visible and not f.inside_house and f.location!="shop"
	route_tab.visible=outside and not full_map
	route_tab.position=Vector2(f.date_label.get_global_rect().end.x+6,insets.y)
	route_tab.size=Vector2(102,f.date_label.size.y)
	minimap.visible=outside and full_map
	if minimap.visible:
		minimap.position.y=maxf(f.date_label.get_global_rect().end.y+8,f.quest_label.get_global_rect().end.y+5 if f.quest_label.visible else 0)
		var free_height=bottom-245-minimap.position.y if tools_button.visible and not mirrored else bottom-175-minimap.position.y
		if free_height<72 or held.visible:
			minimap.hide();route_tab.show()
		else:minimap.size=Vector2(1.26,1)*minf(free_height,115)
	tools_button.position=Vector2(insets.x,bottom-237 if not mirrored else bottom-60)
	tools_button.size=Vector2(116,60)
	tools_button.icon=preload("res://ActionArt.gd").icon_for(["Seeds","Water","Harvest"][f.selected_tool])
	if held.visible:
		var free_left=route_tab.get_global_rect().end.x if route_tab.visible else f.date_label.get_global_rect().end.x
		held.position=Vector2((free_left+character_panel.position.x-held.size.x)*.5,insets.y+4)
		if held.position.x<free_left+5:held.position=Vector2((view.x-held.size.x)*.5,insets.y+82)
	if f.festival_button.visible:f.festival_button.position=Vector2(right-160,bottom-206)

var flash:Tween
func confirm_work():
	if not preload("res://PlayerComfort.gd").settings(farm).get("no_haptics",false) and OS.get_name() in ["iOS","Android"]:
		Input.vibrate_handheld(22)
	if flash and flash.is_valid():flash.kill()
	farm.action_button.self_modulate=Color(1.45,1.42,1.16)
	flash=create_tween()
	flash.tween_property(farm.action_button,"self_modulate",Color.WHITE,.22)

func open_tools():
	var f=farm
	if f.dialogue_open:return
	var c=f.make_modal("Farm tools")
	f.dialogue_text.text="Tap for one bed. Hold to tend nearby beds with the same tool."
	for index in range(3):
		var label=["Seeds","Watering can","Harvest"][index]
		c.add_child(f.make_button(label,func():
			f.close_dialogue()
			f.select_tool(index)
			if index==0:f.open_seed_picker()))
	c.add_child(f.make_button("Back",f.close_dialogue))
