extends GridContainer
## Indoor actions share their handlers with the counter, furniture and residents.
const Rooms = preload("res://InteriorLife.gd")
const Buildings = preload("res://FarmBuildings.gd")
const Dog = preload("res://FarmDog.gd")
const Art = preload("res://ActionArt.gd")
const SERVICES = {
	"General Store":"Shop", "Ranch":"Livestock", "Veterinarian":"Animal care",
	"Blacksmith":"Tool upgrades", "Carpentry":"Farm upgrades", "Mountain Carpentry":"Farm upgrades",
	"Café":"Order food", "Restaurant":"Order food", "Inn":"Guest services", "Clinic":"Treatment",
	"Mountain Lodge":"Rest", "Onsen Resort":"Hot spring", "Tea Farmhouse":"Pack & brew",
	"Town Hall":"Town board", "Archive":"Library", "School":"Lessons"
}
const ACTIVITIES = {
	"Mountain Carpentry":"Plans", "Onsen Resort":"Bath guide", "Carpentry":"Plans", "General Store":"Seed guide",
	"Blacksmith":"Workshop", "Café":"Recipe book", "Inn":"Sketchbook", "Clinic":"Health notes",
	"Police Box":"Patrol log", "Fire Station":"Safety drill", "Archive":"Records",
	"Shrine Residence":"Festival prep", "Mountain Lodge":"Trail journal", "Tea Farmhouse":"Tea notebook",
	"Harbor Homes":"Mend nets", "Fishing Shop":"Catch journal", "Hiro Cabin":"Field notes"
}
var farm
var primary:Button
var people:Button
var activities:Button
var exit_button:Button

func setup(owner_farm):
	farm=owner_farm
	name="IndoorCommands"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	columns=2
	add_theme_constant_override("h_separation",6)
	add_theme_constant_override("v_separation",6)
	primary=tab(primary_action)
	preload("res://ButtonArt.gd").apply(primary,true)
	# The primary tab uses a dark green background. Lift the ink on its small icons.
	for state in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		primary.add_theme_color_override(state,Color(2.1,2.35,2.7))
	people=tab(people_action)
	activities=tab(activity_action)
	exit_button=tab(leave_room)
	hide()

func tab(action:Callable)->Button:
	var button=farm.make_button("",action)
	button.custom_minimum_size=Vector2(148,59)
	button.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_constant_override("icon_max_width",25)
	add_child(button)
	return button

func show_tab(button:Button,caption:String,icon:Texture2D):
	button.visible=not caption.is_empty()
	if button.visible:
		button.text=caption
		button.icon=icon
		button.accessibility_name=caption

func available()->bool:
	return (farm.inside_house or farm.location=="shop") and not (farm.dialogue_open or farm.paused_by_player or farm.choosing_character or farm.confirming_sleep or farm.sleep_in_progress) and farm.window_focused

func residents()->Array:
	var list=[]
	if farm.location=="shop":
		for npc in farm.shops[farm.shop_name].get_children():
			if npc.get_script()==preload("res://Npc.gd") and npc.visible:
				list.append(npc)
	return list

func refresh():
	visible=available()
	if not visible:return
	var room:String=farm.shop_name if not farm.inside_house else "Home"
	var caption:String=SERVICES.get(room,"")
	var extra=""
	var icon=preload("res://assets/ui-guide.svg")
	match room:
		"Home":
			caption="Storage";icon=Art.icon_for("storage");extra="At home"
		"General Store":icon=Art.icon_for("seeds")
		"Ranch","Veterinarian":icon=Art.symbol(3)
		"Town Hall":icon=preload("res://assets/ui-town-info.svg")
		"Barn":
			caption="Animal care";icon=Art.icon_for("animals")
		"Greenhouse":
			caption="Grow beds";icon=Art.icon_for("plant");extra="Refill water"
		"Mine":
			caption="Mine ore";icon=Art.icon_for("tools")
	if ACTIVITIES.has(room):extra=ACTIVITIES[room]
	if room=="Archive" and farm.lost_item_stage==1:extra="Lost wallet"
	show_tab(primary,caption,icon)
	var locals=residents()
	var verb="Talk" if farm.held_gift.is_empty() else "Give gift"
	show_tab(people,verb if not locals.is_empty() else "",Art.symbol(0 if farm.held_gift.is_empty() else 2))
	show_tab(activities,extra,Art.icon_for("water") if room=="Greenhouse" else preload("res://assets/ui-guide.svg"))
	show_tab(exit_button,"Downstairs" if room=="Upper Floor" else "Leave",Art.symbol(6))
	var view=farm.get_viewport_rect().size
	var inset=farm.hud_insets(view)
	var mirrored=preload("res://PlayerComfort.gd").settings(farm).get("right_stick",false)
	# Reserve clearance for the top status panel and the Bag/Menu row.
	var action_count=int(primary.visible)+int(people.visible)+int(activities.visible)+1
	var available_height=view.y-inset.y-inset.w-152
	# Keep the bath ticket sign visible beside the pool.
	var over_counter=room=="Onsen Resort" and not mirrored and action_count==4
	var layout_columns=1 if action_count*65<=available_height and not over_counter else 2
	if columns!=layout_columns:
		columns=layout_columns
	size=get_combined_minimum_size()
	position=Vector2(inset.x if mirrored else view.x-inset.z-size.x,view.y-inset.w-70-size.y)

