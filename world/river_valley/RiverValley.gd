extends Node2D
# The approved plan uses a single coordinate system for buildings, walking and the map.
const ROOT = "res://world/river_valley/"
const BUILDING = preload("res://world/overhead/BuildingArt.gd")
const GARDEN = preload("res://world/overhead/PaintedGarden.gd")
const COVE = preload("res://world/angled/TidepoolCove.gd")
const ALIASES = {"General Store":"Store","Café":"Cafe","Police Box":"Police","Fire Station":"Fire","Clinic":"Hospital","Veterinarian":"Vet"}
const SERVICES = {"Carpenter":"Carpentry","Library":"Archive"}
const FARM_SAVE="user://river_valley_trial.json"
const DOG=preload("res://FarmDog.gd")
const DOG_CARE="Dog care"
const MENU_ACTIVITIES=["Ship goods","Town Notices","Conversation",DOG_CARE]
var field=preload("res://world/river_valley/ValleyField.gd").new()
var companion=preload("res://AmbientPet.gd").new()
var pending_door=""
var pending_crop=-1
const ENTRY_RADIUS=10.5
var door_rearmed=true
var current_station=""
var ripe_nearby=-1
var start_point: Vector2
const SPEED = 39.0
const STEP = 3
var pier: Rect2
var bridge_decks: Array[Rect2] = []
var world_extent: Vector2
var layout: Dictionary
var barriers: Image
var terrain = Node2D.new()
var camera = Camera2D.new()
var contact_shadow: GradientTexture2D
var actor = preload("res://Npc.gd").new()
var nav = AStarGrid2D.new()
var path = PackedVector2Array()
var footprints: Array[Rect2] = []
var tree_grid: Dictionary = {}
var roads: Array = []
var basin = PackedVector2Array()
var facades = {}
var facade_rects: Dictionary[String, Rect2] = {}
var map_labels: Array[Control] = []
var title = Label.new()
var controls = Label.new()
var safe_hud=MarginContainer.new()
var activity_return = Button.new()
var activity = ""
const SHIPPING_CRATE=preload("res://world/river_valley/ValleyScenery.gd").SHIPPING_CRATE
var shipping_landing:Vector2
var pending_shipping=false
var station_board:Sprite2D
var stations = {"Town Notices":Vector2(906,600),"Tend field":Vector2(135,622),"Fish from pier":Vector2(620,821),"Pick tea":Vector2(833,220),"Visit falls":Vector2(301,167)}
var stick=preload("res://Joystick.gd").new()
var thumb_layout=preload("res://ThumbMenu.gd").enabled()
var stick_on_right=false
var map_button = Button.new()
var action = Button.new()
var hud = CanvasLayer.new()
var visitor_layer = CanvasLayer.new()
var visitor: SubViewportContainer
var game
var viewing = false
var ready_to_return = false
var current_door = ""
var last_door = ""
var residents: Array = []
var chatter_time = 0.0
var current_resident = ""
var proximity_time = 0.0
var walked = 0.0
var row = 0
var playing = false

# The drawing remains the source for landmarks. Shorten the open stretches
# between them while retaining the native size of houses, paths and bridges.
func axis_distance(value:float,knots:Array)->float:
	for i in range(1,knots.size()):
		if value<=knots[i][0]:
			return remap(value,knots[i-1][0],knots[i][0],knots[i-1][1],knots[i][1])
	return knots[-1][1]

func from_plan(p:Vector2)->Vector2:
	return Vector2(axis_distance(p.x,layout.distance_scale.x),axis_distance(p.y,layout.distance_scale.y))

func point(a: Array) -> Vector2:
	return from_plan(Vector2(a[0],a[1]))

