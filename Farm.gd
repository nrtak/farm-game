extends Node2D

const WORLD := Vector2(3000, 2000)
const GROW_SECONDS := 12.0 # Legacy save compatibility only.
const CROPS = preload("res://CropCatalog.gd").CROPS
const Yard = preload("res://FarmYard.gd")
const SHIPPING_BOX := Yard.SHIPPING
const ResourceSites = preload("res://FarmResources.gd")
const SHIPPING_BASE := Yard.SHIPPING_BASE
const BARN_DOOR := Yard.BARN_DOOR
var resources: Node2D
var selected_crop := "Turnip"
var action_crop_icons:Dictionary={}
var extra_seeds := preload("res://CropCatalog.gd").empty_stock()
var produce := preload("res://CropCatalog.gd").empty_stock()
var shipping_queue := preload("res://CropCatalog.gd").empty_stock()
const SPEED := 200.0
const RUN_SPEED := 340.0
var SAVE_FILE := "user://draft_save.json"
const TownScript = preload("res://Town.gd")
const RoadScript = preload("res://SouthRoad.gd")
const TOWN_ORIGIN := Vector2(-528.31845, -2277.64101)
const ROAD_ORIGIN := Vector2(9000, 0)
const FARM_EXIT := Vector2(1485, 140)
const RegionScript = preload("res://Region.gd")
const Cast = preload("res://Cast.gd")
const CharacterScenes = preload("res://CharacterScenes.gd")
var outdoor_footprints := {}
var outdoor_search_bounds := {}
const REGION_ORIGINS := {"tea": Vector2(2278.50198,-2835.46060), "harbor": Vector2(-1869.26587,-1473.35884), "mountain": Vector2(678.50198,-3060.46060), "historic": Vector2(-921.49802,-3058.46230), "waterfall":Vector2(24000,0)}
var regions: Dictionary = {}
const ShopScript = preload("res://ShopInterior.gd")
var SHOP_ORIGIN := Vector2(24000, 0)
var shops: Dictionary = {}
var polish: Node2D
var shop_name := ""
var lost_item_stage := 0
var tea_delivery_stage := 0
var pending_request := ""
var mine_lesson_seen := false
var ore_basket := {"Copper": 0, "Iron": 0}
var ore_shipping := {"Copper": 0, "Iron": 0}
var ore_picked_days := [0, 0, 0, 0]
const ORE := {"Copper": 30, "Iron": 50}
const MINE_SPOTS := [Vector2(300, 395), Vector2(800, 395), Vector2(300, 595), Vector2(800, 595)]
var tea_lesson_seen := false
var tea_leaves := 0
var packed_tea := 0
var tea_shipping := 0
const NORTH_TEA_START := 3
const TEA_SPOTS := [Vector2(500,550),Vector2(710,550),Vector2(920,550),Vector2(237,115),Vector2(245,230),Vector2(253,345)]
var tea_picked_days: Array = TEA_SPOTS.map(func(_spot):return 0)
const FISH := {"Sardine": 12, "Mackerel": 25, "Sea Bream": 40}
const FISHING_SPOTS := [Vector2(600,865),Vector2(600,965)]
var fish_basket := {"Sardine": 0, "Mackerel": 0, "Sea Bream": 0}
var fish_shipping := {"Sardine": 0, "Mackerel": 0, "Sea Bream": 0}
var fishing_active := false
var fishing_elapsed := 0.0
var fish_catches := 0
var fishing_quest_stage := 0
const REGIONAL_ROOMS := {"Onsen Resort":["mountain",Vector2(615,445)],"Mountain Lodge":["mountain",Vector2(1073,480)],"Mine":["mountain",Vector2(1380,205)],"Tea Farmhouse":["tea",Vector2(685,325)],"Fishing Shop":["harbor",Vector2(660,200)],"Harbor Homes":["harbor",Vector2(1080,200)],"Shrine Residence":["historic",Vector2(1440,363)]}
var quest_label: Label
var hud_elapsed := 0.0
var draw_elapsed := 0.0
var health_fill: StyleBoxFlat
var scene_steps: Array = []
var scene_step := 0
var scene_actors: Array = []
var relationship_moment: Node
var active_scene := ""
var seen_scenes: Array = []
var interior_progress: Dictionary = {}
var farm_visitor: Node2D
var tea_challenge_button: Button
const Traditions = preload("res://VillageTraditions.gd")
const Stewardship = preload("res://Stewardship.gd")
const InteriorLife = preload("res://InteriorLife.gd")
const BarnLife = preload("res://BarnLife.gd")
const FarmBuildings = preload("res://FarmBuildings.gd")
const WeatherLife = preload("res://WeatherLife.gd")
var festival_active := false
var festival_elapsed := 0.0
var current_festival: Dictionary = {}
var festival_center := Vector2(1200,910)
var festival_origin := TOWN_ORIGIN
var festival_people: Array = []
var festival_years: Array = []
var scheduled_gathering := false
var festival_button: Button
var battery_saver := true
var location := "farm"
var town: Node2D
var road: Node2D
var dialogue_open := false
var dialogue_panel: Control
var talking_npc: Node2D
var dialogue_lines: Array = []
var dialogue_index := 0
var dialogue_text: Label
var seeds := 5
var tool_level := 0
var pick_level := 0
var harvest_level := 0
var rain_overlay: Control
var friendship: Dictionary = {"Seira": 0, "Shohei": 0, "Akira": 0, "Taro": 0}
var talked_on_day: Dictionary = {}
var running := false
const MAP_SCALE := 1.953125
const PLAYER_RADIUS := 12.0
const FarmhouseScene = preload("res://Farmhouse.tscn")
const InteriorScene = preload("res://FarmhouseInterior.tscn")
const ROOM_ORIGIN := Vector2(3000, 0)
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
var held_gift := ""
var perspective: Node2D
var outdoor_world: Node2D
var season_scenery = preload("res://SeasonScenery.gd").new()
var wildlife: Node2D
var door_retry := 0.0
var farmhouse: Node2D
var interior: Node2D
var inside_house := false
var day := 1
const WAKE_MINUTE := 360.0
const LATE_MINUTE := 1260.0
const MAX_HEALTH := 100.0
const WORK_COSTS := [2.0, 2.0, 3.0]
var sound
var save_loaded := false
var clock_minutes := WAKE_MINUTE
var health := MAX_HEALTH
var paused_by_player := false
var window_focused := true
var health_bar: ProgressBar
var health_label: Label
var sleep_prompt: Control
var confirming_sleep := false
var sleep_in_progress := false
var sleep_sequence: Node2D
var onsen_sequence: Control
var recovering_launch := false
var game_ready := false
# Coordinates follow the visible silhouettes on the 1536 x 1024 map.
const FARM_BOUNDS := Rect2(100, 0, 2800, 2000)
const RIVER_NORTH_BANK := [Vector2(0,935),Vector2(220,925),Vector2(480,940),Vector2(740,930),Vector2(1000,925),Vector2(1250,940),Vector2(1536,930)]
const RIVER_SOUTH_BANK := [Vector2(1536,1002),Vector2(1390,1010),Vector2(1240,1024),Vector2(1100,1016),Vector2(970,1002),Vector2(780,1018),Vector2(630,1030),Vector2(480,1015),Vector2(360,1005),Vector2(210,1019),Vector2(0,1012)]
const RIVER_OUTLINE := RIVER_NORTH_BANK + RIVER_SOUTH_BANK
var yard_solids := [
    RIVER_OUTLINE
]
const JoystickScript = preload("res://Joystick.gd")
var item_moment: Node2D
var pickup_time := 0.0
var stored_items := {"Turnip": 0, "Potato": 0, "Strawberry": 0, "Sardine": 0, "Mackerel": 0, "Sea Bream": 0, "Copper": 0, "Iron": 0, "Tea leaves": 0, "Tea packets": 0, "Milk":0, "Goat milk":0, "Wool":0, "Egg":0}
const STORAGE_GROUPS := {"Crops": ["Turnip", "Potato", "Strawberry", "Pea", "Tomato", "Corn", "Cucumber", "Watermelon", "Carrot", "Sweet Potato", "Eggplant", "Pumpkin", "Winter Radish", "Kale", "Leek", "Crown Artichoke", "Golden Melon", "Giant Pumpkin", "Snow Cauliflower"], "Fish": ["Sardine", "Mackerel", "Sea Bream"], "Ore": ["Copper", "Iron"], "Tea": ["Tea leaves", "Tea packets"], "Animals":["Milk","Goat milk","Wool","Egg"]}
var backpack_level := 0
const BACKPACK_SIZES := [12, 24, 48]
const BACKPACK_PRICES := [300, 900]
var player: CharacterBody2D
var camera: Camera2D
var farmer: Sprite2D
const STRIDE_DISTANCE := 24.0
var active_texture: Texture2D
var side_offsets: Array[Vector2] = []
var walk_distance := 0.0
var front_scale := 1.0
var character_choice := "boy"
var choosing_character := false
var character_picker: Control
var walk_regions: Array[Rect2] = []
var walk_clock := 0.0
var walk_frame := -2
var facing_direction := 0
var joystick: Control
var phone_ui
var hud: Control
var weather_icon: TextureRect
var pocket_label: Label
var date_label: Label
var message_label: Label
var shown_entrance := ""
var action_right_edge := 0.0
var action_button: Button
var tool_bar: HBoxContainer
var plots: Array[Dictionary] = []
var grass: Array[Vector2] = []
var selected_tool := 0
var tool_origin := Vector2.INF
var repeating_tool := -1
var consumed_hold := false
var coins := 500
var harvests := 0
var toast := "Welcome home. Plant a seed, then water it."
var toast_time := 5.0
var save_time := 0.0
var nearest := -1
var tool_buttons: Array[Button] = []
var rocks := [Vector2(430, 810), Vector2(1410, 770), Vector2(1640, 1230)]

func _enter_tree() -> void:
	if "--preview-painted-highlands" in OS.get_cmdline_user_args():preload("res://world/overhead/HighlandsPreview.gd").configure_profile(self)

static func session_save_path(default_path:String)->String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test-session="):
			return "user://test_"+argument.trim_prefix("--test-session=").validate_filename()+".json"
	return default_path

func _ready() -> void:
	for crop_name in CROPS:stored_items[crop_name]=0
	var release:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/build_info.json"))
	get_window().title="Tea Blossom Hills — %s · v%s (%s)" % [release.edition,release.version,release.build]
	SAVE_FILE=session_save_path(SAVE_FILE)
	recovering_launch=FileAccess.file_exists(SAVE_FILE+".starting")
	var startup_marker := FileAccess.open(SAVE_FILE+".starting",FileAccess.WRITE)
	if startup_marker: startup_marker.store_string("Loading saved farm")
	get_tree().auto_accept_quit = false
	RenderingServer.set_default_clear_color(Color("77a5be"))
	outdoor_world = Node2D.new()
	outdoor_world.name = "OutdoorWorld"
	add_child(outdoor_world)
	farmhouse = FarmhouseScene.instantiate()
	outdoor_world.add_child(farmhouse)
	interior = InteriorScene.instantiate()
	interior.position = ROOM_ORIGIN
	interior.visible = false
	add_child(interior)
	town = TownScript.new()
	town.position = TOWN_ORIGIN
	town.visible = false
	add_child(town)
	road = RoadScript.new()
	road.position = ROAD_ORIGIN
	road.visible = false
	add_child(road)
	town.add_supporting_cast()
	for service in ["School", "Restaurant", "General Store", "Blacksmith", "Café", "Inn", "Clinic", "Town Hall", "Police Box", "Fire Station", "Archive", "Shrine Residence", "Mountain Lodge", "Tea Farmhouse", "Harbor Homes", "Fishing Shop", "Hiro Cabin", "Mine", "Carpentry", "Mountain Carpentry", "Onsen Resort", "Barn", "Greenhouse", "Upper Floor", "Ranch", "Veterinarian"]:
		var room := ShopScript.new()
		room.position = Vector2(24000 + shops.size() * 2000, 0)
		room.visible = false
		add_child(room)
		room.setup(service)
		shops[service] = room
	for key in REGION_ORIGINS:
		var area = preload("res://WaterfallClearing.gd").new() if key=="waterfall" else RegionScript.new()
		area.position = REGION_ORIGINS[key]
		area.visible = false
		add_child(area)
		var people: Array = []
		for person in Cast.REGION:
			if Cast.REGION[person] == key: people.append(person)
		area.setup(key, people)
		regions[key] = area
	for group in Cast.GROUPS:
		for person in group: friendship[person] = 0
	preload("res://FarmPlots.gd").fill(self,0)
	# The joined terrain owns the farm perimeter, including the open village edge.
	# The separate farmhouse scene owns its facade collision.
	# The original outlines are drawn in map pixels, utility bases are in world units.
	for base in [Yard.BARN_BASE, SHIPPING_BASE, ResourceSites.WELL_BASE]:
		var a:Vector2=base.position/MAP_SCALE
		var b:Vector2=base.end/MAP_SCALE
		yard_solids.append([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	for outline in yard_solids:
		var body := StaticBody2D.new()
		var collision := CollisionPolygon2D.new()
		collision.polygon = world_outline(outline)
		body.add_child(collision)
		outdoor_world.add_child(body)
	player = CharacterBody2D.new()
	player.position = Yard.HOME_DOOR + Vector2(0, 40)
	player.z_index = 5
	add_child(player)
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = PLAYER_RADIUS
	collider.shape = shape
	player.add_child(collider)
	farmer = Sprite2D.new()
	farmer.region_enabled = true
	player.add_child(farmer)
	item_moment = preload("res://ItemMoment.gd").new()
	player.add_child(item_moment)
	item_moment.position = Vector2(0, -225)
	item_moment.z_index = 200
	item_moment.visible = false
	set_character("boy")
	camera = Camera2D.new()
	camera.offset = Vector2(0, -100)
	camera.zoom = Vector2(0.58, 0.58)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 3000
	camera.limit_bottom = 2000
	player.add_child(camera)
	get_viewport().size_changed.connect(refit_camera)
	polish = preload("res://WorldPolish.gd").new()
	add_child(polish)
	polish.setup(self)
	resources = ResourceSites.new()
	add_child(resources)
	resources.setup(self)
	season_scenery.setup(self)
	wildlife=preload("res://Wildlife.gd").new()
	add_child(wildlife)
	wildlife.setup(self)
	make_ui()
	load_game()
	get_viewport().size_changed.connect(layout_ui)
	layout_ui()
	refresh_hud()
	if not save_loaded: show_character_picker()
	game_ready=true
	var comfort=preload("res://PlayerComfort.gd").new()
	add_child(comfort);comfort.setup(self)
	sound=preload("res://GameAudio.gd").new();add_child(sound);sound.setup(self)
	queue_redraw()
	call_deferred("finish_launch")

	var pasture=preload("res://AnimalPasture.gd").new();add_child(pasture);pasture.setup(self)
	var dog=preload("res://FarmDog.gd").new();add_child(dog);dog.setup(self)
	perspective=preload("res://world/angled/WorldPerspective.gd").new();add_child(perspective);perspective.setup(self)
	var nature=preload("res://NatureFriends.gd").new();add_child(nature);nature.setup(self)
	var places=preload("res://VillagePlaces.gd").new();add_child(places);places.setup(self)
	var equipment=preload("res://FarmEquipmentVisual.gd").new();add_child(equipment);equipment.setup(self)
	var school=preload("res://SchoolLife.gd").new();school.name="SchoolLife";add_child(school);school.setup(self)
	phone_ui=preload("res://PhonePresentation.gd").new();add_child(phone_ui);phone_ui.setup(self)
	var details=preload("res://VillageDetails.gd").new()
	add_child(details);details.setup(self)
	if "--preview-painted-highlands" in OS.get_cmdline_user_args():preload("res://world/overhead/HighlandsPreview.gd").open(self)

func finish_launch() -> void:
	# A failed launch retries at the farmhouse entrance without deleting progress.
	await get_tree().process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE+".starting"))