func can_use(rest:bool=false)->bool:
	if not available():return false
	if farm.WeatherLife.forecast(farm.day)=="Hurricane" and not rest:
		farm.say("Hurricane: rest in bed until tomorrow.")
		return false
	return true

func primary_action():
	if not can_use():return
	if farm.inside_house:
		farm.open_storage()
		return
	match farm.shop_name:
		"Barn":preload("res://EverydayLife.gd").care_board(farm)
		"Greenhouse":select_bed()
		"Mine":select_rock()
		_:farm.open_service(farm.shop_name)

func people_action():
	if not can_use():return
	var locals=residents()
	if locals.size()==1:
		farm.start_conversation(locals[0]);return
	if locals.is_empty():return
	var column=picker("Talk to" if farm.held_gift.is_empty() else "Give "+str(farm.held_gift)+" to")
	for resident in locals:
		column.add_child(farm.make_button(resident.first_name,select_person.bind(resident)))
	back(column)

func select_person(resident):
	farm.close_dialogue()
	if is_instance_valid(resident) and residents().has(resident):farm.start_conversation(resident)
	else:farm.say("They just stepped out.")

func picker(title:String):
	var column=farm.make_modal(title)
	farm.limit_modal_width(635)
	farm.dialogue_text.hide()
	return column

func back(column):
	column.add_child(farm.make_button("Back",farm.close_dialogue))

func home_option(column,title:String,action:Callable):
	var button=farm.make_button(title,func():
		farm.close_dialogue()
		if can_use(title=="Sleep"):action.call())
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_child(button)

func activity_action():
	if not can_use(farm.inside_house):return
	if farm.inside_house:
		var column=picker("At home")
		var grid=GridContainer.new()
		grid.columns=2
		column.add_child(grid)
		home_option(grid,"Calendar",farm.open_calendar)
		home_option(grid,"Weather forecast",preload("res://HomeWeather.gd").show_forecast.bind(farm))
		if int(farm.interior_progress.get("home",0))>=2:
			home_option(grid,"Cook",preload("res://RecipeBook.gd").book.bind(farm))
		if Dog.owned(farm) and Dog.home_area(farm.day,farm.clock_minutes)=="house":
			home_option(grid,"Dog care",Dog.menu.bind(farm))
		if farm.interior_progress.get("second_story",false):
			home_option(grid,"Upstairs",farm.enter_shop.bind("Upper Floor"))
		home_option(grid,"Sleep",farm.offer_sleep)
		back(column)
	elif farm.shop_name=="Greenhouse":
		Buildings.open_cistern(farm)
	elif farm.shop_name=="Archive" and farm.lost_item_stage==1:
		farm.collect_wallet()
	elif Rooms.ACTIVITIES.has(farm.shop_name):
		Rooms.open_room(farm,farm.shop_name)

func select_bed():
	var column=picker("Greenhouse beds")
	var grid=GridContainer.new()
	grid.columns=5
	column.add_child(grid)
	var beds=Buildings.greenhouse(farm)
	for i in beds.size():
		var status:String=["Empty","Water","Watered","Harvest"][beds[i].stage]
		var button=farm.make_button("%d · %s" % [i+1,status],Buildings.show_bed.bind(farm,i))
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(button)
	back(column)

func select_rock():
	var column=picker("Ore deposits")
	for i in farm.MINE_SPOTS.size():
		var mineral="Copper" if i%2==0 else "Iron"
		var exhausted=farm.ore_picked_days[i]>=farm.day
		var caption="%s · %s" % [["Northwest","Northeast","Southwest","Southeast"][i],mineral]
		var button=farm.make_button(caption+(" · Worked" if exhausted else ""),extract_ore.bind(i))
		button.disabled=exhausted
		column.add_child(button)
	back(column)

func extract_ore(index:int):
	farm.close_dialogue()
	farm.mine_ore(index)

func leave_room():
	if not can_use():return
	if farm.inside_house:farm.leave_house()
	else:farm.leave_shop()