func _ready():
	get_window().title = "Tea Blossom Hills · River Valley playtest"
	layout = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"layout.json"))
	barriers = Image.new()
	barriers.load_png_from_buffer(FileAccess.get_file_as_bytes(ROOT+"barriers.png"))
	world_extent=Vector2(barriers.get_size())
	start_point=from_plan(Vector2(114,593))+Vector2.DOWN*(ENTRY_RADIUS+7)
	pier=Rect2(from_plan(Vector2(613,774)),Vector2(14,59))
	for key in stations:stations[key]=from_plan(stations[key])
	shipping_landing=from_plan(SHIPPING_CRATE)+Vector2(0,4)
	stations["Ship goods"]=shipping_landing
	for b in layout.bridges:
		var center=point(b)
		var left=floori(center.x)-20
		var right=ceili(center.x)+20
		# At a bend, the two corners of a level deck meet the bank at different x.
		for y in range(floori(center.y)-8,ceili(center.y)+9):
			while barriers.get_pixel(left,y).r>.5:left-=1
			while barriers.get_pixel(right,y).r>.5:right+=1
		bridge_decks.append(Rect2(left-2,center.y-8,right-left+4,16))
	add_child(terrain)
	var ground = Sprite2D.new()
	ground.texture = preload("res://world/river_valley/ground.webp")
	ground.centered = false
	ground.scale = world_extent/ground.texture.get_size()
	terrain.add_child(ground)
	build_world()
	preload("res://world/river_valley/ValleyScenery.gd").dress(self)
	build_residents()
	build_navigation()
	terrain.add_child(field)
	field.z_index=6
	companion.kind="shiba"
	companion.artwork=DOG.ART
	companion.position=facades.Home+Vector2(18,10)
	companion.z_index=1000+roundi(companion.position.y)
	terrain.add_child(companion)
	var source=preload("res://Farm.gd")
	var saved=source.read_farm_save(source.session_save_path(FARM_SAVE))
	sync_farm(saved.get("interior_progress",{}),saved.get("plots",[]),saved.get("day",1),saved.get("clock_minutes",780))
	terrain.add_child(actor)
	var main_save=source.read_farm_save(source.session_save_path("user://draft_save.json"))
	var appearance=saved if saved.has("character") else main_save
	apply_stick_settings(saved.get("interior_progress",{}).get("comfort",main_save.get("interior_progress",{}).get("comfort",{})))
	var character="girl" if appearance.get("character","boy")=="girl" else "boy"
	actor.setup(character,preload("res://CharacterArt.gd").walk(character))
	actor.label.hide()
	ground_character(actor)
	actor.scale = Vector2.ONE*.13
	actor.position = start_point
	add_child(camera)
	camera.make_current()
	build_hud()
	get_viewport().size_changed.connect(update_camera)
	playing = true
	update_camera()
	refresh()

func art(file:String,foot:Vector2,width:float,anchor=1.0) -> Sprite2D:
	var sprite = Sprite2D.new()
	sprite.texture = load(file)
	sprite.centered = false
	sprite.scale = Vector2.ONE*width/sprite.texture.get_width()
	sprite.position = foot-Vector2(width*.5,sprite.texture.get_height()*sprite.scale.y*anchor)
	sprite.z_index = 1000+roundi(foot.y)
	terrain.add_child(sprite)
	return sprite

func add_label_at(at:Vector2,caption:String):
	var label = Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(400,36)
	label.scale = Vector2.ONE*.64
	label.position = at-label.size*label.scale*.5
	label.add_theme_font_size_override("font_size",26)
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_outline_color",Color("374d41"))
	label.z_index = 3000
	label.hide()
	terrain.add_child(label)
	map_labels.append(label)

func planted_or_rocky_north(p:Vector2)->bool:
	var mountain_limit=from_plan(Vector2(758,131))
	var field_edge=from_plan(Vector2(760,219))
	return (p.x>=from_plan(Vector2(240,0)).x and p.x<mountain_limit.x and p.y<mountain_limit.y) or (p.x>=field_edge.x and p.y<field_edge.y)