func obstacle(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.add_child(collision)
	outdoor_world.add_child(body)

# Continue the channel beyond both field edges so its ends stay out of view.
func river_surface() -> PackedVector2Array:
	var north := world_outline(RIVER_NORTH_BANK)
	var south := world_outline(RIVER_SOUTH_BANK)
	var downstream := Vector2(2400,-60)
	north[0]=Vector2(62,north[0].y)
	north.append(north[-1]+downstream)
	south.insert(0,south[0]+downstream)
	south[-1]=Vector2(62,south[-1].y)
	return north+south

func world_outline(outline: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in outline:
		points.append(point * MAP_SCALE)
	return points

var resident_buildings:Array[Rect2]=[]
var resident_greenhouse_bounds:=Rect2()

func is_npc_walkable(point:Vector2)->bool:
	for bounds in resident_buildings:
		if bounds.has_point(point):return false
	if interior_progress.get("greenhouse",false) and resident_greenhouse_bounds.has_point(point):return false
	return is_walkable(point) and not polish.blocked(point)

func safe_npc_point(preferred:Vector2)->Vector2:
	if is_npc_walkable(preferred):return preferred
	for radius in range(16,1200,16):
		for step in range(32):
			var point=preferred+Vector2.from_angle(TAU*step/32)*radius
			if is_npc_walkable(point):return point
	return preload("res://world/overhead/BuildingArt.gd").nearest_open_ground(self,preferred,WORLD)

func farm_visitor_point()->Vector2:
	return safe_npc_point(farmhouse.DOOR_POSITION+Vector2(180,100))

# Recover a saved position covered by a relocated farm structure.
func yard_arrival(point:Vector2)->Vector2:
	if Yard.HOME_BASE.grow(PLAYER_RADIUS).has_point(point):return Yard.HOME_DOOR+Vector2(0,110)
	if interior_progress.get("greenhouse",false) and Yard.GREENHOUSE_BASE.grow(PLAYER_RADIUS).has_point(point):
		return Yard.GREENHOUSE_DOOR+Vector2(0,100)
	if SHIPPING_BASE.grow(PLAYER_RADIUS).has_point(point):return SHIPPING_BOX
	if ResourceSites.WELL_BASE.grow(PLAYER_RADIUS).has_point(point):return ResourceSites.WELL
	if Yard.BARN_BASE.grow(PLAYER_RADIUS).has_point(point):return BARN_DOOR+Vector2(0,110)
	var pasture=preload("res://AnimalPasture.gd")
	for fence in pasture.FENCES:
		if fence.grow(PLAYER_RADIUS).has_point(point):return pasture.closest_gate(point)
	return point

func is_walkable(position: Vector2) -> bool:
	for fence in preload("res://AnimalPasture.gd").FENCES:
		if fence.grow(PLAYER_RADIUS).has_point(position): return false
	if interior_progress.get("greenhouse",false) and Yard.GREENHOUSE_BASE.grow(PLAYER_RADIUS).has_point(position): return false
	if not FARM_BOUNDS.grow(-PLAYER_RADIUS).has_point(position):
		return false
	if Yard.HOME_BASE.grow(PLAYER_RADIUS).has_point(position):return false
	for outline in yard_solids:
		var points := world_outline(outline)
		if Geometry2D.is_point_in_polygon(position, points):
			return false
		for index in range(points.size()):
			var closest := Geometry2D.get_closest_point_to_segment(position, points[index], points[(index + 1) % points.size()])
			if position.distance_to(closest) <= PLAYER_RADIUS:
				return false
	return true

func parchment() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("f4e3bb")
	box.border_color = Color("856341")
	box.set_border_width_all(3)
	box.set_corner_radius_all(9)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func make_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y=44
	preload("res://ButtonArt.gd").apply(button)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(callback)
	preload("res://ItemArtwork.gd").attach(button,preload("res://ItemArtwork.gd").identify(text))
	preload("res://ActionArt.gd").decorate(button,text)
	return button

func make_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(hud)
	rain_overlay = preload("res://RainOverlay.gd").new()
	hud.add_child(rain_overlay)
	rain_overlay.visible = false
	date_label = Label.new()
	date_label.add_theme_stylebox_override("normal", parchment())
	date_label.add_theme_color_override("font_color", Color("493b2d"))
	date_label.add_theme_font_size_override("font_size", 20)
	hud.add_child(date_label)
	pocket_label=Label.new()
	pocket_label.add_theme_color_override("font_shadow_color",Color("f5e7c3"))
	pocket_label.add_theme_constant_override("shadow_outline_size",3)
	pocket_label.add_theme_color_override("font_color",Color("493b2d"))
	pocket_label.add_theme_font_size_override("font_size",19)
	hud.add_child(pocket_label)
	weather_icon=TextureRect.new()
	weather_icon.custom_minimum_size=Vector2(24,24)
	weather_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(weather_icon)
	health_bar = ProgressBar.new()
	health_bar.max_value = MAX_HEALTH
	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.add_theme_stylebox_override("background", parchment())
	health_fill = StyleBoxFlat.new()
	health_fill.set_corner_radius_all(4)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	hud.add_child(health_bar)
	health_label = Label.new()
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.add_theme_color_override("font_color", Color("493b2d"))
	health_label.add_theme_font_size_override("font_size", 13)
	health_bar.add_child(health_label)
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color("493b2d"))
	message_label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	message_label.add_theme_constant_override("shadow_offset_x", 2)
	message_label.add_theme_constant_override("shadow_offset_y", 2)
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_stylebox_override("normal", parchment())
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.max_lines_visible = 2
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(message_label)
	joystick = JoystickScript.new()
	joystick.size = Vector2(132, 132)
	hud.add_child(joystick)
	action_button = make_button("Plant", press_action_button)
	preload("res://ButtonArt.gd").apply(action_button,true)
	action_button.custom_minimum_size = Vector2(138, 72)
	hud.add_child(action_button)
	tool_bar = HBoxContainer.new()
	tool_bar.add_theme_constant_override("separation", 8)
	hud.add_child(tool_bar)
	for i in range(3):
		var index := i
		var button := make_button(["Seed", "Water", "Harvest"][i], func(): select_tool(index); if index == 0: open_seed_picker())
		button.custom_minimum_size = Vector2(138, 58)
		button.icon = load("res://assets/tool-%s.svg" % ["seed","water","harvest"][i])
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width",28)
		tool_bar.add_child(button)
		tool_buttons.append(button)
	var save_button := make_button("Save", save_game)
	save_button.name = "SaveButton"
	hud.add_child(save_button)
	var character_button := make_button("Bag", open_backpack)
	character_button.name = "CharacterButton"
	hud.add_child(character_button)
	var guide_button := make_button("Settings", preload("res://PlayerComfort.gd").open_settings.bind(self))
	guide_button.name = "GuideButton"
	hud.add_child(guide_button)
	quest_label = Label.new()
	var quest_style := StyleBoxFlat.new()
	quest_style.bg_color = Color("f3e2b9")
	quest_style.content_margin_left = 8
	quest_style.content_margin_right = 8
	quest_style.content_margin_top = 4
	quest_style.content_margin_bottom = 4
	quest_label.add_theme_stylebox_override("normal", quest_style)
	quest_label.add_theme_font_size_override("font_size", 16)
	quest_label.add_theme_color_override("font_color", Color("493b2d"))
	hud.add_child(quest_label)
	var pause_button := make_button("Pause", toggle_pause)
	pause_button.name = "PauseButton"
	hud.add_child(pause_button)
	var battery_button := make_button("Routes", open_map)
	battery_button.name = "MapButton"
	hud.add_child(battery_button)
	for entry in [[save_button,"save"],[character_button,"bag"],[guide_button,"settings"],[pause_button,"pause"],[battery_button,"routes"]]:
		entry[0].icon=load("res://assets/ui-%s.svg" % entry[1])
		entry[0].tooltip_text=entry[0].text
		entry[0].text=""
		entry[0].custom_minimum_size=Vector2(48,48)

	for entry in [[battery_button,"Map"],[character_button,"Bag"]]:
		entry[0].text=entry[1]
		entry[0].custom_minimum_size=Vector2(80,48)
		entry[0].add_theme_constant_override("icon_max_width",24)
		entry[0].add_theme_font_size_override("font_size",16)
		entry[0].tooltip_text="Town map" if entry[1]=="Map" else "Backpack · items and supplies"
	festival_button = make_button("End Festival", end_festival)
	festival_button.visible = false
	hud.add_child(festival_button)
	select_tool(0)
	tool_origin=Vector2.INF

static func hud_insets(view:Vector2)->Vector4:
	var margin := Vector2(28, 24)
	var right := 28.0
	var bottom := 28.0
	if OS.get_name() in ["iOS", "Android"]:
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		if screen.x > 0 and screen.y > 0:
			var ratio := view / Vector2(screen)
			margin = Vector2(safe.position) * ratio + Vector2(20, 20)
			right = (screen.x - safe.end.x) * ratio.x + 20
			bottom = (screen.y - safe.end.y) * ratio.y + 24
	return Vector4(margin.x,margin.y,right,bottom)

func layout_ui() -> void:
	var view := get_viewport_rect().size
	var insets=hud_insets(view)
	var margin=Vector2(insets.x,insets.y)
	var right=insets.z
	var bottom=insets.w
	quest_label.position = margin + Vector2(0,80)
	date_label.position = margin
	pocket_label.position=margin+Vector2(0,48)
	weather_icon.position=margin+Vector2(330,10)
	health_bar.position = margin+Vector2(105,50)
	health_bar.size = Vector2(110,20)
	joystick.position = Vector2(margin.x, view.y - bottom - 168)
	action_right_edge=view.x-right
	action_button.position = Vector2(action_right_edge - 138, view.y - bottom - 128)
	action_button.size = Vector2(138, 72)
	fit_action_button()
	tool_bar.position = Vector2((view.x - 430) / 2, view.y - bottom - 126)
	var message_width=minf(460,view.x-margin.x-right-150)
	message_label.position = Vector2((view.x-message_width)/2, view.y-bottom-58)
	message_label.size = Vector2(message_width,48)
	for i in range(2):
		var gameplay_control=hud.get_node(["MapButton","CharacterButton"][i])
		gameplay_control.position=Vector2(view.x-right-168+i*88,view.y-bottom-200)
		gameplay_control.size=Vector2(80,48)
	var controls=["PauseButton","SaveButton","GuideButton"]
	for i in range(controls.size()):
		var control=hud.get_node(controls[i])
		control.position=Vector2(view.x-right-48-(controls.size()-1-i)*56,margin.y)
		control.size=Vector2(48,48)
	Engine.max_fps = 30 if battery_saver else 60
	Engine.physics_ticks_per_second = 30 if battery_saver else 60
	festival_button.position = Vector2(view.x - right - 160, margin.y + 108)
	preload("res://PlayerComfort.gd").layout(self,margin,right,bottom)

func toggle_pause() -> void:
	paused_by_player = not paused_by_player
	joystick.reset_stick()
	player.velocity = Vector2.ZERO
	hud.get_node("PauseButton").icon = load("res://assets/ui-play.svg" if paused_by_player else "res://assets/ui-pause.svg")
	hud.get_node("PauseButton").tooltip_text = "Resume" if paused_by_player else "Pause"
	refresh_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(player): save_game(false)
		get_tree().quit()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		window_focused = false
		Engine.max_fps = 5
		if is_instance_valid(player): save_game(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		window_focused = true
		Engine.max_fps = 30 if battery_saver else 60
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(player):
		save_game(false)

func clock_text() -> String:
	var minute := int(clock_minutes / 30) * 30
	var hour := int(minute / 60)
	return "%d:%02d %s" % [12 if hour % 12 == 0 else hour % 12, minute % 60, "AM" if hour < 12 else "PM"]

func advance_clock(seconds: float) -> void:
	# Outdoor time advances one minute per second. Interior visits freeze the calendar.
	if inside_house or location == "shop": return
	if choosing_character or confirming_sleep or sleep_in_progress or dialogue_open or festival_active or paused_by_player or not window_focused: return
	var remaining := maxf(0.0, seconds)
	while remaining > 0.0:
		var step := minf(remaining, 1440.0 - clock_minutes)
		var night_minutes := maxf(0.0, clock_minutes + step - maxf(clock_minutes, LATE_MINUTE))
		if clock_minutes < WAKE_MINUTE:
			night_minutes += minf(step, WAKE_MINUTE - clock_minutes)
		health = maxf(0.0, health - night_minutes * 0.1)
		clock_minutes += step
		remaining -= step
		if clock_minutes >= 1440.0:
			clock_minutes = 0.0
			day += 1
			InteriorLife.complete_construction(self)
			settle_farm_day()

func select_tool(index: int) -> void:
	tool_origin=player.position
	selected_tool = index
	nearest = preload("res://CropTarget.gd").find(self)
	queue_redraw()
	for i in range(tool_buttons.size()):
		tool_buttons[i].modulate = Color("ffdb89") if i == index else Color.WHITE
	action_button.text = ["Plant", "Water", "Harvest"][index]
	if is_instance_valid(player): refresh_hud()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if dialogue_open:
			if event.physical_keycode in [KEY_SPACE, KEY_E, KEY_ENTER]: advance_dialogue()
			if event.physical_keycode == KEY_ESCAPE: close_dialogue()
			return
		if event.physical_keycode == KEY_1: select_tool(0)
		if event.physical_keycode == KEY_2: select_tool(1)
		if event.physical_keycode == KEY_3: select_tool(2)
		if event.physical_keycode in [KEY_SPACE, KEY_E, KEY_ENTER]: interact()

func _physics_process(delta: float) -> void:
	door_retry=maxf(0,door_retry-delta)
	if choosing_character or confirming_sleep or sleep_in_progress or dialogue_open or paused_by_player or not window_focused: return
	if pickup_time > 0:
		pickup_time = maxf(0, pickup_time - delta)
		item_moment.modulate.a = minf(1, pickup_time / 0.18)
		item_moment.position.y = -225 - sin((0.9 - pickup_time) * PI / 0.9) * 8
		player.velocity = Vector2.ZERO
		if pickup_time == 0: item_moment.visible = false
		return
	if Stewardship.check_visit(self): return
	if resources.action_time > 0:
		player.velocity = Vector2.ZERO
		return
	advance_clock(delta)
	if fishing_active:
		fishing_elapsed += delta
		player.velocity = Vector2.ZERO
		regions.harbor.fishing_state = 2 if fishing_elapsed >= 2.0 else 1
		if fishing_elapsed > 4.0:
			stop_fishing()
			say("The fish slipped away. Cast again when ready.")
		refresh_hud()
		return
	polish.recover_player()
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D): direction.x += 1
	if Input.is_physical_key_pressed(KEY_W): direction.y -= 1
	if Input.is_physical_key_pressed(KEY_S): direction.y += 1
	direction += joystick.direction
	if is_instance_valid(perspective): direction=perspective.manual_direction(direction)
	var manual_approach=direction
	direction = polish.direction(direction)
	running = Input.is_physical_key_pressed(KEY_SHIFT) or ((location!="town" or has_meta("overhead_review")) and joystick.wants_run)
	player.velocity = perspective.movement_velocity(direction,movement_speed()) if is_instance_valid(perspective) else direction.limit_length()*movement_speed()
	if not polish.path.is_empty():
		player.velocity = player.velocity.limit_length(player.position.distance_to(polish.path[0])/maxf(delta,0.001))
	var previous_position := player.position
	player.move_and_slide()
	polish.constrain_motion(previous_position)
	polish.yield_residents(direction,delta)
	polish.check_progress(previous_position,delta)
	polish.try_harvest()
	var travel := player.position.distance_to(previous_position)
	update_walk(delta, travel > 0.01, direction, travel)
	if is_instance_valid(sound): sound.walked(travel)
	if festival_active:
		festival_elapsed += delta
		animate_festival()
	if location == "town" or regions.has(location):
		var origin: Vector2 = TOWN_ORIGIN if location == "town" else REGION_ORIGINS[location]
		player.z_index = clampi(int((player.position.y - origin.y) / 10), 1, 179)
	else: player.z_index = 5
	if location == "town": town.update_label_visibility(player.position - TOWN_ORIGIN)
	if not festival_active: town.tick_ambient(delta, clock_minutes, is_rainy_day(), shops, regions)
	if location == "town" and not festival_active: town.tick(delta, clock_minutes, is_rainy_day())
	elif regions.has(location): regions[location].tick(delta, clock_minutes)
	elif location == "shop": shops[shop_name].tick(delta)
	check_walk_exits(manual_approach)
	check_scheduled_gathering()
	var previous_nearest := nearest
	if repeating_tool<0:
		if location!="farm" or player.position.distance_to(tool_origin)>80: tool_origin=Vector2.INF
		if tool_origin==Vector2.INF and not preload("res://PlayerComfort.gd").settings(self).get("manual_tools",false):
			preload("res://CropTarget.gd").auto_select(self)
		else:
			nearest=preload("res://CropTarget.gd").find(self)
	var growing := false
	if location == "farm" and nearest != previous_nearest: queue_redraw()
	toast_time -= delta
	save_time += delta
	if save_time >= 30:
		save_game(false)
		save_time = 0
	hud_elapsed += delta
	draw_elapsed += delta
	if hud_elapsed >= 0.2:
		refresh_hud()
		hud_elapsed = 0.0
	if location == "farm" and growing and draw_elapsed >= 0.1:
		queue_redraw()
		draw_elapsed = 0.0

func fit_action_button() -> void:
	action_button.size.x=maxf(138,action_button.get_combined_minimum_size().x)
	action_button.position.x=action_right_edge-action_button.size.x

func press_action_button() -> void:
	if consumed_hold:
		consumed_hold=false
		return
	if not shown_entrance.is_empty() and shown_entrance!=preload("res://DoorEntry.gd").offered(self):
		refresh_hud()
		return
	interact()

func interaction_action(entrance:String="@lookup") -> String:
	if entrance=="@lookup":entrance=preload("res://DoorEntry.gd").offered(self)
	if not entrance.is_empty():return "door_enter"
	if Traditions.dock_action(self)!="":return "harbor_tea"
	if preload("res://AnimalPasture.gd").nearest(self)>=0: return "pasture_care"
	if location=="farm" and not inside_house and preload("res://AnimalPasture.gd").BOUNDS.has_point(player.position): return "pasture_board"
	if preload("res://ShrineFalls.gd").nearby(self): return "falls"
	if location=="farm" and not inside_house:
		var counter=Geometry2D.get_closest_point_to_segment(player.position, SHIPPING_BOX-Vector2(90,0), SHIPPING_BOX+Vector2(90,0))
		if player.position.y<=Yard.FIELD_EDGE and player.position.distance_to(counter)<103: return "shipping"

	if inside_house and interior_progress.get("second_story",false) and (player.position-ROOM_ORIGIN).distance_to(FarmBuildings.STAIRS)<75: return "stairs"
	if location == "shop" and shop_name=="Greenhouse": return "greenhouse_bed"
	if location == "shop" and shop_name=="Upper Floor": return ""
	if is_instance_valid(resources) and resources.interaction() != "": return resources.interaction()

	if location == "shop" and shop_name == "Barn": return "barn_care"
	if fishing_active: return "catch_fish"
	if regions.has(location) and has_node("VillagePlaces") and get_node("VillagePlaces").at_seat():return "village_place"
	if is_instance_valid(polish) and polish.nearest_pet() != null: return "pet_animal"
	if FarmBuildings.near_onsen_bath(self): return "onsen_bath"
	if inside_house and int(interior_progress.get("home",0)) >= 2 and (player.position-ROOM_ORIGIN).distance_to(Vector2(1230,450)) < 85: return "cook"
	if location == "tea" and nearby_tea_row() >= 0:return "pick_tea"
	if location == "harbor":
		for spot in FISHING_SPOTS:
			if (player.position - REGION_ORIGINS.harbor).distance_to(spot) < 70: return "fish"
	if location == "shop":
		if shop_name == "Mine":
			for spot in MINE_SPOTS:
				if (player.position - SHOP_ORIGIN).distance_to(spot) < 60: return "mine_ore"
			return ""
		if shop_name == "Archive" and lost_item_stage == 1 and player.position.distance_to(SHOP_ORIGIN + ShopScript.WALLET) < 85: return "collect_wallet"
		if ShopScript.SALES.has(shop_name) and shops[shop_name].sales_mat.has_point(player.position-SHOP_ORIGIN): return "counter"
		if shops[shop_name].nearest_resident(player.position - SHOP_ORIGIN) != null: return "talk_shop"
		if player.position.distance_to(SHOP_ORIGIN + shops[shop_name].counter_point) < 110: return "counter"
		if InteriorLife.ACTIVITIES.has(shop_name) and (player.position-SHOP_ORIGIN).distance_to(Vector2(410,470)) < 80: return "room_activity"
		return ""
	if regions.has(location):
		var point: Vector2 = player.position - REGION_ORIGINS[location]
		if regions[location].nearest_npc(point) != null: return "talk_region"
		if ambient_action()!="":return ambient_action()
		if location!="tea" and point.y > 1000 and absf(point.x - 800) < 200: return "return_town"
		return ""
	if location == "town":
		var point := player.position - TOWN_ORIGIN
		if point.distance_to(town.design(Vector2(1350, 730))) < 110: return "noticeboard"
		if point.distance_to(town.G.project(town.station_calendar+Vector2.DOWN*22)) < 100: return "station_notices"

		if town.nearest_npc(point) != null: return "talk"

		return ambient_action()
	if location == "road": return ""
	if location == "farm" and player.position.distance_to(FARM_EXIT) < 110: return "town"
	if inside_house:
		var local_position := player.position - ROOM_ORIGIN
		if local_position.distance_to(preload("res://HomeWeather.gd").APPROACH) < 65: return "weather_tv"
		if local_position.distance_to(interior.CALENDAR_APPROACH) < 75: return "calendar"
		if local_position.distance_to(interior.CHEST_APPROACH) < 80 or (int(interior_progress.get("home",0)) > 0 and local_position.distance_to(Vector2(1010,340)) < 80): return "storage"
		if local_position.distance_to(interior.BED_APPROACH) < 100.0 or FarmBuildings.distance_to_furniture(local_position,interior.BED)<85: return "sleep"
		if local_position.distance_to(interior.EXIT) < 90.0: return "leave"
	if location=="farm" and not inside_house and near_south_patch():return "south_patch"
	if location=="farm" and nearest>=0 and nearest<plots.size() and player.position.distance_to(plots[nearest].position)<145:return ""
	if preload("res://FarmDog.gd").nearby(self): return "farm_dog"
	return ambient_action()

func near_south_patch()->bool:
	var level=int(interior_progress.get("restoration",0))
	if level>=3:return false
	var start=Yard.FIELD_FIRST+Vector2(100+300*level,80*Yard.FIELD_ROWS)
	var p=player.position-start
	return p.y>=-28 and p.y<=85 and p.x>=-38 and p.x<=245

func ambient_action()->String:
	if has_node("NatureFriends") and get_node("NatureFriends").nearest()>=0:return "nature_friend"
	if has_node("VillagePlaces") and get_node("VillagePlaces").nearest()>=0:return "village_place"
	return ""

func calendar_text() -> String:
	var season_index := int((day - 1) / 28) % 4
	return "%s %d  |  Year %d" % [SEASONS[season_index], (day - 1) % 28 + 1, int((day - 1) / 112) + 1]

func refresh_hud() -> void:
	season_scenery.update(day)
	if WeatherLife.forecast(day) == "Hurricane" and not inside_house:
		set_location(true,ROOM_ORIGIN+interior.ENTRY)
		return
	apply_rain_watering()
	if tool_buttons.size()>1: tool_buttons[1].text="Water %d" % resources.state().water
	if is_instance_valid(rain_overlay): rain_overlay.visible = is_rainy_day() and not inside_house and location != "shop" and not dialogue_open and not choosing_character and not paused_by_player and window_focused
	update_resident_presence()
	if is_instance_valid(town):
		town.festival_decorated = SeasonalFestivals.today(day).get("area","") == "town"
		if is_instance_valid(town.visuals.festival_flags): town.visuals.festival_flags.visible = town.festival_decorated
	quest_label.text = ["", "Wallet: search Haruka's archive.", "Wallet: return to Taro.", ""][lost_item_stage]
	if tea_delivery_stage == 1 and lost_item_stage not in [1, 2]: quest_label.text = "Tea delivery: bring Mika's parcel to Naomi."
	if tea_delivery_stage == 1 and lost_item_stage in [1, 2]: quest_label.text += "\nTea: deliver to Naomi."
	if fishing_quest_stage in [1, 2]: quest_label.text += ("\nFishing: catch one fish." if fishing_quest_stage == 1 else "\nFishing: report to Masao.")
	quest_label.text = quest_label.text.strip_edges()
	quest_label.visible = not dialogue_open and not quest_label.text.is_empty()
	date_label.text = ("Ⅱ " if inside_house or location=="shop" else "") + "%s %d · Year %d  |  %s" % [SEASONS[int((day-1)/28)%4],(day-1)%28+1,int((day-1)/112)+1,clock_text()]
	if WeatherLife.forecast(day)!="Normal": date_label.text+=" · "+WeatherLife.forecast(day)
	pocket_label.text="¥%d" % coins
	weather_icon.texture=load("res://assets/ui-rain.svg" if is_rainy_day() else "res://assets/ui-sun.svg")
	if not quest_label.text.is_empty(): quest_label.text="Requests · see Bag"
	health_bar.visible=not dialogue_open
	health_bar.value = health
	health_label.text = "HP %d" % int(ceil(health))
	health_fill.bg_color = Color("a5be83") if health >= 50 else (Color("e7c786") if health >= 25 else Color("da927c"))
	farmer.modulate = Color("d1c7bb") if health < 25 else Color.WHITE
	tool_bar.visible = location == "farm" and not inside_house and not dialogue_open and not preload("res://AnimalPasture.gd").BOUNDS.grow(80).has_point(player.position)
	tool_buttons[1].text="Water %d" % resources.state().water
	joystick.visible = not dialogue_open
	action_button.visible = not dialogue_open
	hud.get_node("CharacterButton").visible = not dialogue_open
	hud.get_node("PauseButton").visible = not dialogue_open
	hud.get_node("GuideButton").visible = not dialogue_open
	hud.get_node("SaveButton").visible = not dialogue_open
	hud.get_node("MapButton").visible = not dialogue_open
	message_label.visible = not dialogue_open
	shown_entrance=preload("res://DoorEntry.gd").offered(self)
	var action := interaction_action(shown_entrance)
	if action in ["leave","stairs","north","west","east","historic","town","road","return_town"]: action_button.visible=false
	action_button.disabled = false
	match action:
		"harbor_tea":action_button.text=Traditions.dock_action(self)
		"south_patch":action_button.text="View plans"
		"door_enter":
			action_button.text="Enter" if phone_ui and phone_ui.thumb_layout else "Enter\n"+shown_entrance
			tool_bar.hide()
		"refill_water": action_button.text = "Refill"
		"chop_wood": action_button.text = "Chop"
		"farm_dog": action_button.text = "Dog"
		"village_place": action_button.text = get_node("VillagePlaces").action_label()
		"nature_friend": action_button.text = "Greet"
		"pasture_board": action_button.text = "Animals"
		"pasture_care": action_button.text = "Care"
		"barn_care": action_button.text = "Animals"
		"greenhouse_bed": action_button.text = "Refill" if FarmBuildings.near_cistern(self) else "Tend"
		"stairs": action_button.text = "Upstairs"
		"pet_animal": action_button.text = "Pet"
		"onsen_bath": action_button.text = "Soak"
		"mine_ore": action_button.text = "Mine"
		"pick_tea": action_button.text = "Pick tea"
		"fish": action_button.text = "Cast"
		"catch_fish": action_button.text = "Catch!" if fishing_elapsed >= 2.0 else "Wait…"
		"shipping": action_button.text = "Ship"
		"collect_wallet": action_button.text = "Pick up"
		"talk_shop": action_button.text = "Talk"
		"counter": action_button.text = {"Clinic":"Treat","Inn":"Rest","Mountain Lodge":"Rest","Archive":"Read","Tea Farmhouse":"Pack tea"}.get(shop_name,"Shop" if ShopScript.SALES.has(shop_name) else "Info")
		"station_notices": action_button.text = "Read notices"
		"noticeboard": action_button.text = "Events"
		"talk_region": action_button.text = "Talk"
		"return_town": action_button.text = "Town"
		"historic": action_button.text = "Shrine"
		"town": action_button.text = "Town"
		"road": action_button.text = "Farm"
		"talk": action_button.text = "Talk"
		"north", "west", "east": action_button.text = "Explore"
		"leave": action_button.text = "Leave"
		"calendar": action_button.text = "Calendar"
		"weather_tv": action_button.text = "Weather"
		"storage": action_button.text = "Storage"
		"sleep": action_button.text = "Sleep"
		_:
			action_button.text = ["Plant", "Water", "Harvest"][selected_tool] if location == "farm" else "Explore"
			action_button.disabled = location != "farm"
	if action=="" and location=="farm" and nearest>=0 and selected_tool==0 and phone_ui and phone_ui.thumb_layout:
		action_button.text="Plant "+selected_crop
	action_button.accessibility_name="Enter "+shown_entrance if action=="door_enter" else action_button.text
	var crop_icon=""
	if action=="" and location=="farm" and nearest>=0:
		if selected_tool==0:crop_icon=selected_crop
		elif selected_tool==2 and plots[nearest].stage==3:crop_icon=plots[nearest].crop
	if preload("res://ItemMoment.gd").REGIONS.has(crop_icon):
		if not action_crop_icons.has(crop_icon):action_crop_icons[crop_icon]=preload("res://MenuTiles.gd").item_texture(crop_icon)
		action_button.icon=action_crop_icons[crop_icon]
		action_button.add_theme_constant_override("icon_max_width",32)
	else:
		preload("res://ActionArt.gd").decorate(action_button,action_button.text)
	fit_action_button()
	var hint := crop_hint()
	match action:
		"greenhouse_bed": hint = "Water cistern · Refill your watering can." if FarmBuildings.near_cistern(self) else "Growing beds · Tend crops year-round. Refill at the northwest cistern."
		"pet_animal": hint = "Greet the animal with a gentle pat."
		"onsen_bath": hint = "Onsen · A relaxing soak restores Health."
		"mine_ore": hint = "Gather ore · %d Health. Rocks refresh tomorrow." % [4 - pick_level * 2]
		"harbor_tea":hint="Tea for the First Boat"
		"south_patch":hint="South patch · Kenta can restore three beds at a time."
		"pick_tea": hint = "Pick fresh leaves, then pack them at the tea farmhouse."
		"fish": hint = "Fishing spot · Cast, wait for a bite, then Catch."
		"catch_fish": hint = "Bite! Press Catch now." if fishing_elapsed >= 2.0 else "Watch the float. Wait for a bite…"
		"shipping": hint = "Shipping station · Get paid tomorrow morning."
		"collect_wallet": hint = "Pick up the lost wallet."
		"talk_shop": hint = "Talk to %s." % shops[shop_name].nearest_resident(player.position - SHOP_ORIGIN).first_name
		"cook": hint = "Kitchen · Browse recipes, ingredients and health benefits."
		"room_activity": hint = "Explore " + InteriorLife.ACTIVITIES[shop_name][0] + "."
		"counter": hint = str(ShopScript.SALES.get(shop_name,"Use the counter."))
		"station_notices": hint = "Town Notices · Calendar, shop hours and requests."
		"noticeboard": hint = "Festival Green Noticeboard · Festivals, requests, and shop hours."
		"talk_region": hint = "Talk to %s." % regions[location].nearest_npc(player.position - REGION_ORIGINS[location]).first_name
		"return_town": hint = "Return to Main Town."
		"historic": hint = "Northwest path · Shrine and local history."
		"town": hint = "North to town. Walk onto the farm walkway to enter town."
		"talk": hint = "Talk to %s." % town.nearest_npc(player.position - TOWN_ORIGIN).first_name
		"road": hint = "Return south to your family farm."
		"leave": hint = "Leave the house to return to your farm."
		"calendar": hint = "Check upcoming festivals and tomorrow’s weather."
		"weather_tv": hint = "Watch today's weather and tomorrow's forecast."
		"storage": hint = "Store items or take them back into your backpack."
		"sleep": hint = "Rest in bed to start the next day."
		_:
			if inside_house: hint = "Open At home for the calendar, forecast, and sleep."
			elif location == "shop": hint = "Choose Mine ore to work a deposit." if shop_name=="Mine" else "Choose a side button to get started."
			elif location == "road": hint = "Town to the north · Farm to the south. Push farther or hold Shift to run."
			elif location == "town": hint = "Approach a resident to talk, or a shop door to visit."
			elif preload("res://ShrineFalls.gd").nearby(self): hint="Moonveil Falls · Follow the garden path right to the shrine."
			elif regions.has(location): hint = "Meet the residents or approach a building doorway to visit."
	if is_rainy_day() and not inside_house and location != "shop": hint = "Rain · " + hint
	message_label.text = hint if fishing_active else (toast if toast_time > 0 else hint)
	if paused_by_player: message_label.text = "Paused · Tap ▶ to resume."
	elif toast_time <= 0 and health < 25:
		message_label.text = "Health is low. Rest in bed." if health >= WORK_COSTS[selected_tool] else "Too tired to work. Rest in bed."
	var pinned:String=preload("res://PlayerComfort.gd").settings(self).get("pin","")
	if not pinned.is_empty():
		quest_label.text=pinned;quest_label.visible=not dialogue_open
	if preload("res://ShrineFalls.gd").nearby(self) and not dialogue_open:
		action_button.text="Listen";action_button.visible=true;action_button.disabled=false
	if is_instance_valid(phone_ui) and phone_ui.thumb_layout:
		phone_ui.layout_thumb_controls(self,hud.get_node("CharacterButton"))

func set_location(indoors: bool, destination: Vector2) -> void:
	if is_instance_valid(perspective): perspective.cancel_outdoor_pan()
	if is_instance_valid(sound) and inside_house!=indoors: sound.play_effect("door")
	if is_instance_valid(polish): polish.path.clear()
	for room in shops.values():
		room.visible = false
		RenderingServer.canvas_item_clear(room.get_canvas_item())
	preload("res://InteriorArtwork.gd").textures.clear()
	location = "house" if indoors else "farm"
	if is_instance_valid(town): town.visible = false
	if is_instance_valid(road): road.visible = false
	for area in regions.values(): area.visible = false
	inside_house = indoors
	RenderingServer.set_default_clear_color(Color("293e37") if indoors else Color("78b9df"))
	outdoor_world.visible = not indoors
	interior.visible = indoors
	player.collision_mask = 2 if indoors else 1
	if not indoors:destination=yard_arrival(destination)
	player.position = destination
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	nearest = -1
	update_walk(0.0, false, Vector2.DOWN)
	camera.limit_left = int(ROOM_ORIGIN.x) if indoors else 0
	camera.limit_top = 0
	camera.limit_right = int(ROOM_ORIGIN.x + interior.SIZE.x) if indoors else int(WORLD.x)
	camera.limit_bottom = int(interior.SIZE.y) if indoors else int(WORLD.y)
	camera.offset = Vector2(0, -60) if indoors else Vector2(0, -100)
	if indoors: fit_region_camera(interior.SIZE)
	camera.reset_smoothing()
	if not indoors: camera.zoom = Vector2.ONE * maxf(0.58,maxf(get_viewport_rect().size.x/WORLD.x,get_viewport_rect().size.y/WORLD.y))
	refresh_hud()
	queue_redraw()

func enter_house() -> void:
	if inside_house: return
	set_location(true, ROOM_ORIGIN + interior.ENTRY)
	say("Home sweet home. The bed is in the right corner.")
	save_game(false)

func leave_house() -> void:
	if WeatherLife.forecast(day) == "Hurricane":
		say("A hurricane is passing. Stay indoors and sleep until tomorrow.")
		return
	if not inside_house: return
	set_location(false, farmhouse.DOOR_POSITION + Vector2(0, 110))
	say("Back on the farm.")
	save_game(false)

func offer_sleep() -> void:
	if not inside_house or confirming_sleep or sleep_in_progress: return
	confirming_sleep = true
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	sleep_prompt = ColorRect.new()
	sleep_prompt.color = Color(0.06, 0.13, 0.10, 0.48)
	hud.add_child(sleep_prompt)
	sleep_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	sleep_prompt.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", preload("res://ButtonArt.gd").panel())
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size.x=minf(570,get_viewport_rect().size.x-72)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Sleep until tomorrow?"
	title.add_theme_color_override("font_color",Color("244b3e"))
	title.add_theme_font_size_override("font_size",26)
	preload("res://MenuTiles.gd").heading(title,title.text)
	column.add_child(title)
	var status=Label.new()
	status.text="HP %d / 100   ·   Items ready for pickup  %d" % [health,shipment_count()]
	status.add_theme_color_override("font_color",Color("425843"))
	status.add_theme_font_size_override("font_size",20)
	column.add_child(status)
	var actions=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	column.add_child(actions)
	var yes=make_button("Sleep until morning",sleep_until_morning)
	preload("res://ButtonArt.gd").apply(yes,true)
	actions.add_child(make_button("Stay awake",cancel_sleep))
	actions.add_child(yes)
	for button in actions.get_children():
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y=60

func cancel_sleep() -> void:
	confirming_sleep = false
	if is_instance_valid(sleep_prompt): sleep_prompt.queue_free()

func sleep_until_morning() -> void:
	if not inside_house or not confirming_sleep or sleep_in_progress: return
	cancel_sleep()
	save_game(false) # Preserve the evening if the app closes during the lead-in.
	if not is_instance_valid(sleep_sequence):
		sleep_sequence=preload("res://SleepSequence.gd").new()
		add_child(sleep_sequence)
	sleep_sequence.begin(self)

func finish_sleep_day() -> void:
	if clock_minutes >= WAKE_MINUTE: day += 1
	InteriorLife.complete_construction(self)
	clock_minutes = WAKE_MINUTE
	health = MAX_HEALTH
	settle_farm_day()
	set_location(true, ROOM_ORIGIN + interior.BED_APPROACH)
	say(("Good morning! Rain is watering your crops today. " if is_rainy_day() else "Good morning! Check your crops and water them. ") + calendar_text())
	save_time = 0.0
	save_game(false,true)

func crop_hint() -> String:
	if nearest < 0 or nearest >= plots.size():
		return "Move beside a crop bed to tend it."
	var plot: Dictionary = plots[nearest]
	match int(plot.stage):
		0:
			return "Tap to plant one seed. Hold to plant nearby beds." if seed_count(selected_crop)>0 else "No seeds. Buy some at the General Store in town."
		1:
			return "%s · Needs water today. %d growing nights remaining." % [plot.crop, maxi(0, CROPS[plot.crop].days - int(plot.growth))]
		2:
			return "%s · Watered. %d growing nights remaining." % [plot.crop, maxi(0, CROPS[plot.crop].days - int(plot.growth))]
		3:
			return "%s is ready. Harvest, then take it to the shipping station." % plot.crop
	return "Choose a tool, then use it beside a crop bed."

func say(text: String) -> void:
	toast = text
	toast_time = 4.0

func interact() -> void:
	if is_physics_processing() and is_instance_valid(resources) and resources.action_time > 0: return
	clear_item_moment()
	if dialogue_open:
		advance_dialogue()
		return
	if choosing_character or confirming_sleep or sleep_in_progress or paused_by_player or not window_focused: return
	if preload("res://ShrineFalls.gd").nearby(self):
		preload("res://VillageDepth.gd").waterfall(self);return
	if WeatherLife.forecast(day) == "Hurricane" and interaction_action() != "sleep":
		say("Hurricane: rest in bed until tomorrow.")
		return
	var entrance=preload("res://DoorEntry.gd").offered(self)
	match interaction_action(entrance):
		"harbor_tea":
			Traditions.dock(self)
			return
		"south_patch":
			preload("res://ConstructionJournal.gd").open(self)
			return
		"door_enter":
			enter_outdoor_door(entrance);return
		"village_place":
			get_node("VillagePlaces").interact();return
		"nature_friend":
			get_node("NatureFriends").interact();return
		"greenhouse_bed":
			FarmBuildings.open_bed(self)
			return
		"stairs":
			enter_shop("Upper Floor")
			return
		"refill_water":
			resources.refill()
			return
		"chop_wood":
			resources.chop()
			return
		"farm_dog":
			preload("res://FarmDog.gd").menu(self)
			return
		"pasture_board":
			preload("res://EverydayLife.gd").care_board(self)
			return
		"pasture_care":
			BarnLife.open_animal(self,preload("res://AnimalPasture.gd").nearest(self))
			return
		"barn_care":
			BarnLife.open_care(self)
			return
		"pet_animal":
			polish.pet_animal()
			return
		"onsen_bath":
			open_onsen()
			return
		"mine_ore":
			mine_ore()
			return
		"pick_tea":
			harvest_tea()
			return
		"fish":
			begin_fishing()
			return
		"catch_fish":
			catch_fish()
			return
		"shipping":
			open_shipping()
			return
		"collect_wallet":
			collect_wallet()
			return
		"talk_shop":
			start_conversation(shops[shop_name].nearest_resident(player.position - SHOP_ORIGIN))
			return
		"cook":
			preload("res://RecipeBook.gd").book(self)
			return
		"room_activity":
			InteriorLife.open_room(self,shop_name)
			return
		"counter":
			open_service(shop_name)
			return
		"station_notices":
			open_station_notices()
			return
		"noticeboard":
			open_noticeboard()
			return
		"talk_region":
			start_conversation(regions[location].nearest_npc(player.position - REGION_ORIGINS[location]))
			return
		"return_town":
			travel_to("town", town.design(Vector2(1200,910)))
			return
		"historic":
			travel_to("historic", Vector2(950,1060))
			return
		"town":
			travel_to("town", town.design(Vector2(1200,2000)))
			return
		"road":
			travel_to("farm", FARM_EXIT + Vector2(0, 100))
			return
		"talk":
			start_conversation(town.nearest_npc(player.position - TOWN_ORIGIN))
			return
		"north", "west", "east":
			var destination: String = {"north": "mountain", "west": "harbor", "east": "tea"}[interaction_action()]
			travel_to(destination, Vector2(1480,585) if destination=="harbor" else Vector2(800,950))
			return
		"leave":
			leave_house()
			return
		"calendar":
			open_calendar()
		"weather_tv":
			preload("res://HomeWeather.gd").show_forecast(self)
			return
		"storage":
			open_storage()
			return
		"sleep":
			offer_sleep()
			return
	if location != "farm": return
	work_plot(nearest,selected_tool)

func collect_wallet() -> void:
	if location != "shop" or shop_name != "Archive" or lost_item_stage != 1: return
	lost_item_stage = 2
	show_item_moment("Wallet")
	shops.Archive.lost_item_visible = false
	shops.Archive.queue_redraw()
	say("Wallet found. Bring it back to Taro.")
	save_game(false)
	refresh_hud()

func work_plot(index:int,tool:int) -> void:
	if index>=plots.size():return
	if WeatherLife.forecast(day)=="Hurricane":
		say("Hurricane: rest in bed until tomorrow.")
		return
	if tool==0 and not preload("res://CropCatalog.gd").in_season(selected_crop,day):
		say("This crop is out of season. Plant it in an owned greenhouse.")
		return
	if index < 0:
		say("Move closer to a crop bed.")
		return
	var work_cost: float = maxf(1.0, WORK_COSTS[1] - tool_level) if tool == 1 else (maxf(1, WORK_COSTS[2] - harvest_level * 2) if tool == 2 else WORK_COSTS[tool])
	work_cost *= WeatherLife.work_multiplier(self)
	if health < work_cost:
		say("Too tired to work. Rest in bed to restore Health.")
		return
	var plot: Dictionary = plots[index]
	var before=int(plot.stage)
	match tool:
		0:
			if plot.stage != 0: say("This bed is already planted.")
			elif seed_count(selected_crop) < 1: say("No seeds. Visit the General Store in town.")
			else:
				if selected_crop == "Turnip": seeds -= 1
				else: extra_seeds[selected_crop] -= 1
				health -= work_cost
				resources.play("seed", plot.position)
				plot.crop = selected_crop
				plot.last_growth_day = day
				plot.stage = 1
				plot.growth = 0.0
				resources.irrigate()
				say("Planted! Water daily. Premium crops planted after day 4 will not mature outdoors this season." if CROPS[selected_crop].days==24 else "Planted! Water the seed to help it grow.")
		1:
			if plot.stage == 1:
				if resources.state().water <= 0:
					say("Your watering can is empty. Refill it at the farm well.")
					return
				resources.state().water -= 1
				resources.play("water", plot.position)
				health -= work_cost
				plot.stage = 2
				say("Watered. This crop grows overnight. Water it again each new day.")
			elif plot.stage == 0: say("Plant a seed first.")
			else: say("This crop already has enough water.")
		2:
			if plot.stage == 3:
				if not backpack_has_room() or int(produce[plot.crop]) >= 999:
					say("Backpack full. Ship some items or buy a larger bag.")
					return
				health -= work_cost
				plot.stage = 1 if CROPS[plot.crop].regrow>0 else 0
				plot.growth = CROPS[plot.crop].days-CROPS[plot.crop].regrow if CROPS[plot.crop].regrow>0 else 0.0
				resources.play("harvest", plot.position)
				produce[plot.crop] += 1
				show_item_moment(plot.crop)
				harvests += 1
				say("%s harvested. Take it to the shipping station." % plot.crop)
			else: say("Harvest crops with golden leaves when ready.")
	if before!=int(plot.stage):
		if is_instance_valid(phone_ui):phone_ui.confirm_work()
		if repeating_tool>=0:pickup_time=minf(pickup_time,.34)
		save_game(false)

func save_game(show_message: bool = true, overnight_checkpoint: bool = false) -> void:
	if is_instance_valid(relationship_moment): return
	if choosing_character or not game_ready or (sleep_in_progress and not overnight_checkpoint): return
	if FileAccess.file_exists(SAVE_FILE):
		var previous = read_saved_json(SAVE_FILE)
		if usable_farm_save(previous):
			if int(previous.get("day",day)) != day:
				DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_FILE),ProjectSettings.globalize_path(SAVE_FILE+".daily"))
			DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_FILE), ProjectSettings.globalize_path(SAVE_FILE + ".bak"))
	var crop_data: Array = []
	for plot in plots:
		crop_data.append({"stage": plot.stage, "growth": plot.growth, "crop": plot.crop, "last_growth_day": plot.last_growth_day})
	var file := FileAccess.open(SAVE_FILE+".pending", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version": 26, "interior_progress": interior_progress, "festival_years": festival_years, "pick_level": pick_level, "harvest_level": harvest_level, "stored_items": stored_items, "backpack_level": backpack_level, "mine_lesson_seen": mine_lesson_seen, "ore_basket": ore_basket, "ore_shipping": ore_shipping, "ore_picked_days": ore_picked_days, "tea_lesson_seen": tea_lesson_seen, "tea_leaves": tea_leaves, "packed_tea": packed_tea, "tea_shipping": tea_shipping, "tea_picked_days": tea_picked_days, "fish_basket": fish_basket, "fish_shipping": fish_shipping, "fish_catches": fish_catches, "fishing_quest_stage": fishing_quest_stage, "tea_delivery_stage": tea_delivery_stage, "selected_crop": selected_crop, "extra_seeds": extra_seeds, "produce": produce, "shipping_queue": shipping_queue, "lost_item_stage": lost_item_stage, "day": day, "clock_minutes": clock_minutes, "health": health, "location": location, "shop_name": shop_name, "character": character_choice, "coins": coins, "seeds": seeds, "tool_level": tool_level, "friendship": friendship, "talked_on_day": talked_on_day, "seen_scenes": seen_scenes, "harvests": harvests, "x": player.position.x, "y": player.position.y, "plots": crop_data}))
		file.flush()
		file.close()
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_FILE+".pending"),ProjectSettings.globalize_path(SAVE_FILE))!=OK:
			if show_message: say("Could not replace the save. Your previous save is preserved.")
			return
		if show_message or overnight_checkpoint: say("✓ Farm saved.")
		if show_message and is_instance_valid(sound): sound.play_effect("save")
	elif show_message: say("Could not save. Check storage permissions.")

