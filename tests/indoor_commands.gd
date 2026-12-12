extends SceneTree
var farm
var commands
func _initialize():call_deferred("run")

func frames():
	for i in 3:await process_frame

func enter(room:String):
	farm.close_dialogue()
	if room=="Home":farm.enter_house()
	else:farm.enter_shop(room,true)
	farm.close_dialogue()
	farm.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames()

func press(button:Button):
	assert(button.is_visible_in_tree() and not button.disabled)
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.index=1;event.pressed=down;event.position=button.get_global_rect().get_center()
		root.push_input(event,true)
	await frames()

func choice(label:String)->Button:
	for item in farm.dialogue_panel.find_children("*","Button",true,false):
		if item.text==label and item.is_visible_in_tree():return item
	return null

func run():
	root.size=Vector2i(844,390)
	farm=load("res://Main.tscn").instantiate();root.add_child(farm);await process_frame
	farm.choose_character("boy");farm.close_dialogue();farm.set_physics_process(false)
	farm.clock_minutes=780;farm.interior_progress.story={"intro":true}
	commands=farm.phone_ui.indoor_commands
	await enter("General Store")
	assert(commands.people.get_global_rect().position.x==commands.primary.get_global_rect().position.x)
	assert(commands.get_global_rect().position.x>farm.get_viewport_rect().size.x*.75,"Actions stay in the thumb margin")
	assert(not commands.get_global_rect().intersects(farm.phone_ui.character_panel.get_global_rect()))
	assert(not commands.get_global_rect().intersects(farm.hud.get_node("CharacterButton").get_global_rect()))
	var doorway:Vector2=farm.player.position
	var coins:int=farm.coins
	assert(commands.primary.text=="Shop" and commands.activities.text=="Seed guide")
	await press(commands.primary)
	assert(farm.dialogue_open and farm.coins==coins and farm.player.position==doorway)
	farm.close_dialogue();await frames()
	await press(commands.activities)
	assert(farm.dialogue_text.text.contains("Turnips"))
	farm.clock_minutes=510
	await enter("Inn")
	# Two residents at the far wall. Both must be reachable without moving.
	var locals=commands.residents()
	assert(locals.size()>=2)
	farm.produce.Turnip=2;farm.held_gift="Turnip";await frames()
	await press(commands.people)
	assert(is_instance_valid(choice(locals[1].first_name)))
	await press(choice(locals[1].first_name))
	assert(farm.held_gift.is_empty() and farm.produce.Turnip==1)
	await enter("Town Hall");await press(commands.primary)
	await press(choice("Requests & volunteering"))
	assert(farm.dialogue_open and farm.player.position==farm.SHOP_ORIGIN+farm.ShopScript.ENTRY)
	await enter("Archive");farm.lost_item_stage=1;await frames()
	await press(commands.activities)
	assert(farm.lost_item_stage==2 and commands.activities.text=="Records")
	await enter("Mine");await press(commands.primary);await press(choice("Northeast · Iron"))
	assert(farm.ore_picked_days[1]==farm.day and farm.ore_basket.Iron==1)
	await enter("Greenhouse");farm.interior_progress.greenhouse=true
	await press(commands.primary);await press(choice("15 · Empty"))
	assert(farm.dialogue_open and is_instance_valid(choice("Plant Turnip")))
	await enter("Home")
	preload("res://PlayerComfort.gd").settings(farm).right_stick=true
	farm.layout_ui();await frames()
	assert(commands.position.x<farm.get_viewport_rect().size.x/4)
	assert(not commands.get_global_rect().intersects(farm.joystick.get_global_rect()))
	await press(commands.activities);await press(choice("Sleep"))
	assert(farm.confirming_sleep and not farm.sleep_in_progress)
	farm.cancel_sleep()
	await enter("School");await press(commands.exit_button)
	assert(farm.location=="town" and not commands.visible)
	print("PASS: phone touch commands from entry, purchases, seed guide, gift recipient, requests, wallet, ore, greenhouse bed, sleep confirmation, mirrored controls and return to town")
	quit()