func build_world():
	for route in layout.main+layout.minor:
		for i in range(route.size()-1):
			roads.append([point(route[i]),point(route[i+1])])
	for data in layout.buildings:
		var name_:String=data[0]
		var foot=from_plan(Vector2(data[1],data[2]))
		var width:float=data[3]
		var sprite=BUILDING.create(ALIASES.get(name_,name_),foot,Transform2D.IDENTITY,Vector2.ZERO,width,width)
		sprite.z_index=1000+roundi(foot.y)
		terrain.add_child(sprite)
		facades[name_]=foot
		facade_rects[name_]=preload("res://world/overhead/DoorwayMarker.gd").attach(sprite,name_,actor,foot,ENTRY_RADIUS)
		footprints.append(facade_rects[name_].grow_individual(-.5,0,-.5,-.3))
	for p in layout.places:
		var caption="Station Square · Town Notices" if p[0]=="Station Square" else str(p[0])
		add_label_at(from_plan(Vector2(p[1],p[2]))+Vector2(0,13),caption)
		if p[0]=="Station Square":
			var pin=TextureRect.new()
			pin.texture=preload("res://assets/ui-town-info.svg")
			pin.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			pin.size=Vector2(11,11)
			pin.position=stations["Town Notices"]-pin.size*.5
			pin.mouse_filter=Control.MOUSE_FILTER_IGNORE
			pin.z_index=3000
			pin.hide()
			terrain.add_child(pin)
			map_labels.append(pin)
	art("res://world/town/festival-bandstand.png",from_plan(Vector2(480,674)),43)
	footprints.append(Rect2(from_plan(Vector2(480,674))-Vector2(16,18),Vector2(32,17)))
	art("res://world/angled/wide-waterfall-v1.png",from_plan(Vector2(282,153)),52,.91)
	art("res://world/angled/tidepool-cove-v1.png",from_plan(Vector2(384,806)),88,.5).z_index=5
	for pixel in COVE.WATER_PIXELS:
		basin.append(from_plan(Vector2(384,806))+(pixel-COVE.BASIN_SIZE*.5)*(88.0/COVE.BASIN_SIZE.x))
	for deck in bridge_decks:add_deck(deck,false)
	add_deck(pier,true)
	var rng=RandomNumberGenerator.new()
	rng.seed=2450
	var crests=[[from_plan(Vector2(354,112)),164.0,true],[from_plan(Vector2(518,115)),148.0,false],[from_plan(Vector2(653,118)),155.0,true]]
	preload("res://world/overhead/MountainRange.gd").plant(terrain,crests,4)
	for g in layout.groves:
		for i in range(g[4]):
			var angle=rng.randf()*TAU
			var offset=Vector2(cos(angle)*g[2],sin(angle)*g[3])*sqrt(rng.randf())
			var foot=from_plan(Vector2(g[0],g[1])+offset)
			if planted_or_rocky_north(foot) or not dry(foot) or near_road(foot,18):continue
			var width=rng.randf_range(18,28)
			if tree_covers_building(foot,width):continue
			var tree=GARDEN.create(0,foot,Transform2D.IDENTITY,Vector2.ZERO,width)
			tree.z_index=1000+roundi(foot.y)
			terrain.add_child(tree)
			var cell=Vector2i(foot/24)
			if not tree_grid.has(cell):tree_grid[cell]=[]
			tree_grid[cell].append(foot)
	for b in layout.buildings:
		var foot=from_plan(Vector2(b[1],b[2]))
		var planter=GARDEN.create(2,foot+Vector2(b[3]*.51,0),Transform2D.IDENTITY,Vector2.ZERO,6.3)
		planter.z_index=1000+roundi(foot.y)
		terrain.add_child(planter)
	for bed in [[785,168,4],[863,155,5],[946,148,4],[785,186,4],[863,173,5],[946,166,4],[785,205,4]]:
		for i in range(bed[2]):
			var foot=from_plan(Vector2(bed[0]+i*13,bed[1]-2*sin(i*.7)))
			if not dry(foot) or near_road(foot,4):continue
			var shrub=GARDEN.create(3,foot,Transform2D.IDENTITY,Vector2.ZERO,12)
			shrub.z_index=1000+roundi(foot.y)
			terrain.add_child(shrub)
			footprints.append(Rect2(foot-Vector2(5,2),Vector2(10,2)))
	var square=preload("res://world/town/CompassPaving.gd").new()
	square.position=from_plan(Vector2(924,584));square.scale=Vector2.ONE*.09;square.z_index=2;terrain.add_child(square)
	for raw in [Vector2(460,686),Vector2(494,689),Vector2(551,568),Vector2(657,485)]:
		var foot=from_plan(raw)
		var bench=GARDEN.create(1,foot,Transform2D.IDENTITY,Vector2.ZERO,13)
		bench.z_index=1000+roundi(foot.y)
		terrain.add_child(bench)
		footprints.append(Rect2(foot-Vector2(5.5,3.2),Vector2(11,3.2)))

func make_contact_shadow()->GradientTexture2D:
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color("#49372762"),Color("#49372732"),Color("#49372700")])
	gradient.offsets=PackedFloat32Array([0.0,.64,1.0])
	var texture=GradientTexture2D.new()
	texture.gradient=gradient
	texture.width=48
	texture.height=16
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	return texture

func ground_character(person:Node2D):
	if contact_shadow==null:contact_shadow=make_contact_shadow()
	var shadow=Sprite2D.new()
	shadow.texture=contact_shadow
	shadow.show_behind_parent=true
	shadow.position=Vector2(2,-1)
	person.add_child(shadow)
	person.move_child(shadow,0)

func sync_farm(progress:Dictionary,plots:Array,day:int,minute:float):
	var dog=progress.get("dog",{})
	companion.visible=dog is Dictionary and dog.get("adopted",false) and DOG.home_area(day,minute)=="farm"
	if companion.visible:
		companion.scale=Vector2.ONE*(.17 if DOG.grown(dog,day) else .13)
		companion.update_shiba()
	field.sync(self,plots,int(progress.get("restoration",0)))

func build_residents():
	var rng=RandomNumberGenerator.new()
	rng.seed=124
	for spec in preload("res://world/river_valley/ValleyScenery.gd").RESIDENTS:
		var person=preload("res://Npc.gd").new()
		terrain.add_child(person)
		person.setup(spec[0],preload("res://CharacterArt.gd").walk(spec[0]))
		person.scale=Vector2.ONE*.109
		person.label.hide()
		ground_character(person)
		person.position=from_plan(spec[1])
		person.z_index=1000+roundi(person.position.y)
		residents.append({"person":person,"stops":[person.position,from_plan(spec[2])],"next":1,"wait":rng.randf_range(.6,3.8),"speed":rng.randf_range(5.5,8.0),"stride":0.0,"row":0})