# Use the same check when loading and rotating backups. A parseable object
# can still be empty or contain invalid numbers. Early farms lacked a day.
static func valid_save_numbers(data:Dictionary,fields:Array)->bool:
	for field in fields:
		if not data.has(field):continue
		var value=data[field]
		if not (value is float or value is int or (value is String and value.is_valid_float())):return false
		if not is_finite(float(value)):return false
	return true

static func usable_farm_save(data:Variant)->bool:
	if not data is Dictionary:return false
	if not valid_save_numbers(data,["day","coins","version","x","y","clock_minutes","health","harvests","seeds","backpack_level","pick_level","harvest_level","tool_level","tea_leaves","packed_tea","tea_shipping","fish_catches","fishing_quest_stage","lost_item_stage","tea_delivery_stage"]):return false
	var progress=data.get("interior_progress")
	if progress is Dictionary and not valid_save_numbers(progress,["home","restoration"]):return false
	for field in ["stored_items","extra_seeds","produce","shipping_queue","friendship","talked_on_day","fish_basket","fish_shipping","ore_basket","ore_shipping"]:
		var counts=data.get(field)
		if counts is Dictionary and not valid_save_numbers(counts,counts.keys()):return false
	if data.get("plots") is Array:
		for plot in data.plots:
			if plot is Dictionary and not valid_save_numbers(plot,["stage","growth","last_growth_day"]):return false
	return data.has("day") or data.has("coins") or data.get("plots") is Array

