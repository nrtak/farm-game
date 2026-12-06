extends Node
var farm
var speech: Button
var clock: Label
var held: Button
var held_art
var tools_button:Button
var thumb_layout:=preload("res://ThumbMenu.gd").enabled()
var displayed_item := ""
var minimap:Control
var character_panel:Panel
var avatar:TextureRect
var avatar_frame=AtlasTexture.new()
func setup(f):
	farm=f;process_priority=1100
	var bag=f.hud.get_node("CharacterButton")
	var flat=StyleBoxFlat.new();flat.bg_color=Color("e8d4a7");flat.set_corner_radius_all(8)
	bag.add_theme_stylebox_override("normal",flat)
	var active=flat.duplicate();active.bg_color=Color("d9bd84")
	bag.add_theme_stylebox_override("hover",active);bag.add_theme_stylebox_override("pressed",active)
	var track=StyleBoxFlat.new();track.bg_color=Color("d4c59e");track.set_corner_radius_all(4)
	f.health_bar.add_theme_stylebox_override("background",track)
	minimap=preload("res://WorldMiniMap.gd").new();minimap.farm=f;f.hud.add_child(minimap)
	character_panel=Panel.new();character_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;character_panel.add_theme_stylebox_override("panel",f.parchment());f.hud.add_child(character_panel);f.hud.move_child(character_panel,0)
	avatar=TextureRect.new();avatar.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;avatar.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;avatar.mouse_filter=Control.MOUSE_FILTER_IGNORE;character_panel.add_child(avatar)

	speech=f.make_button("Talk",talk_to_neighbor);f.hud.add_child(speech);speech.custom_minimum_size=Vector2(154,72)
	if thumb_layout:
		tools_button=f.make_button("Tools",open_tools);f.hud.add_child(tools_button)
	clock=Label.new();clock.add_theme_font_size_override("font_size",20);clock.add_theme_color_override("font_color",Color("493b2d"));clock.add_theme_stylebox_override("normal",f.parchment());f.hud.add_child(clock)
	held_art=preload("res://ItemMoment.gd").new();held_art.show_caption=false;held_art.scale=Vector2.ONE*.55;f.hud.add_child(held_art)
	held=f.make_button("",func(): f.held_gift="");f.hud.add_child(held)
func _process(_delta):
	if farm==null:return
	var f=farm
	f.date_label.text="%s %d · Year %d\n%s%s" % [f.SEASONS[int((f.day-1)/28)%4],(f.day-1)%28+1,int((f.day-1)/112)+1,"Ⅱ " if f.inside_house or f.location=="shop" else "",f.clock_text()]
	var font=f.date_label.get_theme_font("font")
	var text_width=font.get_string_size(f.date_label.text.split("\n")[0],HORIZONTAL_ALIGNMENT_LEFT,-1,f.date_label.get_theme_font_size("font_size")).x
	f.date_label.size=Vector2(text_width+28,64)
	clock.hide()
	f.weather_icon.position=f.date_label.position+Vector2(text_width+36,10)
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
	var npc
	if action=="talk":npc=f.town.nearest_npc(f.player.position-f.TOWN_ORIGIN)
	elif action=="talk_region":npc=f.regions[f.location].nearest_npc(f.player.position-f.REGION_ORIGINS[f.location])
	elif action=="talk_shop":npc=f.shops[f.shop_name].nearest_resident(f.player.position-f.SHOP_ORIGIN)
	speech.visible=is_instance_valid(npc) and not f.dialogue_open and not f.choosing_character and not f.paused_by_player and not f.sleep_in_progress and f.window_focused
	if speech.visible:
		var view=f.get_viewport_rect().size
		var insets=f.hud_insets(view)
		var above_stick=160 if preload("res://PlayerComfort.gd").settings(f).get("right_stick",false) else 0
		var verb="Talk to " if f.held_gift.is_empty() else "Give to "
		speech.text=npc.first_name
		speech.tooltip_text=verb+npc.first_name
		speech.accessibility_name=speech.tooltip_text
		speech.icon=preload("res://ActionArt.gd").symbol(0 if f.held_gift.is_empty() else 2)
		speech.add_theme_constant_override("icon_max_width",40)
		speech.size=speech.get_combined_minimum_size()
		speech.position=Vector2(view.x-insets.z-speech.size.x,view.y-insets.w-128-above_stick)
	if action in ["talk","talk_region","talk_shop"] or f.action_button.disabled:f.action_button.hide()
	var quiet=action in ["","talk","talk_region","talk_shop","service","regional_door","enter","leave","return_town","historic","north","west","east","town","road"]
	if quiet and f.toast_time<=0 and not f.paused_by_player and f.health>=25:f.message_label.hide()
	held.visible=not f.held_gift.is_empty() and not f.dialogue_open and not f.choosing_character and not f.paused_by_player and f.window_focused
	held.text="Holding: "+f.held_gift+"  ×";held.position=Vector2((f.get_viewport_rect().size.x-230)/2,70);held.size=Vector2(230,42)

	if thumb_layout:layout_thumb_controls(f,bag)
	held_art.visible=held.visible
	if held_art.visible:
		if displayed_item!=f.held_gift:held_art.show_item(f.held_gift);displayed_item=f.held_gift
		held_art.position=f.get_viewport().canvas_transform*f.player.position+Vector2(20,-40)
func talk_to_neighbor():
	if speech.visible and farm.interaction_action() in ["talk","talk_region","talk_shop"]:
		farm.interact()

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
	f.pocket_label.position=character_panel.position+Vector2(14,10)
	f.health_bar.position=character_panel.position+Vector2(14,46)
	var action_bottom=menu.position.y-8
	f.action_button.position.y=action_bottom-f.action_button.size.y
	if mirrored:
		f.joystick.position.y=action_bottom-f.joystick.size.y
		f.action_button.position.x=insets.x
	if speech.visible:
		var talk_bottom=f.joystick.position.y-8 if mirrored else action_bottom
		speech.position.y=talk_bottom-speech.size.y
	f.tool_bar.hide()
	tools_button.visible=menu.visible and f.location=="farm" and not f.inside_house and not preload("res://AnimalPasture.gd").BOUNDS.grow(80).has_point(f.player.position)
	tools_button.position=Vector2(insets.x,bottom-237 if not mirrored else bottom-60)
	tools_button.size=Vector2(96,60)
	if held.visible:
		held.position=Vector2(insets.x,bottom-300)
	if f.festival_button.visible:f.festival_button.position=Vector2(right-160,bottom-206)

func open_tools():
	var f=farm
	if f.dialogue_open:return
	var c=f.make_modal("Farm tools")
	f.dialogue_text.hide()
	for index in range(3):
		var label=["Seeds","Watering can","Harvest"][index]
		c.add_child(f.make_button(label,func():
			f.close_dialogue()
			f.select_tool(index)
			if index==0:f.open_seed_picker()))
	c.add_child(f.make_button("Back",f.close_dialogue))