func update_residents(dt:float):
	for state in residents:
		var npc=state.person
		if state.wait>0:
			state.wait-=dt
			continue
		var target:Vector2=state.stops[state.next]
		var dir=npc.position.direction_to(target)
		var p=npc.position.move_toward(target,state.speed*dt)
		state.stride+=npc.position.distance_to(p)
		npc.position=p
		npc.z_index=1000+roundi(p.y)
		state.row=(3 if dir.x>0 else 1) if absf(dir.x)>absf(dir.y) else (0 if dir.y>0 else 2)
		if p.is_equal_approx(target):
			state.next=1-state.next
			state.wait=2.0+state.speed*.33
			npc.show_frame(state.row,1)
		else:npc.show_frame(state.row,int(state.stride/2.1)%4)

func add_deck(rect:Rect2,vertical:bool):
	var board=Polygon2D.new()
	board.polygon=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	board.texture=preload("res://world/painted/material-wood-floor-v2.png")
	board.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	var uv=PackedVector2Array()
	for corner in board.polygon:
		var offset=corner-rect.position
		if not vertical:offset=Vector2(offset.y,offset.x)
		uv.append(offset*board.texture.get_size()/32.0)
	board.uv=uv
	board.color=Color("e8cb9c")
	terrain.add_child(board)
	var length=rect.size.y if vertical else rect.size.x
	for i in range(0,int(length),4):
		var seam=Line2D.new()
		var a=rect.position+(Vector2(0,i) if vertical else Vector2(i,0))
		seam.points=PackedVector2Array([a,a+(Vector2(rect.size.x,0) if vertical else Vector2(0,rect.size.y))])
		seam.width=.45
		seam.default_color=Color("785d40")
		board.add_child(seam)
	for side in [0,1]:
		var rail=Line2D.new()
		var a=rect.position+(Vector2(side*rect.size.x,0) if vertical else Vector2(0,side*rect.size.y))
		rail.points=PackedVector2Array([a,a+(Vector2(0,rect.size.y) if vertical else Vector2(rect.size.x,0))])
		rail.width=1.2
		rail.default_color=Color("785b3f")
		board.add_child(rail)
	var fittings=preload("res://world/river_valley/WharfRails.gd").new()
	fittings.position=rect.position
	fittings.deck_size=rect.size
	fittings.pier=vertical
	board.add_child(fittings)

func tree_covers_building(foot:Vector2,width:float)->bool:
	var crown=Rect2(foot-Vector2(width*.5,width),Vector2(width,width))
	for bounds in facade_rects.values():
		if crown.intersects(bounds.grow_individual(1,0,1,7)):return true
	return false

func near_road(p:Vector2,distance:float)->bool:
	for segment in roads:
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,segment[0],segment[1]))<distance*distance:return true
	return false

func dry(p:Vector2)->bool:
	if not Rect2(Vector2.ZERO,world_extent).grow(-3).has_point(p):return false
	if pier.grow(-1).has_point(p):return true
	for deck in bridge_decks:
		if deck.grow_individual(1,-1,1,-1).has_point(p):return true
	return barriers.get_pixelv(Vector2i(p)).r<.5

func walkable(p:Vector2,clearance:float=0.0)->bool:
	if not dry(p) or Geometry2D.is_point_in_polygon(p,basin):return false
	for box in footprints:
		if box.grow(.6+clearance).has_point(p):return false
	var key=Vector2i(p/24)
	for x in range(-1,2):
		for y in range(-1,2):
			for t in tree_grid.get(key+Vector2i(x,y),[]):
				if p.distance_squared_to(t)<pow(2.0+clearance,2):return false
	return true

func build_navigation():
	nav.region=Rect2i(Vector2i.ZERO,Vector2i((world_extent/STEP).ceil()))
	nav.cell_size=Vector2.ONE*STEP
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in range(nav.region.size.x):
		for y in range(nav.region.size.y):
			var id=Vector2i(x,y)
			var center=Vector2(id)*STEP
			var clear=walkable(center,STEP*.72)
			if clear:
				# The whole grid cell must fit on land, including diagonal bridge landings.
				for offset in [Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1),Vector2(-1,0),Vector2(1,0),Vector2(-1,1),Vector2(0,1),Vector2(1,1)]:
					if not dry(center+offset*(STEP*.5)):
						clear=false
						break
			nav.set_point_solid(id,not clear)