static func read_farm_save(path:String)->Dictionary:
	for suffix in ["",".bak",".daily"]:
		if FileAccess.file_exists(path+suffix):
			var data=read_saved_json(path+suffix)
			if usable_farm_save(data):return data
	return {}

func load_game() -> void:
	if is_instance_valid(relationship_moment): close_dialogue()
	var parsed=read_farm_save(SAVE_FILE)
	if parsed.is_empty(): return
	save_loaded=true
	if is_instance_valid(polish):polish.grids.clear();polish.crossing_target=null
	held_gift="" # A held selection belongs to the current inventory session.
	for field in ["friendship", "talked_on_day"]:
		var values = parsed.get(field, {})
		if values is Dictionary and values.has("Yoshi"):
			values["Haruka"] = maxi(int(values.get("Haruka", 0)), int(values["Yoshi"]))
			values.erase("Yoshi")
	var saved_progress = parsed.get("interior_progress",{})
	interior_progress = saved_progress if saved_progress is Dictionary else {}
	for section in ["resources","construction","story"]:
		if interior_progress.has(section) and not interior_progress[section] is Dictionary: interior_progress.erase(section)
	if interior_progress.has("activities") and not interior_progress.activities is Array: interior_progress.erase("activities")
	interior_progress.home=clampi(int(interior_progress.get("home",0)),0,2)
	InteriorLife.add_plots(self,int(interior_progress.get("restoration",0)))
	coins = maxi(0, int(parsed.get("coins", 500)))
	festival_years = []
	var saved_festivals = parsed.get("festival_years", [])
	if saved_festivals is Array:
		for value in saved_festivals:
			var year := int(value)
			if year > 0 and not festival_years.has(year): festival_years.append(year)
	var saved_storage = parsed.get("stored_items", {})
	for item in stored_items:
		stored_items[item] = clampi(int(saved_storage.get(item, 0)), 0, storage_limit()) if saved_storage is Dictionary else 0
	backpack_level = clampi(int(parsed.get("backpack_level", 0)), 0, 2)
	seeds = clampi(int(parsed.get("seeds", 5)), 0, 999)
	selected_crop = str(parsed.get("selected_crop", "Turnip"))
	if not CROPS.has(selected_crop): selected_crop = "Turnip"
	for key in CROPS:
		for field in ["extra_seeds", "produce", "shipping_queue"]:
			var inventory = parsed.get(field, {})
			var count := clampi(int(inventory.get(key, 0)), 0, 999) if inventory is Dictionary else 0
			if field == "extra_seeds" and key != "Turnip": extra_seeds[key] = count
			elif field == "produce": produce[key] = count
			elif field == "shipping_queue": shipping_queue[key] = count
	pick_level = clampi(int(parsed.get("pick_level", 0)), 0, 1)
	harvest_level = clampi(int(parsed.get("harvest_level", 0)), 0, 1)
	tool_level = clampi(int(parsed.get("tool_level", 0)), 0, 1)
	friendship = {"Seira":0,"Shohei":0,"Akira":0,"Taro":0}
	var stored = parsed.get("friendship", {})
	if stored is Dictionary:
		for person in stored:
			if person in ["Seira", "Shohei", "Akira", "Taro"] or Cast.ROLES.has(person) or town.EXTRA_DIALOGUE.has(person) or person in preload("res://SchoolLife.gd").NAMES:
				friendship[person] = clampi(int(stored[person]), 0, 100)
	var stored_days = parsed.get("talked_on_day", {})
	talked_on_day = stored_days if stored_days is Dictionary else {}
	var scenes = parsed.get("seen_scenes", [])
	seen_scenes = scenes if scenes is Array else []
	set_character(str(parsed.get("character", "boy")))
	harvests = maxi(0, int(parsed.get("harvests", 0)))
	day = maxi(1, int(parsed.get("day", 1)))
	clock_minutes = clampf(float(parsed.get("clock_minutes", WAKE_MINUTE)), 0.0, 1439.999)
	health = clampf(float(parsed.get("health", MAX_HEALTH)), 0.0, MAX_HEALTH)
	for fish_name in FISH:
		var basket_data = parsed.get("fish_basket", {})
		var shipping_data = parsed.get("fish_shipping", {})
		fish_basket[fish_name] = clampi(int(basket_data.get(fish_name, 0)), 0, 999) if basket_data is Dictionary else 0
		fish_shipping[fish_name] = clampi(int(shipping_data.get(fish_name, 0)), 0, 999) if shipping_data is Dictionary else 0
	mine_lesson_seen = bool(parsed.get("mine_lesson_seen", false))
	for mineral in ORE:
		var bag = parsed.get("ore_basket", {})
		var box = parsed.get("ore_shipping", {})
		ore_basket[mineral] = clampi(int(bag.get(mineral, 0)), 0, 999) if bag is Dictionary else 0
		ore_shipping[mineral] = clampi(int(box.get(mineral, 0)), 0, 999) if box is Dictionary else 0
	ore_picked_days = [0, 0, 0, 0]
	var ore_days = parsed.get("ore_picked_days", [])
	if ore_days is Array:
		for i in range(mini(4, ore_days.size())): ore_picked_days[i] = maxi(0, int(ore_days[i]))
	tea_lesson_seen = bool(parsed.get("tea_lesson_seen", false))
	tea_leaves = clampi(int(parsed.get("tea_leaves", 0)), 0, 999)
	packed_tea = clampi(int(parsed.get("packed_tea", 0)), 0, 999)
	tea_shipping = clampi(int(parsed.get("tea_shipping", 0)), 0, 999)
	tea_picked_days = TEA_SPOTS.map(func(_spot):return 0)
	var picked = parsed.get("tea_picked_days", [])
	if picked is Array:
		for i in range(mini(TEA_SPOTS.size(), picked.size())): tea_picked_days[i] = maxi(0, int(picked[i]))
	fish_catches = maxi(0, int(parsed.get("fish_catches", 0)))
	fishing_quest_stage = clampi(int(parsed.get("fishing_quest_stage", 0)), 0, 3)
	# Validate the saved position against the restored rooms, including the kitchen.
	if interior.home_level != interior_progress.home:
		interior.apply_upgrade(interior_progress.home)
	var destination := Yard.HOME_DOOR + Vector2(0, 40)
	if OS.has_feature("ios") and int(parsed.get("version",1))<=17 and str(parsed.get("location","farm"))=="house": recovering_launch=true
	var indoors := str(parsed.get("location", "farm")) == "house" and not recovering_launch
	if indoors: destination = ROOM_ORIGIN + interior.ENTRY
	if int(parsed.get("version", 1)) >= 2 and not recovering_launch:
		var saved_position := Vector2(float(parsed.get("x", 450)), float(parsed.get("y", 1120)))
		if not indoors and str(parsed.get("location","farm"))=="farm":
			saved_position=yard_arrival(saved_position)
		if (indoors and interior.is_walkable(saved_position - ROOM_ORIGIN)) or (not indoors and is_walkable(saved_position)):
			destination = saved_position
		elif str(parsed.get("location","farm")) == "farm" and Rect2(Vector2.ZERO, WORLD).has_point(saved_position):
			var inset := FARM_BOUNDS.grow(-PLAYER_RADIUS - 1)
			var nearby := saved_position.clamp(inset.position, inset.end)
			if is_walkable(nearby): destination = nearby
	var crops = parsed.get("plots", [])
	# Reload replaces crop state, including beds absent from older save formats.
	for plot in plots:
		plot.stage=0;plot.growth=0.0;plot.crop="Turnip";plot.last_growth_day=day
	if crops is Array:
		for i in range(mini(crops.size(), plots.size())):
			if crops[i] is Dictionary:
				plots[i].stage = clampi(int(crops[i].get("stage", 0)), 0, 3)
				plots[i].crop = str(crops[i].get("crop", "Turnip"))
				if not CROPS.has(plots[i].crop): plots[i].crop = "Turnip"
				plots[i].growth = clampf(float(crops[i].get("growth", 0)), 0, CROPS[plots[i].crop].days) if int(parsed.get("version", 1)) >= 7 else 0.0
				plots[i].last_growth_day = int(crops[i].get("last_growth_day", day))
	set_location(indoors, destination)
	lost_item_stage = clampi(int(parsed.get("lost_item_stage", 0)), 0, 3)
	tea_delivery_stage = clampi(int(parsed.get("tea_delivery_stage", 0)), 0, 2)
	var saved_area := "farm" if recovering_launch else str(parsed.get("location", "farm"))
	if saved_area in ["town", "road"]:
		var origin := TOWN_ORIGIN if saved_area == "town" else ROAD_ORIGIN
		var point := Vector2(float(parsed.get("x", origin.x + 500)), float(parsed.get("y", 500))) - origin
		if saved_area=="town" and int(parsed.get("version",1))<23: point=town.arrival("farm")
		elif saved_area=="town" and int(parsed.get("version",1))<25: point=town.G.B.affine_inverse()*(Vector2(float(parsed.get("x",6000)),float(parsed.get("y",0)))-Vector2(6000,0)-town.G.ORIGIN)
		var valid: bool = town.is_walkable(point) if saved_area == "town" else Rect2(Vector2(30, 90), Vector2(940, 820)).has_point(point)
		travel_to(saved_area, point if valid else (town.safe_point(point) if saved_area == "town" else Vector2(500, 500)), false)
	elif regions.has(saved_area):
		var point := Vector2(float(parsed.get("x", 0)), float(parsed.get("y", 0))) - Vector2(REGION_ORIGINS[saved_area])
		if int(parsed.get("version",1))<25:
			var old_origins={"tea":Vector2(19600,-5775),"mountain":Vector2(18000,-6000),"harbor":Vector2(15000,0),"historic":Vector2(21000,0),"waterfall":Vector2(24000,0)}
			if int(parsed.get("version",1))<24:old_origins.tea=Vector2(12000,0);old_origins.mountain=Vector2(18000,0)
			point=Vector2(float(parsed.get("x",0)),float(parsed.get("y",0)))-old_origins[saved_area]
		elif saved_area=="historic" and int(parsed.get("version",1))==25:
			point=Vector2(float(parsed.get("x",0)),float(parsed.get("y",0)))-Vector2(-1411.59722,-3058.46230)
		travel_to(saved_area, regions[saved_area].safe_point(point), false)
	if saved_area == "shop" and (shops.has(str(parsed.get("shop_name", ""))) or parsed.get("shop_name","")=="Tea Processing Shed"):
		enter_shop(str(parsed.shop_name), true)
	say("Welcome back. Your farm has been restored.")