func nearest_cell(p:Vector2)->Vector2i:
	var center=Vector2i((p/STEP).round())
	var nearest=center
	var best=INF
	for x in range(-2,3):
		for y in range(-2,3):
			var id=center+Vector2i(x,y)
			if not nav.region.has_point(id) or nav.is_point_solid(id):continue
			var length=p.distance_squared_to(Vector2(id)*STEP)
			if length<best and segment_clear(p,Vector2(id)*STEP):best=length;nearest=id
	return nearest if best<INF else Vector2i(-1,-1)

func segment_clear(a:Vector2,b:Vector2)->bool:
	var steps=maxi(1,ceili(a.distance_to(b)))
	for i in range(1,steps+1):
		if not walkable(a.lerp(b,float(i)/steps)):return false
	return true

func plan(target:Vector2)->PackedVector2Array:
	if not walkable(target):return PackedVector2Array()
	if segment_clear(actor.position,target):return PackedVector2Array([target])
	var a=nearest_cell(actor.position)
	var b=nearest_cell(target)
	if a.x<0 or b.x<0:return PackedVector2Array()
	var result=nav.get_point_path(a,b)
	if result.is_empty():return result
	result.append(target)
	# Turn only where an obstacle actually requires it.
	var turns=PackedVector2Array()
	var anchor=actor.position
	for i in range(1,result.size()):
		if segment_clear(anchor,result[i]):continue
		if not segment_clear(anchor,result[i-1]):return PackedVector2Array()
		turns.append(result[i-1])
		anchor=result[i-1]
	if not segment_clear(anchor,target):return PackedVector2Array()
	turns.append(target)
	return turns

func build_hud():
	add_child(hud)
	hud.add_child(safe_hud)
	safe_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var column=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	safe_hud.add_child(column)
	var bar=HBoxContainer.new()
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(bar)
	var plate=PanelContainer.new()
	var paper=StyleBoxFlat.new()
	paper.bg_color=Color("fff0cb")
	paper.set_corner_radius_all(8)
	paper.content_margin_left=12
	paper.content_margin_right=12
	paper.content_margin_top=5
	paper.content_margin_bottom=5
	plate.add_theme_stylebox_override("panel",paper)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_child(plate)
	plate.add_child(title)
	title.add_theme_color_override("font_color",Color("493d30"))
	title.add_theme_font_size_override("font_size",20)
	map_button.text="Map"
	preload("res://ActionArt.gd").decorate(map_button,map_button.text)
	bar.add_spacer(false).mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_button.pressed.connect(toggle_map)
	if not thumb_layout:bar.add_child(map_button)
	column.add_spacer(false).mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bottom=HBoxContainer.new()
	bottom.alignment=BoxContainer.ALIGNMENT_END
	bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation",16)
	if thumb_layout:
		hud.add_child(stick)
		stick.size=Vector2(132,132)
	column.add_child(bottom)
	bottom.add_child(controls)
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var right_buttons=VBoxContainer.new()
	right_buttons.mouse_filter=Control.MOUSE_FILTER_IGNORE
	right_buttons.add_theme_constant_override("separation",8)
	bottom.add_child(right_buttons)
	right_buttons.add_child(action)
	if thumb_layout:right_buttons.add_child(map_button)
	action.pressed.connect(enter_place)
	controls.text=walk_hint()
	controls.add_theme_constant_override("outline_size",5)
	controls.add_theme_color_override("font_outline_color",Color("463e31"))
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(visitor_layer)
	visitor_layer.add_child(activity_return)
	preload("res://ActionArt.gd").decorate(activity_return,"Return")
	activity_return.hide()
	visitor_layer.layer=4
	visitor_layer.hide()
	var button_style=paper.duplicate()
	button_style.bg_color=Color("f3d7a1")
	for button in [map_button,action,activity_return]:
		button.custom_minimum_size=Vector2(80,60)
		button.add_theme_font_size_override("font_size",18)
		button.add_theme_stylebox_override("normal",button_style)
		for state in ["font_color","font_hover_color","font_pressed_color"]:
			button.add_theme_color_override(state,Color("4b392c"))
		var pressed=button_style.duplicate()
		pressed.bg_color=Color("dbb77e")
		button.add_theme_stylebox_override("hover",button_style)
		button.add_theme_stylebox_override("pressed",pressed)
	layout_hud()
	get_viewport().size_changed.connect(layout_hud)

func apply_stick_settings(prefs:Dictionary):
	stick_on_right=prefs.get("right_stick",false)
	stick.stick_radius=70 if prefs.get("large_stick",false) else 58
	stick.sensitivity=.75 if prefs.get("gentle_stick",false) else 1.0

func layout_hud():
	var insets=preload("res://Farm.gd").hud_insets(get_viewport_rect().size)
	for i in range(4):
		safe_hud.add_theme_constant_override(["margin_left","margin_top","margin_right","margin_bottom"][i],roundi(insets[i]))
	if thumb_layout:
		var view=get_viewport_rect().size
		stick.position=Vector2(view.x-insets.z-stick.size.x,view.y-insets.w-290) if stick_on_right else Vector2(insets.x,view.y-insets.w-150)
		safe_hud.add_theme_constant_override("margin_left",roundi(insets.x+146))
	if is_instance_valid(visitor):
		if thumb_layout:
			activity_return.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
			activity_return.position=Vector2(insets.x+140,get_viewport_rect().size.y-insets.w-70)
		else:activity_return.offset_top=insets.y

func walk_hint()->String:
	if thumb_layout:return "Move with the stick or tap a destination."
	return "Click to walk · WASD or arrows to move · Shift to run · M for map"

func feedback(message:String,seconds:float):
	controls.text=message
	controls.show()
	chatter_time=seconds

func location_name()->String:
	var result=""
	var distance=INF
	for p in layout.places:
		var dist=actor.position.distance_squared_to(from_plan(Vector2(p[1],p[2])))
		if dist<distance:distance=dist;result=p[0]
	return result

func refresh():
	var nearest=""
	var dist=20.0
	for name_ in facades:
		var delta=actor.position-facades[name_]
		if delta.y>=0 and delta.length()<dist:
			dist=delta.length();nearest=name_
	current_door=nearest
	current_station=""
	var dog_distance=actor.position.distance_to(companion.position)
	if companion.visible and dog_distance<10 and dog_distance<dist:
		current_door=""
		current_station=DOG_CARE
		nearest=DOG_CARE
		dist=dog_distance
	var box_distance=actor.position.distance_to(shipping_landing)
	if box_distance<8 and box_distance<dist:
		current_door=""
		nearest="Ship goods"
		current_station=nearest
	if nearest.is_empty() or dist>ENTRY_RADIUS+3:door_rearmed=true
	ripe_nearby=field.closest(actor.position,8.0,true) if field.bounds.grow(9).has_point(actor.position) else -1
	if nearest.is_empty():
		for key in stations:
			if key=="Ship goods":continue
			if actor.position.distance_to(stations[key])<13 or (key=="Tend field" and field.bounds.grow(2).has_point(actor.position)):
				current_station=key
				nearest=key
				break
	title.text="River Valley" if viewing else location_name()
	action.visible=viewing or not nearest.is_empty()
	current_resident=""
	if nearest.is_empty() and not viewing:
		var closest=14.0
		for state in residents:
			var gap=actor.position.distance_to(state.person.position)
			if gap<closest and segment_clear(actor.position,state.person.position):closest=gap;current_resident=state.person.first_name
	if viewing:
		action.text="Return to main farm"
	elif not current_resident.is_empty():
		action.visible=true
		action.text="Talk to "+current_resident
	elif ripe_nearby>=0 and current_door.is_empty() and current_station!="Ship goods" and not viewing:
		action.visible=true
		action.text="Harvest "+str(field.beds[ripe_nearby].crop)
	elif action.visible:action.text=nearest if stations.has(nearest) or nearest==DOG_CARE else "Enter "+nearest
	if action.visible:preload("res://ActionArt.gd").decorate(action,action.text)
	actor.z_index=1000+roundi(actor.position.y)
	if viewing:actor.z_index=3500
	controls.visible=viewing or chatter_time>0 or walked<35

func toggle_map():
	viewing=not viewing
	clear_intent()
	path.clear()
	update_map_view()

func update_map_view():
	for label in map_labels:label.visible=viewing
	map_button.text="Back" if viewing else "Map"
	preload("res://ActionArt.gd").decorate(map_button,map_button.text)
	if thumb_layout:stick.visible=not viewing
	chatter_time=0
	controls.text="Choose a destination" if viewing else walk_hint()
	update_camera()
	refresh()

func update_camera():
	var display=get_viewport_rect().size
	var zoom_level=minf(display.x/(world_extent.x+20),display.y/(world_extent.y+14)) if viewing else clampf(display.y/112.0,3.7,7.2)
	camera.zoom=Vector2.ONE*zoom_level
	var half=display/(2*zoom_level)
	if viewing:camera.position=world_extent*.5
	else:camera.position=(actor.position-Vector2(0,5)).clamp(half,world_extent-half)
	camera.force_update_scroll()

func clear_intent():
	pending_crop=-1
	pending_door=""
	pending_shipping=false