static func read_saved_json(path: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK: return null
	return parser.data

func update_walk(delta: float, moving: bool, direction: Vector2 = Vector2.ZERO, travel: float = -1.0) -> void:
	if is_instance_valid(perspective): direction=perspective.presentation_basis()*direction
	if direction.length() > 0.15:
		facing_direction = posmod(int(round((direction.angle()-PI/2)/(PI/4))),8)
	walk_distance = walk_distance+(travel if travel>=0 else delta*SPEED) if moving else 0.0
	var phase := int(walk_distance/STRIDE_DISTANCE)%4 if moving else 1
	var row := 0 if facing_direction==0 else (2 if facing_direction==4 else (1 if facing_direction in [1,2,3] else 3))
	var mirror := row==1
	var index := (3 if mirror else row)*4+phase
	var key := row*4+phase+(100 if location=="town" else 0)
	if key==walk_frame: return
	walk_frame=key
	farmer.texture=active_texture
	farmer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	farmer.flip_h=mirror
	farmer.region_rect=walk_regions[index]
	var world_scale:=0.35 if location=="town" else 1.0
	farmer.scale=Vector2.ONE*front_scale*world_scale
	farmer.position=side_offsets[index]*front_scale*world_scale
	if mirror: farmer.position.x*=-1
func set_character(choice: String) -> void:
	character_choice="girl" if choice=="girl" else "boy"
	active_texture=preload("res://CharacterArt.gd").walk(character_choice)
	var geometry=preload("res://Npc.gd").new()
	geometry.prepare_walk_geometry(character_choice,active_texture)
	walk_regions.assign(geometry.regions)
	side_offsets.assign(geometry.offsets)
	front_scale=geometry.height_scale*1.2
	geometry.free()
	walk_frame=-2
	update_walk(0,false)
func choose_character(choice: String) -> void:
	set_character(choice)
	choosing_character = false
	joystick.reset_stick()
	if is_instance_valid(character_picker): character_picker.queue_free()
	save_game(false)
	say("Welcome home. Your farmer is ready.")

func show_character_picker() -> void:
	if choosing_character or confirming_sleep or sleep_in_progress or dialogue_open: return
	choosing_character = true
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	character_picker = ColorRect.new()
	character_picker.color = Color(0.08, 0.18, 0.14, 0.56)
	hud.add_child(character_picker)
	character_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	character_picker.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", preload("res://ButtonArt.gd").panel())
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Choose your farmer"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("224b3e"))
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	for choice in ["boy", "girl"]:
		var texture: Texture2D = preload("res://CharacterArt.gd").walk(choice)
		var button := make_button("Girl" if choice == "girl" else "Boy", choose_character.bind(choice))
		button.custom_minimum_size = Vector2(186, 222)
		button.icon = null
		if texture:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2(texture.get_width()/4.0,0), texture.get_size() / 4.0)
			button.icon = atlas
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 162)
			button.add_theme_font_size_override("font_size", 21)
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.add_child(button)

func _draw() -> void:
	if location != "farm": return
	if interior_progress.get("greenhouse",false):
		preload("res://EntrancePaths.gd").draw_path(self,PackedVector2Array(FarmBuildings.GREENHOUSE_APPROACH),110)
	if interior_progress.has("construction"):
		draw_rect(Rect2(650,1020,150,65),Color("ead8af"))
		draw_string(ThemeDB.fallback_font,Vector2(660,1048),"Kenta's work",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("614b36"))
		draw_string(ThemeDB.fallback_font,Vector2(660,1075),"Ready tomorrow",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("614b36"))
	# CropPlant owns the crop sprites. Only soil and selection cues are drawn here.
	for i in range(plots.size()):
		var plot: Dictionary = plots[i]
		var pos: Vector2 = plot.position
		if plot.stage > 0:
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-28, -25), pos + Vector2(26, -28), pos + Vector2(29, 24), pos + Vector2(-25, 28)]), Color(0.24, 0.16, 0.10, 0.38 if plot.stage == 2 else 0.20))
		for row in range(3):
			var y := -15 + row * 15
			draw_line(pos + Vector2(-22, y), pos + Vector2(22, y + 1), Color(0.28, 0.18, 0.10, 0.3), 2)
		if i == nearest:
			for dx in [-1,1]:
				for dy in [-1,1]:
					var corner=pos+Vector2(dx*38,dy*33)
					var mark=PackedVector2Array([corner-Vector2(dx*16,0),corner,corner-Vector2(0,dy*15)])
					draw_polyline(mark,Color("583313ac"),7,true)
					draw_polyline(mark,Color("a5edff") if selected_tool==1 else Color("ffedac"),4,true)
		if i == nearest and plot.stage > 0:
			var nights: int = CROPS[plot.crop].days
			for n in range(nights):
				draw_circle(pos + Vector2((n - (nights - 1) / 2.0) * 11, 25), 4, Color("82976a") if n < int(plot.growth) else Color("d1c39e"))
			if plot.stage == 2:
				draw_colored_polygon(PackedVector2Array([pos + Vector2(24, -28), pos + Vector2(19, -18), pos + Vector2(29, -18)]), Color("86aeb1"))

func travel_to(area: String, point: Vector2, persist: bool = true) -> void:
	if is_instance_valid(perspective): perspective.cancel_outdoor_pan()
	if is_instance_valid(polish):polish.path.clear()
	if WeatherLife.forecast(day) == "Hurricane":
		set_location(true,ROOM_ORIGIN+interior.ENTRY)
		say("Hurricane: stay inside and sleep until tomorrow.")
		return
	if is_instance_valid(polish): polish.path.clear()
	clear_item_moment()
	stop_fishing()
	# Old waterfall saves and callers migrate into the shared shrine grounds.
	if area=="waterfall":
		area="historic";point=preload("res://ShrineFalls.gd").APPROACH
	# Migrate earlier saves from the removed connecting road.
	if area == "road":
		travel_to("town", town.design(Vector2(1200,2000)), persist)
		return
	if is_instance_valid(sound) and location=="shop": sound.play_effect("door")
	for room in shops.values():
		room.visible = false
		RenderingServer.canvas_item_clear(room.get_canvas_item())
	preload("res://InteriorArtwork.gd").textures.clear()
	if festival_active: end_festival()
	for region in regions.values(): region.visible = false
	if area == "farm":
		set_location(false, point)
	else:
		location = area
		if not is_instance_valid(relationship_moment): preload("res://DailyErrands.gd").visit(self,area)
		inside_house = false
		outdoor_world.visible = false
		interior.visible = false
		town.visible = area == "town"
		road.visible = area == "road"
		var origin: Vector2 = REGION_ORIGINS[area] if regions.has(area) else (TOWN_ORIGIN if area == "town" else ROAD_ORIGIN)
		var dimensions: Vector2 = regions[area].SIZE if regions.has(area) else (town.SIZE if area == "town" else road.SIZE)
		if regions.has(area): regions[area].visible = true
		var arrival: Vector2 = regions[area].safe_point(point) if regions.has(area) else (town.safe_point(point) if area=="town" else point)
		player.position = origin + arrival
		player.z_index=clampi(int(arrival.y/10),1,215) if area=="town" else 5
		player.collision_mask = 16 if regions.has(area) else (4 if area == "town" else 8)
		# Painted building fronts can extend beyond the logical lot checked by safe_point.
		if area in preload("res://OutdoorContinuity.gd").AREAS and is_instance_valid(polish):
			polish.recover_player()
		camera.limit_left = int(origin.x)
		camera.limit_top = 0
		camera.limit_right = int(origin.x + dimensions.x)
		camera.limit_bottom = int(dimensions.y)
		camera.offset = Vector2(0,-150) if area=="waterfall" else Vector2.ZERO
		fit_region_camera(dimensions)
		if area=="town": camera.zoom=Vector2.ONE*1.45;camera.offset=Vector2(0,-65)
		camera.reset_smoothing()
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	nearest = -1
	update_walk(0.0, false, Vector2.UP)
	say("Shrine Grounds. Follow the garden path left to Moonveil Falls." if area=="historic" else "Town · Shops and neighbors." if area == "town" else ("South Road. Town north, family farm south." if area == "road" else ("Highlands · Tea Country east, mine north, onsen west." if area=="mountain" else "Welcome to "+str(area).capitalize()+"." )))
	refresh_hud()
	queue_redraw()
	if persist: save_game(false)

func start_conversation(npc: Node2D) -> void:
	pending_request = ""
	talking_npc = npc
	npc.paused = true
	npc.face_player(player.position)
	var person: String = npc.first_name
	if not held_gift.is_empty():
		var item=held_gift
		held_gift=""
		var c=make_modal(person,true)
		dialogue_text.text="That item is no longer in your bag."
		preload("res://VillageDepth.gd").give(self,person,item)
		c.add_child(make_button("Close",close_dialogue))
		return
	if not friendship.has(person): friendship[person] = 0
	dialogue_lines.clear()
	if town.EXTRA_DIALOGUE.has(person): dialogue_lines.assign(town.EXTRA_DIALOGUE[person])
	if preload("res://SchoolLife.gd").DIALOGUE.has(person): dialogue_lines.assign(preload("res://SchoolLife.gd").DIALOGUE[person])
	if int(talked_on_day.get(person, -1)) != day:
		friendship[person] = mini(100, int(friendship[person]) + 1)
		talked_on_day[person] = day
	var first := int(friendship[person]) <= 1
	if Cast.DIALOGUE.has(person):
		dialogue_lines.assign(Cast.DIALOGUE[person])
	match person:
		"Seira":
			dialogue_lines = ["You're the new farmer, right? I'm Seira. Come by the store if you need seeds!", "I grew up here. Sometimes I wonder what life is like somewhere bigger. You'll have to tell me about your life before coming here."] if first else ["How is the farm coming along? Mum likes seeing someone put that old land to use.", "I'll be around the plaza after work. There's more to this town than the shop shelves!"]
		"Shohei":
			dialogue_lines = ["I'm Shohei. I work at the forge with Gen. Treat your tools well and they'll return the favor.", "We're trying out a lighter watering can. Stop by the Blacksmith if farm work is wearing you out."] if first else ["Still farming? Good. I thought you might give up after the first sore morning.", "Gen has his way of doing things. I'm figuring out mine. There's room for both, I think."]
		"Akira":
			dialogue_lines = ["Welcome! I'm Akira, the mayor. It's good to see someone back on your family's land.", "The store sells seeds, the café has a hot meal, and the forge can help with your tools. Take your time settling in."] if first else ["Every restored field makes this place feel a little more alive.", "The roads lead to tea country, the harbor, and the mountains. We'll have more to explore as the town grows."]
		"Taro":
			dialogue_lines = ["Taro. I'm the town police officer. Let me know if you need a hand finding your way.", "My younger brother Jiro runs the fire station. He's the loud one. You'll hear him before you meet him."] if first else ["Keeping well? Don't work yourself into the ground. Even an ambitious farmer needs sleep.", "I make a few rounds each day. If I'm not at the police box, try the main road or plaza."]
	var ordinary_lines=dialogue_lines.duplicate()
	if person == "Taro":
		if lost_item_stage == 0:
			pending_request = "wallet"
			dialogue_lines = ["Someone lost a wallet near Haruka's archive. Could you look inside the library in town?", "Bring it back to me when you find it. I'll make sure it reaches its owner."]
		elif lost_item_stage == 1:
			dialogue_lines = ["Try Haruka's library in town. Look beside the old maps."]
		elif lost_item_stage == 2:
			lost_item_stage = 3
			coins += 75
			friendship.Taro = mini(100, int(friendship.Taro) + 5)
			dialogue_lines = ["That's the missing wallet! Thank you. I'll get it back to its owner.", "Here's ¥75 for your help. It's good to have you looking out for the town."]
	if person == "Hiro" and not mine_lesson_seen:
		mine_lesson_seen = true
		dialogue_lines = ["The mine is north of the lodge road. There's a spare pick inside.", "Each rock costs 4 HP. Ship copper and iron from your basket.", "Rest at Emi's lodge. The ore returns each morning."]
	if person == "Sachiko" and not tea_lesson_seen:
		tea_lesson_seen = true
		dialogue_lines = ["Pick three rows by the path and three west of the farmhouse.", "At the farmhouse counter, two handfuls make one packet.", "Ship each for ¥45. Pick again tomorrow."]
	if person == "Mika":
		if tea_delivery_stage == 0:
			pending_request = "tea"
			dialogue_lines = ["Could you take this tea parcel to Naomi at the café?", "I'll pay you ¥40. There's no rush."]
		elif tea_delivery_stage == 1:
			dialogue_lines = ["The tea parcel is for Naomi at the café. Thank you for taking it over."]
	if person == "Naomi" and tea_delivery_stage == 1:
		tea_delivery_stage = 2
		coins += 40
		friendship.Mika = mini(100, int(friendship.Mika) + 3)
		friendship.Naomi = mini(100, int(friendship.Naomi) + 3)
		dialogue_lines = ["Tea from Mika? Lovely! I'll brew some for the café.", "Here's ¥40 for bringing it over. Tell Mika I'll put a pot on tomorrow."]
	if person == "Ken" and fishing_quest_stage == 0:
		pending_request = "fishing"
		dialogue_lines = ["Borrow my rod at either fishing spot in the harbor.", "Cast, then tap Catch when the float dips. Tell Masao about your first fish."]
	if person == "Masao":
		if fishing_quest_stage == 1:
			dialogue_lines = ["Try the marked harbor spots. Wait for the bite before pressing Catch. Then come back and tell me."]
		elif fishing_quest_stage == 2:
			fishing_quest_stage = 3
			coins += 50
			friendship.Masao = mini(100, int(friendship.Masao) + 3)
			friendship.Ken = mini(100, int(friendship.Ken) + 3)
			dialogue_lines = ["Your first catch! Nicely done. Here's ¥50 to help you get started.", "Fish go into your basket. Drop them at the shipping station to get paid tomorrow."]
	var delivery_message: String = preload("res://TownActivities.gd").deliver_to(self,person)
	if not delivery_message.is_empty(): dialogue_lines.append(delivery_message)
	# Only casual visits rotate topics. Never displace a lesson, delivery or reward.
	var casual=dialogue_lines==ordinary_lines and pending_request.is_empty()
	if casual and not first:preload("res://VillageDepth.gd").conversation(self,person)
	dialogue_index = 0
	make_modal(person, true)
	dialogue_text.text = "\n".join(dialogue_lines)
	if casual and not first and preload("res://VillageDepth.gd").LIKES.has(person):
		dialogue_panel.get_child(0).get_node("ConversationPages").favorite(preload("res://VillageDepth.gd").LIKES[person])
	if pending_request != "":
		dialogue_panel.get_child(0).get_node("ConversationPages").set_role("Request")
		dialogue_text.get_parent().add_child(make_button("Accept request", accept_story_request))
		dialogue_text.get_parent().add_child(make_button("Not now", close_dialogue))
	else:
		dialogue_text.get_parent().add_child(make_button("Close", close_dialogue))
		preload("res://Relationships.gd").conversation_actions(self,person,dialogue_text.get_parent())
		preload("res://StoryArc.gd").conversation_button(self,person,dialogue_text.get_parent())
		if person=="Mika" and Traditions.boat_stage(self)==1 and Traditions.at_tea(self):
			dialogue_text.get_parent().add_child(make_button("First picking",Traditions.lesson.bind(self)))
		if person=="Seira" and Traditions.state(self).has("memory"):
			dialogue_text.get_parent().add_child(make_button("Our first supper",Traditions.memory.bind(self)))
	save_game(false)

func accept_story_request() -> void:
	match pending_request:
		"tea": tea_delivery_stage = 1
		"wallet": lost_item_stage = 1
		"fishing": fishing_quest_stage = 1
		_: return
	close_dialogue()
	save_game(false)
	say("Request accepted. Open Bag > Requests to review your objective.")

func make_modal(title: String, portrait: bool = false, narrative: bool = false, thumb_bar: bool = true) -> VBoxContainer:
	# Replace only the panel, preserving an active conversation and its request.
	discard_dialogue_panel()
	dialogue_open = true
	if is_instance_valid(polish): polish.path.clear()
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	dialogue_panel = ColorRect.new()
	# Keep a touch blocker without painting a seam above the thumb controls.
	dialogue_panel.color = Color.TRANSPARENT
	hud.add_child(dialogue_panel)
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel",preload("res://ButtonArt.gd").panel())
	dialogue_panel.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -minf(205 if portrait else 350,get_viewport_rect().size.y-36)
	panel.offset_bottom = -20
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 27)
	name_label.add_theme_color_override("font_color",Color("224b3e"))
	column.add_child(name_label)
	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text.add_theme_font_size_override("font_size", 25 if portrait and preload("res://PlayerComfort.gd").settings(self).get("large_text",false) else 21)
	dialogue_text.add_theme_color_override("font_color",Color("37483e"))
	column.add_child(dialogue_text)
	if portrait or narrative:
		name_label.add_theme_font_size_override("font_size",23)
		var compact=preload("res://CompactConversation.gd").new()
		panel.add_child(compact)
		compact.setup(self,panel,column,preload("res://CharacterArt.gd").portrait(title,true) if portrait else null,close_dialogue)
		if portrait and Cast.is_love_interest(title,character_choice):
			preload("res://Relationships.gd").name_heart(self,title,name_label)
			preload("res://Relationships.gd").style_portrait(self,title,compact.picture)
		if portrait:compact.animate_face(title)
	if not portrait and not narrative:
		preload("res://MenuTiles.gd").heading(name_label,title)
		preload("res://MenuTiles.gd").arrange.call_deferred(self,column)
	if thumb_bar and not portrait and not narrative and preload("res://ThumbMenu.gd").enabled():preload("res://ThumbMenu.gd").new().install(self,dialogue_panel,panel)
	refresh_hud()
	return column

func limit_modal_width(max_width:float) -> void:
	var overlay:Control=dialogue_panel
	var panel:Control=overlay.get_child(0)
	var fit=func():
		var insets=hud_insets(overlay.size)
		var width=minf(max_width,maxf(1,overlay.size.x-insets.x-insets.z))
		var left=insets.x+(overlay.size.x-insets.x-insets.z-width)*0.5
		panel.offset_left=roundf(left)
		panel.offset_right=roundf(left+width-overlay.size.x)
	overlay.resized.connect(fit)
	fit.call()

func advance_dialogue() -> void:
	if not dialogue_open: return
	var pages=dialogue_panel.get_child(0).get_node_or_null("ConversationPages")
	if pages and pages.next.is_visible_in_tree():
		pages.turn(1)
		return
	if active_scene != "":
		advance_scene()
		return
	close_dialogue()

func discard_dialogue_panel() -> void:
	if is_instance_valid(dialogue_panel):
		dialogue_panel.hide()
		dialogue_panel.queue_free()
	dialogue_panel = null
	dialogue_text = null

func close_dialogue() -> void:
	if is_instance_valid(relationship_moment): relationship_moment.finish()
	if has_node("VillagePlaces"): get_node("VillagePlaces").stand_up()
	pending_request = ""
	if is_instance_valid(farm_visitor): farm_visitor.queue_free()
	farm_visitor = null
	for record in scene_actors:
		var actor = record.npc
		if actor.get_parent() != record.parent: actor.reparent(record.parent, false)
		actor.position = record.position
		actor.scale=record.get("scale",Vector2.ONE)
		actor.paused = record.paused
		actor.visible=record.get("visible",true)
		actor.label.visible=record.get("label_visible",true)
		actor.z_index=record.get("z_index",5)
		actor.show_frame(record.facing, 1)
	scene_actors.clear()
	if is_instance_valid(talking_npc): talking_npc.paused = festival_active or (location == "shop" and shops[shop_name].residents.find(talking_npc) == 0)
	talking_npc = null
	active_scene = ""
	dialogue_open = false
	discard_dialogue_panel()
	joystick.reset_stick()
	refresh_hud()

# Service cards already put all actions in reach. A thumb bar would repeat the purchase.
func make_service_card(title: String) -> VBoxContainer:
	return make_modal(title, false, false, false)

func open_service(service: String) -> void:
	if service=="Tea Processing Shed":service="Tea Farmhouse" # Older saves and route bookmarks.
	if service=="School":
		var c=make_modal("Village School")
		dialogue_text.text="Lessons: weekdays, 9 AM to 2 PM. The playground is beside the library. Nao teaches the children about the valley, reading and growing things."
		c.add_child(make_button("Close",close_dialogue));return
	if service=="Restaurant":
		var menu=make_service_card("Restaurant")
		dialogue_text.text="A warm meal made with seasonal produce."
		menu.add_child(make_button("Enjoy a meal · ¥30",purchase_meal))
		menu.add_child(make_button("Back",close_dialogue))
		preload("res://MenuTiles.gd").service(self,menu,"Restaurant",30)
		return
	if service=="Ranch":
		BarnLife.open_manager(self);return
	if service=="Veterinarian":
		preload("res://RanchServices.gd").vet_menu(self);return
	if service in ["Carpentry", "Mountain Carpentry"]:
		InteriorLife.open_carpentry(self)
		return
	if service == "Onsen Resort":
		open_onsen()
		return
	if service == "Mine":
		say("Walk to a rock and press Mine. Exit through the south doorway.")
		return
	if service == "Archive":
		preload("res://TownActivities.gd").library(self)
		return
	if service == "Town Hall":
		preload("res://TownActivities.gd").hall(self)
		return
	if REGIONAL_ROOMS.has(service):
		var column := make_service_card(service) if service == "Mountain Lodge" else make_modal(service)
		dialogue_text.text = {"Archive": "Old maps and family records preserve the town's history. Talk to Haruka to learn more.", "Shrine Residence": "Rei prepares tea and festival plans here. Walk over to talk.", "Mountain Lodge": "Emi welcomes walkers here. Rest at the lodge for ¥30 to recover 30 Health.", "Tea Farmhouse": "Sachiko and Mika welcome you to their farmhouse. A sitting area and family rooms overlook the tea fields.", "Harbor Homes": "Ken and Masao have rooms near the harbor. Talk to them about life on the coast.", "Fishing Shop": "Masao keeps tackle and repairs gear here. Fishing equipment purchases will come in a later draft.", "Hiro Cabin": "Hiro keeps field notes and trail supplies in his cabin. Walk over to talk about the mountains."}[service]
		if service == "Tea Farmhouse":
			if Traditions.boat_stage(self)==1:column.add_child(make_button("First picking with Mika",Traditions.lesson.bind(self)))
			dialogue_text.text = "Fresh leaves: %d · Packed tea: %d\nTwo handfuls make one packet. Ship packets for ¥45 each." % [tea_leaves, packed_tea]
			column.add_child(make_button("Pack tea · 2 leaves", process_tea))
			column.add_child(make_button("Brew tea with today's guest", preload("res://TeaTasting.gd").open.bind(self)))
			column.add_child(make_button("Tasting notebook", preload("res://TeaTasting.gd").notebook.bind(self)))
		if service == "Mountain Lodge":
			dialogue_text.text="Rest by the fire before the next trail."
			column.add_child(make_button("Rest · ¥30", purchase_meal.bind(true)))
		column.add_child(make_button("Close", close_dialogue))
		if service=="Mountain Lodge":preload("res://MenuTiles.gd").service(self,column,"Mountain Lodge",30)
		return
	if service in ["Town Hall", "Police Box", "Fire Station"]:
		var column := make_modal(service)
		dialogue_text.text = {"Town Hall": "Welcome to town hall. Akira can tell you about the community. The noticeboard outside Town Hall lists the upcoming events.", "Police Box": "Taro keeps watch over the town. Walk over to talk with him. Ask him about any lost property that needs returning.", "Fire Station": "Jiro and Yuta prepare equipment here between calls. Walk over to talk with them. Keep the station approach clear for their equipment."}[service]
		column.add_child(make_button("Close", close_dialogue))
		return
	if service == "Clinic":
		var column := make_service_card("Clinic · Dr. Kenji")
		dialogue_text.text = "Dr. Kenji can restore your health in full."
		column.add_child(make_button("Treatment · ¥50", clinic_treatment))
		column.add_child(make_button("Close", close_dialogue))
		preload("res://MenuTiles.gd").service(self,column,"Hospital",100)
		return
	if service == "Inn":
		preload("res://TownActivities.gd").inn(self)
		return
	if service == "General Store":
		if clock_minutes < 480 or clock_minutes >= 1080:
			say("General Store opens 8 AM–6 PM. Come back during the day.")
			return
		preload("res://FieldJournal.gd").new().shop(self)
	elif service == "Café":
		if clock_minutes < 720 or clock_minutes >= 1140:
			say("Naomi's café opens noon–7 PM. Lunch will be ready then.")
			return
		preload("res://TownActivities.gd").cafe(self)
	elif service == "Blacksmith":
		if clock_minutes < 420 or clock_minutes >= 1020:
			say("The forge opens 7 AM–5 PM.")
			return
		var column := make_modal("Blacksmith · Gen")
		dialogue_panel.get_child(0).offset_top = -380
		dialogue_text.text = "Bring ore in your backpack. Money ¥%d\nCopper %d · Iron %d. Upgrades reduce work Health." % [coins, ore_basket.Copper, ore_basket.Iron]
		if tool_level == 0: column.add_child(make_button("Light watering can · ¥100 + 2 Copper", preload("res://EverydayLife.gd").confirm_purchase.bind(self,"Light watering can","¥100 and 2 Copper. Reduces watering effort.",purchase_upgrade)))
		if pick_level == 0: column.add_child(make_button("Copper pick · ¥150 + 2 Copper", preload("res://EverydayLife.gd").confirm_purchase.bind(self,"Copper pick","¥150 and 2 Copper. Reduces mining effort.",purchase_ore_upgrade.bind("pick"))))
		if harvest_level == 0: column.add_child(make_button("Harvest tools · ¥250 + 2 Iron", preload("res://EverydayLife.gd").confirm_purchase.bind(self,"Harvest tools","¥250 and 2 Iron. Reduces harvesting effort.",purchase_ore_upgrade.bind("harvest"))))
		column.add_child(make_button("Farm equipment",preload("res://FarmAutomation.gd").menu.bind(self,"tractor")))
		column.add_child(make_button("Tool care workshop",InteriorLife.open_room.bind(self,"Blacksmith")))
		if tool_level + pick_level + harvest_level == 3: dialogue_text.text += "\nAll three tools are upgraded."
		column.add_child(make_button("Leave", close_dialogue))
	else:
		var column := make_modal(service)
		dialogue_text.text = {"Town Hall": "Akira is often outside visiting residents. You may find him around the plaza.", "Clinic": "Kenji and Aya work here. Clinic visits are coming in a later draft.", "Inn": "Yumi and Hana run the inn. Guest rooms are coming in a later draft.", "Police Box": "Taro is out on patrol. Try the main road or plaza.", "Fire Station": "Jiro and Yuta work here. The station interior is coming in a later draft."}.get(service, "This building is not open yet.")
		column.add_child(make_button("Leave", close_dialogue))
	# Conversation continue control is separate from purchase buttons.

func purchase_seeds() -> void:
	purchase_crop_seeds("Turnip")

func purchase_crop_seeds(crop_name: String, packs:int=1) -> void:
	if packs<1 or packs>20 or not CROPS.has(crop_name): return
	if not interior_progress.get("greenhouse",false) and not preload("res://CropCatalog.gd").in_season(crop_name,day):
		dialogue_text.text="These seeds return next season. A greenhouse unlocks all seeds year-round.";return
	if coins < CROPS[crop_name].pack*packs:
		dialogue_text.text = "Not enough money for that pack."
		return
	if seed_count(crop_name)+5*packs > 999:
		dialogue_text.text = "Your seed bag is full."
		return
	coins -= CROPS[crop_name].pack*packs
	if is_instance_valid(sound): sound.play_effect("purchase")
	if crop_name == "Turnip": seeds += 5*packs
	else: extra_seeds[crop_name] += 5*packs
	dialogue_text.text = "%s seeds: %d · Money ¥%d" % [crop_name, seed_count(crop_name), coins]
	save_game(false)
	refresh_hud()

func purchase_meal(resting: bool = false) -> void:
	# A queued second press can arrive after the meal has closed its card.
	if not dialogue_open or not is_instance_valid(dialogue_text): return
	if health >= MAX_HEALTH:
		dialogue_text.text = "You already feel fully rested." if resting else "You already have full Health."
		return
	if coins < 30:
		dialogue_text.text = "A rest costs ¥30." if resting else "A meal costs ¥30."
		return
	coins -= 30
	if is_instance_valid(sound): sound.play_effect("purchase")
	health = minf(MAX_HEALTH, health + 30)
	if not resting:perspective.gestures.meal(self)
	dialogue_text.text = "%s · Health %d / 100 · Money ¥%d" % ["Rested" if resting else "Meal enjoyed", int(health), coins]
	save_game(false)
	refresh_hud()
	if not resting:
		close_dialogue()
		say("Meal enjoyed · HP %d / 100" % health)

func purchase_upgrade() -> void:
	purchase_ore_upgrade("water")

func purchase_ore_upgrade(kind: String) -> void:
	if kind not in ["water", "pick", "harvest"]: return
	if (kind == "water" and tool_level > 0) or (kind == "pick" and pick_level > 0) or (kind == "harvest" and harvest_level > 0): return
	var price: int = {"water": 100, "pick": 150, "harvest": 250}[kind]
	var mineral: String = "Iron" if kind == "harvest" else "Copper"
	if clock_minutes < 420 or clock_minutes >= 1020:
		dialogue_text.text = "The forge is closed. Return between 7 AM and 5 PM."
		return
	if coins < price or int(ore_basket[mineral]) < 2:
		dialogue_text.text = "This upgrade needs ¥%d and 2 %s in your backpack. Chest ore must be collected first." % [price, mineral]
		return
	coins -= price
	if is_instance_valid(sound): sound.play_effect("purchase")
	ore_basket[mineral] -= 2
	if kind == "water": tool_level = 1
	elif kind == "pick": pick_level = 1
	else: harvest_level = 1
	close_dialogue()
	var result_column := make_modal("Gen’s forge · tool upgraded")
	result_column.add_child(make_button("Close", close_dialogue))
	dialogue_text.text = "Upgrade ready: watering %d, mining %d, harvesting %d Health." % [2 - tool_level, 4 - pick_level * 2, 3 - harvest_level * 2]
	preload("res://ForgeMoment.gd").show_on(self)
	save_game(false)
	refresh_hud()

func service_door(service: String) -> Vector2:
	for building in town.BUILDINGS:
		if building.name == service: return building.door * town.ART_SCALE
	return Vector2(-1000, -1000)

func shop_opening_hours() -> Dictionary:
	return {"School":Vector2(480,1080),"Restaurant":Vector2(660,1260),"Ranch":Vector2(480,1080),"Veterinarian":Vector2(480,1080),"General Store": Vector2(480, 1080), "Blacksmith": Vector2(420, 1020), "Café": Vector2(720, 1140), "Inn": Vector2(360, 1320), "Clinic": Vector2(540, 1020), "Town Hall": Vector2(540, 1020), "Police Box": Vector2(360, 1320), "Fire Station": Vector2(360, 1320), "Archive": Vector2(540, 1080), "Shrine Residence": Vector2(360, 1200), "Mountain Lodge": Vector2(360, 1200), "Tea Farmhouse": Vector2(360, 1200), "Harbor Homes": Vector2(360, 1200), "Fishing Shop": Vector2(360, 1080), "Hiro Cabin": Vector2(360, 1200), "Mine": Vector2(0, 1440), "Carpentry":Vector2(480,1080), "Onsen Resort":Vector2(480,1260), "Barn":Vector2(0,1440),"Greenhouse":Vector2(0,1440),"Upper Floor":Vector2(0,1440)}

func open_station_notices() -> void:
	var column := make_modal("Town Notices")
	dialogue_text.text = "Town notices · Beside Town Hall"
	column.add_child(make_button("Calendar · festivals and birthdays",open_calendar))
	column.add_child(make_button("Shop opening hours",open_shop_hours.bind(true)))
	column.add_child(make_button("Community requests",VolunteerRequests.journal.bind(self)))
	column.add_child(make_button("Close",close_dialogue))

func open_shop_hours(from_square:bool=false) -> void:
	var column := make_modal("Shop opening hours")
	dialogue_panel.get_child(0).offset_top = -380
	dialogue_text.text = "Kenta's workshop is in the village."
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 160)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var label := Label.new()
	label.text = ""
	var schedule := shop_opening_hours()
	for service in schedule:
		var hours: Vector2 = schedule[service]
		label.text += "%s: %02d:%02d – %02d:%02d\n" % [service, int(hours.x) / 60, int(hours.x) % 60, int(hours.y) / 60, int(hours.y) % 60]
	scroll.add_child(label)
	column.add_child(make_button("Back to noticeboard", open_station_notices if from_square else open_noticeboard))
	column.add_child(make_button("Close", close_dialogue))