func pointer_target(target:Vector2):
	clear_intent()
	var front_door=""
	for name_ in facade_rects:
		var on_landing=preload("res://DoorEntry.gd").within_entry(target-facades[name_],Vector2.DOWN,ENTRY_RADIUS)
		if (on_landing or facade_rects[name_].has_point(target)) and (front_door.is_empty() or facades[name_].y>facades[front_door].y):
			front_door=name_
	var dog_hit=companion.visible and companion.shiba_sprite.get_rect().has_point(companion.shiba_sprite.to_local(terrain.to_global(target)))
	if dog_hit:
		if not viewing and current_station==DOG_CARE:
			enter_place()
			return
		front_door=""
		target=companion.position
	elif station_board.get_rect().has_point(station_board.to_local(terrain.to_global(target))):
		if not viewing and current_station=="Town Notices":
			enter_place()
			return
		front_door=""
		target=stations["Town Notices"]
	var box_hit=Rect2(shipping_landing-Vector2(6,13),Vector2(12,12)).has_point(target)
	if box_hit:
		front_door=""
		target=shipping_landing
	elif not front_door.is_empty():
		target=facades[front_door]+Vector2(0,5)
	elif field.bounds.grow(5).has_point(target):
		pending_crop=field.closest(target+Vector2(0,2),4,true)
		if pending_crop>=0:target=field.feet[pending_crop]
	path=plan(target)
	if path.is_empty():
		clear_intent()
		feedback("Choose open ground or a doorway.",2)
		return
	# Leave the overview only when the selected route is reachable.
	if viewing:
		viewing=false
		update_map_view()
	pending_shipping=box_hit
	pending_door=front_door

func _unhandled_input(event):
	if not playing or visitor_layer.visible:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_M:toggle_map()
			KEY_E,KEY_ENTER:enter_place()
			KEY_ESCAPE:
				if viewing:toggle_map()
	elif event.device!=InputEvent.DEVICE_ID_EMULATION and ((event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)):
		pointer_target(get_canvas_transform().affine_inverse()*event.position)
		get_viewport().set_input_as_handled()

func _physics_process(dt):
	if not playing:return
	if visitor_layer.visible:
		activity_return.visible=not activity.is_empty() and activity not in MENU_ACTIVITIES and not game.dialogue_open
		if (ready_to_return and game.location!="shop" and not game.inside_house) or (activity in MENU_ACTIVITIES and not game.dialogue_open):leave_place()
		return
	if chatter_time>0:
		chatter_time-=dt
		if chatter_time<=0:
			controls.text="Choose a destination" if viewing else walk_hint()
			refresh()
	if viewing:return
	update_residents(dt)
	proximity_time-=dt
	if proximity_time<=0:
		refresh()
		proximity_time=.22
	var direction=Vector2(
		int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))).normalized()
	if thumb_layout and stick.direction!=Vector2.ZERO:direction=stick.direction
	var stride=SPEED*dt*(1.8 if Input.is_key_pressed(KEY_SHIFT) or (thumb_layout and stick.wants_run) else 1.0)
	var manual=direction!=Vector2.ZERO
	if manual:
		path.clear()
		clear_intent()
	elif pending_shipping and actor.position.distance_to(shipping_landing)<2:
		refresh()
		enter_place()
		return
	elif pending_crop>=0 and actor.position.distance_to(field.feet[pending_crop])<7:
		var picked=pending_crop
		pending_crop=-1
		path.clear()
		pick_bed(picked)
		return
	elif not pending_door.is_empty() and preload("res://DoorEntry.gd").within_entry(actor.position-facades[pending_door],Vector2.DOWN,ENTRY_RADIUS):
		current_door=pending_door
		current_resident=""
		enter_place()
		return
	elif not path.is_empty():
		while not path.is_empty() and actor.position.distance_to(path[0])<.05:path.remove_at(0)
		if not path.is_empty():
			direction=actor.position.direction_to(path[0]);stride=minf(stride,actor.position.distance_to(path[0]))
	if manual and door_rearmed:
		refresh()
		if not current_door.is_empty():
			var offset:Vector2=actor.position-facades[current_door]
			if preload("res://DoorEntry.gd").within_entry(offset,Vector2.DOWN,ENTRY_RADIUS) and preload("res://DoorEntry.gd").approaching(offset,direction,Vector2.DOWN):
				current_resident=""
				enter_place()
				return
	if direction==Vector2.ZERO:
		actor.show_frame(row,1)
		return
	var old=actor.position
	var goal=old+direction*stride
	if segment_clear(old,goal):actor.position=goal
	elif not path.is_empty():path.clear()
	else:
		for shift in [Vector2(direction.x*stride,0),Vector2(0,direction.y*stride)]:
			if segment_clear(actor.position,actor.position+shift):actor.position+=shift
	walked+=old.distance_to(actor.position)
	row=(3 if direction.x>0 else 1) if abs(direction.x)>abs(direction.y) else (0 if direction.y>0 else 2)
	actor.show_frame(row,int(walked/2.8)%4)
	update_camera()
	refresh()