func open_noticeboard() -> void:
	var column := make_modal("Festival Green Noticeboard")
	# A scrollable catalog makes every original scene available for critique.
	dialogue_panel.get_child(0).offset_top = -380
	dialogue_text.text = "Check festival dates, volunteer requests, and opening hours here. Scene previews are below."
	dialogue_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 160)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if gathering_available(): list.add_child(make_button("Join today’s Spring Gathering", start_scheduled_gathering))
	list.add_child(make_button("Festival calendar", open_calendar))
	list.add_child(make_button("Requests & volunteering", VolunteerRequests.journal.bind(self)))
	list.add_child(make_button("Shop opening hours", open_shop_hours))
	list.add_child(make_button("Community requests and restoration", InteriorLife.open_projects.bind(self)))
	list.add_child(make_button("Spring Gathering · Preview", begin_festival))
	for title in CharacterScenes.SCENES:
		list.add_child(make_button(title + (" · Seen" if seen_scenes.has(title) else ""), start_scene.bind(title)))
	column.add_child(make_button("Leave", close_dialogue))

func start_scene(title: String) -> void:
	close_dialogue()
	travel_to("town", town.design(Vector2(1200,1090)), false)
	scene_steps = CharacterScenes.SCENES[title]
	scene_step = 0
	active_scene = title
	var names: Array = []
	for step in scene_steps:
		if not names.has(step[0]): names.append(step[0])
	var all: Array = town.npcs.duplicate()
	all.append_array(town.visitors)
	for area in regions.values(): all.append_array(area.npcs)
	for actor in all:
		if not names.has(actor.first_name): continue
		scene_actors.append({"npc": actor, "parent": actor.get_parent(), "position": actor.position, "paused": actor.paused, "facing": actor.facing, "scale":actor.scale,"visible":actor.visible,"label_visible":actor.label.visible,"z_index":actor.z_index})
		if actor.get_parent() != town: actor.reparent(town, false)
		actor.visible = true
		actor.position = town.safe_npc_point(town.design(Vector2(1200,910))+Vector2((names.find(actor.first_name)-(names.size()-1)*0.5)*55,0))
		actor.scale=Vector2.ONE*.35
		actor.paused = true
		actor.show_frame(0, 1)
	show_scene_step()

func show_scene_step() -> void:
	var step: Array = scene_steps[scene_step]
	var column := make_modal(step[0], true)
	dialogue_text.text = step[1]
	column.add_child(make_button("Continue  ▶", advance_scene))

func advance_scene() -> void:
	scene_step += 1
	if scene_step >= scene_steps.size():
		if not seen_scenes.has(active_scene): seen_scenes.append(active_scene)
		close_dialogue()
		save_game(false)
		return
	show_scene_step()

func begin_festival(spec: Dictionary = {}) -> void:
	current_festival = spec
	festival_center = Vector2(1200,910) if spec.is_empty() else SeasonalFestivals.center(spec.area)
	if spec.is_empty() or spec.area=="town": festival_center=town.design(festival_center)
	festival_origin = TOWN_ORIGIN if spec.is_empty() or spec.area == "town" else REGION_ORIGINS[spec.area]
	var host = town if spec.is_empty() or spec.area == "town" else regions[spec.area]
	scheduled_gathering = false
	close_dialogue()
	festival_active = true
	var view := get_viewport_rect().size
	camera.zoom = Vector2.ONE * maxf(0.48,maxf(view.x/host.SIZE.x,view.y/host.SIZE.y))
	festival_elapsed = 0.0
	festival_people.clear()
	var all: Array = town.npcs.duplicate()
	all.append_array(town.visitors)
	for area in regions.values(): all.append_array(area.npcs)
	if spec.has("people"): all = all.filter(func(npc): return npc.first_name in spec.people)
	for i in range(all.size()):
		var npc = all[i]
		festival_people.append({"npc": npc, "parent": npc.get_parent(), "position": npc.position, "paused": npc.paused, "facing": npc.facing, "scale":npc.scale,"visible":npc.visible,"label_visible":npc.label.visible,"z_index":npc.z_index})
		if npc.get_parent() != host: npc.reparent(host, false)
		npc.visible = true
		npc.scale=Vector2.ONE*(.35 if host==town else 1.0)
		npc.paused = true
		npc.label.visible = false
		npc.position = festival_center + Vector2(170 if not current_festival.is_empty() else 270, 0).rotated(TAU * i / all.size())
		if host.has_method("safe_npc_point"): npc.position=host.safe_npc_point(npc.position)
		elif host.has_method("safe_point"): npc.position=host.safe_point(npc.position)
		npc.show_frame(0, 1)
	player.position = festival_origin + festival_center + Vector2(0,110)
	festival_button.visible = true
	if is_instance_valid(tea_challenge_button): tea_challenge_button.queue_free()
	tea_challenge_button = make_button("Activity",SeasonalFestivals.open_activity.bind(self)) if not spec.is_empty() else make_button("Tea challenge",InteriorLife.festival_game.bind(self,0))
	hud.add_child(tea_challenge_button)
	tea_challenge_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tea_challenge_button.position = Vector2(get_viewport_rect().size.x/2-90,85)
	tea_challenge_button.size = Vector2(180,48)
	say("Spring Gathering rehearsal! Walk around, meet everyone, then End Festival.")
	refresh_hud()

func animate_festival() -> void:
	for i in range(festival_people.size()):
		var npc = festival_people[i].npc
		var angle := TAU * i / festival_people.size()
		npc.position = festival_center + Vector2(170 if not current_festival.is_empty() else 270, 0).rotated(angle) + Vector2(sin(festival_elapsed * 2.0 + i) * 8, cos(festival_elapsed * 3.0 + i) * 3)
		var host=npc.get_parent()
		if host.has_method("safe_npc_point"): npc.position=host.safe_npc_point(npc.position)
		elif host.has_method("safe_point"): npc.position=host.safe_point(npc.position)
		npc.show_frame(0, int(festival_elapsed * 5.0 + i) % 4)
		npc.z_index = int(npc.position.y / 10)

func end_festival() -> void:
	if is_instance_valid(tea_challenge_button): tea_challenge_button.queue_free()
	if not festival_active: return
	for record in festival_people:
		var npc = record.npc
		if npc.get_parent() != record.parent: npc.reparent(record.parent, false)
		npc.position = record.position
		npc.scale=record.get("scale",Vector2.ONE)
		npc.paused = record.paused
		npc.facing = record.facing
		npc.visible = record.get("visible",true)
		npc.label.visible = record.get("label_visible",true)
		npc.z_index = record.get("z_index",5)
		npc.show_frame(npc.facing, 1)
	SeasonalFestivals.finish(self)
	festival_people.clear()
	if scheduled_gathering:
		var year := int((day - 1) / 112) + 1
		if not festival_years.has(year):
			festival_years.append(year)
			coins += 100
			for person in friendship: friendship[person] = mini(100, int(friendship[person]) + 2)
			say("Spring Gathering complete! ¥100 and friendship with the town.")
		scheduled_gathering = false
		save_game(false)
	festival_active = false
	current_festival = {}
	town.ambient_period = -1
	festival_button.text = "End Festival"
	fit_region_camera(regions[location].SIZE if regions.has(location) else town.SIZE)
	if location=="town":refit_camera()
	festival_button.visible = false
	if toast_time <= 0: say("Thanks for joining the gathering. Town life resumes.")
	refresh_hud()

func enter_shop(service: String, restoring: bool = false) -> void:
	if service=="Tea Processing Shed":service="Tea Farmhouse" # Older saves and route bookmarks.
	if service=="Mountain Carpentry":service="Carpentry"
	if is_instance_valid(perspective): perspective.cancel_outdoor_pan()
	if not shops.has(service):
		open_service(service)
		return
	if not restoring:
		var hours := shop_opening_hours()
		if clock_minutes < hours[service].x or clock_minutes >= hours[service].y:
			say("%s is closed. Please return during opening hours." % service)
			return
	if is_instance_valid(sound): sound.play_effect("door")
	for room in shops.values():
		room.visible = false
		RenderingServer.canvas_item_clear(room.get_canvas_item())
	preload("res://InteriorArtwork.gd").textures.clear()
	for region in regions.values(): region.visible = false
	outdoor_world.visible = false
	interior.visible = false
	town.visible = false
	road.visible = false
	inside_house = false
	if is_instance_valid(polish): polish.path.clear()
	location = "shop"
	shop_name = service
	if not restoring: preload("res://DailyErrands.gd").visit(self,service)
	SHOP_ORIGIN = shops[service].position
	shops[service].visible = true
	shops[service].queue_redraw()
	if service == "Mine":
		shops.Mine.depleted = []
		for picked_day in ore_picked_days: shops.Mine.depleted.append(int(picked_day) >= day)
		shops.Mine.queue_redraw()
	if service == "Archive":
		shops[service].lost_item_visible = lost_item_stage == 1
		shops[service].queue_redraw()
	player.position = SHOP_ORIGIN + ShopScript.ENTRY
	player.collision_mask = 32
	player.velocity = Vector2.ZERO
	joystick.reset_stick()
	camera.limit_left = int(SHOP_ORIGIN.x)
	camera.limit_top = 0
	camera.limit_right = int(SHOP_ORIGIN.x + ShopScript.SIZE.x)
	camera.limit_bottom = int(ShopScript.SIZE.y)
	fit_region_camera(ShopScript.SIZE)
	camera.offset = Vector2.ZERO
	camera.reset_smoothing()
	say("Welcome to "+service+".")
	update_walk(0,false,Vector2.UP)
	refresh_hud()
	save_game(false)

func enter_outdoor_door(title:String) -> void:
	door_retry=1.0
	if title=="Home":enter_house()
	else:enter_shop(title)

func leave_shop() -> void:
	if location != "shop": return
	if shop_name == "Upper Floor":
		set_location(true,ROOM_ORIGIN+FarmBuildings.STAIRS+Vector2(0,90))
	elif shop_name == "Greenhouse":
		walk_to_area("farm",FarmBuildings.GREENHOUSE_DOOR+Vector2(0,100))
	elif shop_name == "Barn":
		walk_to_area("farm", BARN_DOOR + Vector2(0,110))
	elif REGIONAL_ROOMS.has(shop_name):
		walk_to_area(REGIONAL_ROOMS[shop_name][0], REGIONAL_ROOMS[shop_name][1] + Vector2(0,70))
	else:
		walk_to_area("town", town.return_point(shop_name))

func check_walk_exits(manual:Vector2=Vector2.ZERO) -> void:
	if preload("res://OutdoorContinuity.gd").cross(self): return
	if location == "shop":
		var point := player.position - SHOP_ORIGIN
		if point.y > 755 and absf(point.x - 550) < 110:
			leave_shop()
		return
	if festival_active or dialogue_open: return
	if inside_house:
		var local := player.position-ROOM_ORIGIN
		if local.distance_to(interior.EXIT)<20: leave_house()
		elif interior_progress.get("second_story",false) and local.distance_to(FarmBuildings.STAIRS)<45: enter_shop("Upper Floor")
		return
	if door_retry<=0 and not preload("res://PlayerComfort.gd").settings(self).get("manual_doors",false) and (not polish.path.is_empty() or manual.length()>.1):
		for door in preload("res://DoorEntry.gd").doors(self):
			if preload("res://DoorEntry.gd").wants(self,door) or preload("res://DoorEntry.gd").walking_in(self,door,manual):
				enter_outdoor_door(door.name)
				return
	match location:
		"road":
			var point := player.position - ROAD_ORIGIN
			if point.y < 70 and absf(point.x - 500) < 170:
				walk_to_area("town", town.design(Vector2(1200,2000)))
			elif point.y > 930 and absf(point.x - 500) < 170:
				walk_to_area("farm", FARM_EXIT + Vector2(0, 100))
func open_map() -> void:
	if choosing_character or confirming_sleep or sleep_in_progress or dialogue_open: return
	var column := make_modal("World map")
	dialogue_panel.get_child(0).offset_top=-minf(440,get_viewport_rect().size.y-30)
	dialogue_text.text="You are here · "+("Home" if inside_house else shop_name if location=="shop" else preload("res://WorldMiniMap.gd").AREA_NAMES.get(location,location.capitalize()))
	var map=preload("res://WorldMiniMap.gd").new();map.farm=self;map.expanded=true;map.custom_minimum_size=Vector2(360,260);map.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(map)
	column.add_child(make_button("Close",close_dialogue))

func open_guide() -> void:
	if choosing_character or confirming_sleep or sleep_in_progress or dialogue_open: return
	var column := make_modal("Field guide")
	dialogue_panel.get_child(0).offset_top = -370
	dialogue_text.text = "Walking\nUse the joystick or tap a clear spot. Approach a resident and press Talk.\n\nFarming\nPlant in season, water daily, pick ripe crops and ship them. The shipping station pays the next morning.\n\nAround town\nHead north for the Highlands, west for the harbor, northwest for the shrine or south for the farm."
	dialogue_text.add_theme_font_size_override("font_size", 18)
	preload("res://PlayerComfort.gd").scroll_text(self,column)
	column.add_child(make_button("Back to menu",preload("res://PlayerComfort.gd").open_settings.bind(self)))
	column.add_child(make_button("Village life & keepsakes",preload("res://VillageDepth.gd").collection.bind(self)))
	column.add_child(make_button("Let's explore", close_dialogue))



func clinic_treatment() -> void:
	if health >= MAX_HEALTH:
		dialogue_text.text = "You're already healthy. No treatment needed."
		return
	if coins < 50:
		dialogue_text.text = "Treatment costs ¥50. Resting at home can also restore Health."
		return
	coins -= 50
	if is_instance_valid(sound): sound.play_effect("purchase")
	health = MAX_HEALTH
	dialogue_text.text = "All better. Take care out there!"
	save_game(false)
	refresh_hud()
func seed_count(crop_name: String) -> int:
	return seeds if crop_name == "Turnip" else int(extra_seeds.get(crop_name,0))

func open_seed_picker() -> void:
	if dialogue_open or choosing_character or confirming_sleep: return
	var column := make_modal("Choose Seeds")
	dialogue_panel.get_child(0).offset_top = -410
	dialogue_text.text = "Outdoor seeds for this season. Water daily; plant premium crops by day 4."
	var seed_list=seed_scroll(column)
	for crop_name in CROPS:
		if not preload("res://CropCatalog.gd").in_season(crop_name,day):continue
		seed_list.add_child(make_button("%s · %d seeds · %d nights · sells ¥%d" % [crop_name, seed_count(crop_name), CROPS[crop_name].days, CROPS[crop_name].sale], choose_crop.bind(crop_name)))
	column.add_child(make_button("Close", close_dialogue))

func choose_crop(crop_name: String) -> void:
	selected_crop = crop_name
	close_dialogue()
	say("Selected %s seeds." % crop_name)
	save_game(false)

func shipment_count() -> int:
	var total:int=tea_shipping
	for goods in [shipping_queue,ore_shipping,fish_shipping,BarnLife.state(self).shipping]:
		for amount in goods.values():total+=int(amount)
	return total

func open_shipping() -> void:
	if dialogue_open: close_dialogue()
	var column := make_modal("Shipping Station")
	var basket=preload("res://ItemArtwork.gd").list_goods(self,column)
	var actions=HBoxContainer.new()
	column.add_child(actions)
	if basket>0:
		var ship_button := make_button("Ship %d goods" % basket if basket>1 else "Ship 1 item",ship_produce)
		preload("res://ButtonArt.gd").apply(ship_button,true)
		actions.add_child(ship_button)
	actions.add_child(make_button("Close", close_dialogue))
	for button in actions.get_children():
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y=58

func ship_produce() -> void:
	var kept:Dictionary={}
	var protected_items=preload("res://EverydayLife.gd").state(self).protected
	for item in protected_items:
		if protected_items[item]:
			kept[item]=carried_count(item);change_carried(item,-int(kept[item]))
	var shipped_count := backpack_count()-tea_leaves
	BarnLife.ship(self)
	for mineral in ORE:
		ore_shipping[mineral] += ore_basket[mineral]
		ore_basket[mineral] = 0
	tea_shipping += packed_tea
	packed_tea = 0
	for crop_name in CROPS:
		shipping_queue[crop_name] += produce[crop_name]
		produce[crop_name] = 0
	for fish_name in FISH:
		fish_shipping[fish_name] += fish_basket[fish_name]
		fish_basket[fish_name] = 0
	for item in kept: change_carried(item,int(kept[item]))
	save_game(false)
	open_shipping()
	dialogue_text.text = "Sent %d  ·  Payment arrives tomorrow." % shipped_count

func settle_farm_day() -> void:
	preload("res://EverydayLife.gd").receipt(self)
	for mineral in ORE:
		coins += int(ore_shipping[mineral]) * ORE[mineral]
		ore_shipping[mineral] = 0
	if shops.has("Mine"):
		shops.Mine.depleted = []
		for picked_day in ore_picked_days: shops.Mine.depleted.append(int(picked_day) >= day)
		shops.Mine.queue_redraw()
	coins += tea_shipping * 45
	tea_shipping = 0
	for plot in plots:
		if int(plot.get("last_growth_day", day)) >= day: continue
		plot.last_growth_day = day
		if plot.stage>0 and not preload("res://CropCatalog.gd").in_season(plot.crop,day):
			plot.stage=0;plot.growth=0;continue
		if WeatherLife.heatwave_growth(plot,day): continue
		if plot.stage == 2:
			plot.growth += 1
			plot.stage = 3 if plot.growth >= CROPS[plot.crop].days else 1
	for crop_name in CROPS:
		coins += int(shipping_queue[crop_name]) * CROPS[crop_name].sale
		shipping_queue[crop_name] = 0
	for fish_name in FISH:
		coins += int(fish_shipping[fish_name]) * FISH[fish_name]
		fish_shipping[fish_name] = 0
	apply_rain_watering()
	resources.irrigate()
	BarnLife.new_day(self)
	preload("res://FarmAutomation.gd").morning(self)
	FarmBuildings.new_day(self)
	queue_redraw()