func create_visitor():
	visitor=SubViewportContainer.new()
	visitor_layer.add_child(visitor)
	visitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visitor.stretch=true
	var port=SubViewport.new()
	visitor.add_child(port)
	# Separate collision world, camera, HUD, and save from the layout trial.
	port.world_2d=World2D.new()
	game=load("res://Main.tscn").instantiate()
	game.SAVE_FILE=FARM_SAVE
	port.add_child(game)
	if game.choosing_character:game.choose_character(actor.first_name)
	if not game.interior_progress.has("story"):game.interior_progress.story={}
	game.interior_progress.story["intro"]=true
	game.close_dialogue()
	visitor_layer.move_child(activity_return,-1)
	activity_return.text="Back to Valley" if thumb_layout else "Return to River Valley"
	activity_return.pressed.connect(leave_place)
	activity_return.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	layout_hud()
	activity_return.hide()

func pick_bed(index:int):
	if not is_instance_valid(visitor):
		create_visitor()
		visitor.process_mode=Node.PROCESS_MODE_DISABLED
	if index<game.plots.size() and game.plots[index].stage==3:
		game.work_plot(index,2)
		feedback(game.toast,3)
	sync_farm(game.interior_progress,game.plots,game.day,game.clock_minutes)
	refresh()

func enter_place():
	if visitor_layer.visible:return
	if viewing:
		if is_instance_valid(game):game.save_game(false)
		get_tree().change_scene_to_file("res://Main.tscn")
		return
	clear_intent()
	if current_door.is_empty() and current_station!="Ship goods" and ripe_nearby>=0 and current_resident.is_empty():
		pick_bed(ripe_nearby)
		return
	if not current_resident.is_empty():
		var greeting=preload("res://world/river_valley/ValleyScenery.gd").GREETINGS[current_resident]
		activity="Conversation"
		path.clear()
		if not is_instance_valid(visitor):create_visitor()
		visitor.process_mode=Node.PROCESS_MODE_DISABLED
		visitor.hide()
		visitor_layer.show()
		hud.hide()
		game.make_modal(current_resident,true)
		game.dialogue_text.text=greeting
		game.dialogue_panel.reparent(visitor_layer,false)
		ready_to_return=false
		return
	activity=""
	if current_door.is_empty():
		activity=current_station
		if activity.is_empty():return
	last_door=current_door
	path.clear()
	visitor_layer.show()
	hud.hide()
	if not is_instance_valid(visitor):create_visitor()
	visitor.show()
	visitor.process_mode=Node.PROCESS_MODE_INHERIT
	game.close_dialogue()
	game.set_location(false,game.farmhouse.DOOR_POSITION+Vector2(0,100))
	if not activity.is_empty():
		match activity:
			DOG_CARE:
				var dog=game.get_node("FarmDog")
				dog.sync_location()
				if dog.visible:game.set_location(false,dog.safe_point(dog.pet.position+Vector2.DOWN*28))
				game.toast_time=0
				DOG.menu(game)
			"Town Notices":
				game.open_station_notices()
			"Ship goods":
				game.set_location(false,game.SHIPPING_BOX+Vector2(0,35))
				game.open_shipping()
			"Tend field":
				var index=field.closest(actor.position,INF,false)
				game.set_location(false,game.plots[maxi(0,index)].position)
			"Fish from pier":game.travel_to("harbor",Vector2(600,865),false)
			"Pick tea":game.travel_to("tea",game.TEA_SPOTS[0],false)
			"Visit falls":game.travel_to("historic",preload("res://ShrineFalls.gd").APPROACH,false)
		activity_return.visible=activity not in MENU_ACTIVITIES
		ready_to_return=false
		return
	if last_door=="Home":game.enter_house()
	else:game.enter_shop(SERVICES.get(last_door,last_door),true)
	ready_to_return=true

func leave_place():
	if game.fishing_active:game.stop_fishing()
	ready_to_return=false
	door_rearmed=false
	sync_farm(game.interior_progress,game.plots,game.day,game.clock_minutes)
	visitor_layer.hide()
	visitor.process_mode=Node.PROCESS_MODE_DISABLED
	hud.show()
	if game.interior_progress.has("comfort"):
		apply_stick_settings(game.interior_progress.comfort)
		layout_hud()
	chatter_time=0
	controls.text=walk_hint()
	if activity.is_empty():actor.position=facades[last_door]+Vector2(0,5)
	elif activity==DOG_CARE and game.toast_time>0:feedback(game.toast,3)
	activity=""
	activity_return.hide()
	get_window().title="Tea Blossom Hills · River Valley playtest"
	camera.make_current()
	update_camera()
	refresh()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		path.clear()
		clear_intent()