func resident_room(person: String) -> String:
	if person=="Kenta" and interior_progress.has("construction"): return "Farm construction"
	var routine_room=preload("res://ResidentRoutine.gd").room_override(person,day,clock_minutes,is_rainy_day())
	if routine_room!="@default": return routine_room
	if is_rainy_day():
		var shelter={"Seira":"General Store","Keiko":"General Store","Shohei":"Blacksmith","Gen":"Blacksmith","Akira":"Town Hall","Kenji":"Clinic","Aya":"Clinic","Yumi":"Inn","Hana":"Restaurant","Naomi":"Café","Jiro":"Fire Station","Yuta":"Fire Station","Mika":"Tea Farmhouse","Sachiko":"Tea Farmhouse","Ken":"Harbor Homes","Masao":"Fishing Shop","Hiro":"Mountain Lodge","Emi":"Mountain Lodge","Haruka":"Archive","Rei":"Shrine Residence"}
		if shelter.has(person): return shelter[person]
	var morning := clock_minutes < 720
	var evening := clock_minutes >= 1080
	match person:
		"Seira": return "General Store" if morning or evening else ""
		"Keiko": return "Café" if clock_minutes >= 1080 and clock_minutes < 1200 else "General Store"
		"Shohei": return "Blacksmith" if morning or evening else ""
		"Gen": return "Blacksmith" if clock_minutes < 1020 else ""
		"Akira": return "Town Hall" if morning or clock_minutes >= 1200 else ("Café" if evening else "")
		"Taro": return "Police Box" if clock_minutes >= 1200 or (clock_minutes >= 660 and clock_minutes < 840) else ""
		"Kenji", "Aya": return "Clinic" if clock_minutes >= 540 and clock_minutes < 1020 else ""
		"Yumi": return "Inn"
		"Hana": return "Restaurant" if clock_minutes>=660 and clock_minutes<1260 else "Inn"
		"Naomi": return "Café" if clock_minutes >= 720 and clock_minutes < 1140 else ""
		"Jiro": return "Fire Station" if morning else ""
		"Yuta": return "Fire Station" if int((day + int(clock_minutes / 360)) % 2) == 0 else ""
		"Sachiko": return "Tea Farmhouse" if evening or not morning else ""
		"Mika": return "Tea Farmhouse" if evening else ""
		"Masao": return "Harbor Homes" if evening else ("Fishing Shop" if not morning else "")
		"Ken": return "Harbor Homes" if evening else ""
		"Hiro": return "Mountain Lodge" if evening else ""
		"Emi": return "Mountain Lodge" if not evening else ""
		"Haruka": return "Archive" if morning else ""
		"Rei": return ""
		"Kenta": return "Carpentry" if clock_minutes >= 480 and clock_minutes < 1080 else ""
	return ""

func update_resident_presence() -> void:
	if not is_instance_valid(town): return
	var event_override := festival_active or active_scene != ""
	for room_name in shops:
		for resident in shops[room_name].residents:
			resident.visible = not event_override and resident_room(resident.first_name) == room_name
	if event_override: return
	for resident in town.npcs:
		resident.visible = resident_room(resident.first_name) == ""
	for region in regions.values():
		for resident in region.npcs:
			resident.visible = resident_room(resident.first_name) == ""
func begin_fishing() -> void:
	clear_item_moment()
	if location != "harbor" or fishing_active: return
	if not backpack_has_room():
		say("Backpack full. Ship some items before fishing.")
		return
	if health < 2*WeatherLife.work_multiplier(self):
		say("Too tired to cast. Rest first.")
		return
	health -= 2*WeatherLife.work_multiplier(self)
	update_walk(0,false,Vector2.RIGHT)
	fishing_active = true
	fishing_elapsed = 0
	joystick.reset_stick()
	regions.harbor.fishing_spot = player.position - REGION_ORIGINS.harbor
	regions.harbor.fishing_state = 1
	save_game(false)
	refresh_hud()

func stop_fishing() -> void:
	fishing_active = false
	if regions.has("harbor"):
		regions.harbor.fishing_state = 0

func catch_fish() -> void:
	if not fishing_active: return
	if fishing_elapsed < 2:
		say("Wait until the float dips.")
		return
	if fishing_elapsed > 4:
		stop_fishing()
		say("The fish got away.")
		return
	var fish_name: String = FISH.keys()[fish_catches % FISH.size()]
	if not backpack_has_room() or fish_basket[fish_name] >= 999:
		stop_fishing()
		say("Backpack full. Use the shipping station or buy a larger bag.")
		return
	fish_basket[fish_name] += 1
	show_item_moment(fish_name)
	fish_catches += 1
	if fishing_quest_stage == 1: fishing_quest_stage = 2
	stop_fishing()
	say("Caught %s! Shipping value ¥%d." % [fish_name, FISH[fish_name]])
	save_game(false)
	refresh_hud()
func nearby_tea_row() -> int:
	var foot:Vector2 = player.position - REGION_ORIGINS.tea
	var nearest := -1
	var reach := 70.0
	for i in range(TEA_SPOTS.size()):
		var target:Vector2 = TEA_SPOTS[i]
		if i >= NORTH_TEA_START:
			target.y -= 35
			target.x = clampf(foot.x,target.x-145,target.x+145)
		var distance := foot.distance_to(target)
		if distance < reach:
			reach = distance
			nearest = i
	return nearest

func harvest_tea() -> void:
	if location != "tea": return
	var i := nearby_tea_row()
	if i >= 0:
		if tea_picked_days[i] >= day:
			say("This row needs to rest. Come back tomorrow.")
			return
		if health < 2*WeatherLife.work_multiplier(self) or tea_leaves >= 999 or not backpack_has_room():
			say("Rest or make room in your leaf basket first.")
			return
		tea_picked_days[i] = day
		resources.play("harvest",player.position)
		tea_leaves += 1
		show_item_moment("Tea leaves")
		health -= 2*WeatherLife.work_multiplier(self)
		say("Fresh tea leaves collected. Basket: %d." % tea_leaves)
		save_game(false)
		refresh_hud()
		return

func process_tea() -> void:
	if location != "shop" or shop_name != "Tea Farmhouse": return
	if tea_leaves < 2 or packed_tea >= 999:
		dialogue_text.text = "Bring two handfuls of fresh tea leaves to make a packet."
		return
	tea_leaves -= 2
	packed_tea += 1
	dialogue_text.text = "One packet ready. Leaves: %d · Packets: %d. Ship at your farm for ¥45 each." % [tea_leaves, packed_tea]
	save_game(false)

func mine_ore(selected_rock: int = -1) -> void:
	if location != "shop" or shop_name != "Mine": return
	for i in range(MINE_SPOTS.size()):
		if selected_rock >= 0:
			if selected_rock != i: continue
		elif (player.position - SHOP_ORIGIN).distance_to(MINE_SPOTS[i]) >= 60: continue
		var mineral: String = "Copper" if i % 2 == 0 else "Iron"
		if ore_picked_days[i] >= day:
			say("This rock is worked out. Return tomorrow.")
			return
		if health < 4 - pick_level * 2 or int(ore_basket[mineral]) >= 999 or not backpack_has_room():
			say("Rest or empty your ore basket first.")
			return
		health -= 4 - pick_level * 2
		ore_basket[mineral] += 1
		show_item_moment(mineral)
		resources.play("mine",SHOP_ORIGIN+MINE_SPOTS[i])
		ore_picked_days[i] = day
		shops.Mine.depleted[i] = true
		shops.Mine.queue_redraw()
		say("%s ore collected. Ship it from your farm for ¥%d." % [mineral, ORE[mineral]])
		save_game(false)
		refresh_hud()
		return

func show_item_moment(item: String) -> void:
	if not is_instance_valid(item_moment): return
	pickup_time = 0.9
	joystick.reset_stick()
	player.velocity = Vector2.ZERO
	facing_direction = 0
	walk_frame = -2
	update_walk(0, false)
	item_moment.modulate = Color.WHITE
	item_moment.position = Vector2(0, -225)
	item_moment.show_item(item)

func clear_item_moment() -> void:
	pickup_time = 0
	if is_instance_valid(item_moment): item_moment.visible = false


func backpack_count() -> int:
	var total: int = tea_leaves + packed_tea + BarnLife.product_count(self)
	for inventory in [produce, fish_basket, ore_basket]:
		for count in inventory.values(): total += int(count)
	return total

func backpack_has_room() -> bool:
	return backpack_count() < BACKPACK_SIZES[backpack_level]

func open_backpack() -> void:
	preload("res://FieldJournal.gd").new().bag(self)

func backpack_change_farmer() -> void:
	close_dialogue()
	show_character_picker()

func open_backpack_shop() -> void:
	if dialogue_open: close_dialogue()
	var column := make_modal("General Store · Backpacks")
	dialogue_text.text = "Current bag: %d items. Money: ¥%d. Seeds and tools stay separate." % [BACKPACK_SIZES[backpack_level], coins]
	if backpack_level < 2:
		column.add_child(make_button("%d-item backpack · ¥%d" % [BACKPACK_SIZES[backpack_level + 1], BACKPACK_PRICES[backpack_level]], preload("res://EverydayLife.gd").confirm_purchase.bind(self,"Larger backpack","¥%d for %d item capacity." % [BACKPACK_PRICES[backpack_level],BACKPACK_SIZES[backpack_level+1]],purchase_backpack)))
	else: dialogue_text.text += "\nYou have the largest backpack."
	column.add_child(make_button("Back to seeds", backpack_back_to_store))
	column.add_child(make_button("Close", close_dialogue))

func backpack_back_to_store() -> void:
	close_dialogue()
	open_service("General Store")

func purchase_backpack() -> void:
	if backpack_level >= 2: return
	if clock_minutes < 480 or clock_minutes >= 1080:
		dialogue_text.text = "The store is closed. Return between 8 AM and 6 PM."
		return
	var price: int = BACKPACK_PRICES[backpack_level]
	if coins < price:
		dialogue_text.text = "You need ¥%d for the next backpack. You have ¥%d." % [price, coins]
		return
	coins -= price
	if is_instance_valid(sound): sound.play_effect("purchase")
	backpack_level += 1
	save_game(false)
	open_backpack_shop()

func carried_count(item: String) -> int:
	if BarnLife.PRICES.has(item): return int(BarnLife.state(self).products[item])
	if produce.has(item): return int(produce[item])
	if fish_basket.has(item): return int(fish_basket[item])
	if ore_basket.has(item): return int(ore_basket[item])
	return tea_leaves if item == "Tea leaves" else packed_tea

func change_carried(item: String, amount: int) -> void:
	if BarnLife.PRICES.has(item): BarnLife.state(self).products[item] += amount
	elif produce.has(item): produce[item] += amount
	elif fish_basket.has(item): fish_basket[item] += amount
	elif ore_basket.has(item): ore_basket[item] += amount
	elif item == "Tea leaves": tea_leaves += amount
	elif item == "Tea packets": packed_tea += amount

func open_storage(category: String = "Crops") -> void:
	if not inside_house: return
	if dialogue_open: close_dialogue()
	clear_item_moment()
	var column := make_modal("Farmhouse Storage")
	dialogue_panel.get_child(0).offset_top = -410
	dialogue_text.text = "Bag %d / %d · Chest holds %d of each item. Stored goods stay safe overnight." % [backpack_count(), BACKPACK_SIZES[backpack_level], storage_limit()]
	var tabs := HBoxContainer.new()
	column.add_child(tabs)
	for group in STORAGE_GROUPS:
		var button := make_button(group, open_storage.bind(group))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(button)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(0,120)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for item in STORAGE_GROUPS[category]:
		list.add_child(make_button("%s · Bag %d · Chest %d" % [item, carried_count(item), stored_items[item]], open_storage_item.bind(item)))
	column.add_child(make_button("Store everything from bag", store_everything))
	column.add_child(make_button("Close", close_dialogue))

func open_storage_item(item: String) -> void:
	if not inside_house: return
	if dialogue_open: close_dialogue()
	var column := make_modal(item)
	dialogue_panel.get_child(0).offset_top = -370
	dialogue_text.text = "Bag: %d · Chest: %d\nBackpack used: %d / %d" % [carried_count(item), stored_items[item], backpack_count(), BACKPACK_SIZES[backpack_level]]
	for depositing in [true, false]:
		var row := HBoxContainer.new()
		column.add_child(row)
		var quantity := SpinBox.new()
		quantity.min_value=1;quantity.max_value=maxi(1,carried_count(item) if depositing else int(stored_items[item]));quantity.step=1
		quantity.custom_minimum_size=Vector2(130,48);row.add_child(quantity)
		var selected := make_button("Store selected" if depositing else "Take selected",func(): transfer_storage(item,int(quantity.value),depositing))
		selected.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(selected)
		var all_button := make_button("Store all" if depositing else "Take all",transfer_storage.bind(item,999,depositing))
		all_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(all_button)
	column.add_child(make_button("Back to chest", open_storage))
	column.add_child(make_button("Close", close_dialogue))

func transfer_storage(item: String, requested: int, depositing: bool) -> void:
	if not inside_house or not stored_items.has(item): return
	var available: int = carried_count(item) if depositing else int(stored_items[item])
	var room: int = storage_limit() - int(stored_items[item]) if depositing else maxi(0, mini(BACKPACK_SIZES[backpack_level] - backpack_count(), 999 - carried_count(item)))
	var amount := mini(requested, mini(available, room))
	if amount <= 0:
		dialogue_text.text = "No items to move, or no space in the destination."
		return
	stored_items[item] += amount if depositing else -amount
	change_carried(item, -amount if depositing else amount)
	save_game(false)
	open_storage_item(item)

func store_everything() -> void:
	if not inside_house: return
	for item in stored_items:
		var amount := mini(carried_count(item), storage_limit() - int(stored_items[item]))
		stored_items[item] += amount
		change_carried(item, -amount)
	save_game(false)
	open_storage()

func is_rainy_day(value: int = -1) -> bool:
	return WeatherLife.forecast(day if value<0 else value) in ["Rain","Hurricane"]

func apply_rain_watering() -> void:
	if not is_rainy_day(): return
	var changed := false
	for plot in plots:
		if plot.stage == 1:
			plot.stage = 2
			changed = true
	if changed: queue_redraw()

func gathering_date() -> bool:
	return (day - 1) % 112 == 13

func gathering_available() -> bool:
	return gathering_date() and clock_minutes >= 600 and clock_minutes < 1080 and not festival_years.has(int((day - 1) / 112) + 1)

func check_scheduled_gathering() -> void:
	SeasonalFestivals.maybe_start(self)
	if location != "town" or dialogue_open or festival_active or active_scene != "" or choosing_character: return
	if gathering_available() and town.on_festival_green(player.position - TOWN_ORIGIN):
		start_scheduled_gathering()

func start_scheduled_gathering() -> void:
	if not gathering_available() or festival_active: return
	begin_festival()
	scheduled_gathering = true
	festival_button.text = "Finish Gathering"
	say("Spring Gathering! Meet everyone, then choose Finish Gathering.")
	dialogue_lines = ["Welcome to our Spring Gathering! Every year, we meet on Festival Green to celebrate the season.", "Seeing your family's farm come alive again gives us something extra to celebrate. Take a moment to meet everyone.", "When you're ready, choose Finish Gathering. We've set aside a small welcome gift for you."]
	dialogue_index = 0
	make_modal("Akira", true)
	dialogue_text.text = "\n".join(dialogue_lines)

func open_calendar() -> void:
	preload("res://VillageCalendar.gd").open(self)

func storage_limit() -> int:
	return 999 * (1 + int(interior_progress.get("home",0)))

func fit_region_camera(dimensions: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	var fit := maxf(0.58, maxf(viewport_size.x / dimensions.x, viewport_size.y / dimensions.y))
	camera.zoom = Vector2.ONE * fit
func refit_camera() -> void:
	if location=="town":
		camera.zoom=Vector2.ONE*1.45
		return
	if location == "farm" and not inside_house:
		camera.zoom = Vector2.ONE * maxf(0.58,maxf(get_viewport_rect().size.x/WORLD.x,get_viewport_rect().size.y/WORLD.y))
	if inside_house:
		fit_region_camera(interior.SIZE)
	elif location=="shop":
		fit_region_camera(ShopScript.SIZE)
	elif regions.has(location):
		fit_region_camera(regions[location].SIZE)
		camera.offset = Vector2(0,-150) if location=="waterfall" else Vector2.ZERO

func open_onsen() -> void:
	if not FarmBuildings.inside_onsen(self) or is_instance_valid(onsen_sequence): return
	var column := make_service_card("Mountain Onsen")
	dialogue_text.text = "Follow the cedar walkway to the outdoor spring."
	column.add_child(make_button("Take a soak · ¥40",take_onsen))
	column.add_child(make_button("Close",close_dialogue))
	preload("res://MenuTiles.gd").service(self,column,"Onsen Resort",35)
func take_onsen() -> void:
	if not FarmBuildings.inside_onsen(self) or is_instance_valid(onsen_sequence): return
	if health >= 100: dialogue_text.text = "You are already refreshed. Enjoy the view!"; return
	if coins < 40: dialogue_text.text = "A bath costs ¥40. Come back when you can spare it."; return
	coins -= 40
	if is_instance_valid(sound): sound.play_effect("purchase")
	var restored = mini(35, 100 - health)
	health += restored
	save_game(false)
	onsen_sequence=preload("res://OnsenSequence.gd").new()
	onsen_sequence.begin(self,restored)

func movement_speed() -> float:
	if has_meta("overhead_review") and not inside_house and location in preload("res://OutdoorContinuity.gd").AREAS:
		return RUN_SPEED if running else SPEED
	return (210.0 if running else 145.0) if location=="town" else (RUN_SPEED if running else SPEED)

func walk_to_area(area:String,point:Vector2):
	# Outdoor gateways keep touch input and ease the new camera along the travel direction.
	var held_run:bool=joystick.wants_run
	var stick:Vector2=joystick.direction
	var finger:int=joystick.finger
	var knob:Vector2=joystick.knob
	var motion:Vector2=player.velocity
	var screen_motion:Vector2=perspective.presentation_basis()*motion
	var outdoors=not inside_house and location!="shop" and area!="shop"
	travel_to(area,point)
	if outdoors and not inside_house and location==area and is_instance_valid(perspective):
		joystick.wants_run=held_run
		joystick.direction=stick
		joystick.finger=finger
		joystick.knob=knob
		joystick.queue_redraw()
		if screen_motion.length()>1: perspective.begin_outdoor_pan(screen_motion)

func seed_scroll(column:Control)->VBoxContainer:
	var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(0,180);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(scroll)
	var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list);return list
