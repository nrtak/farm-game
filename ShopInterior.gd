extends Node2D

const SIZE := Vector2(1100, 850)
const ENTRY := Vector2(550, 730)
const COUNTER := Vector2(550, 360)
# Text on the counter's in-world sign matches what its service menu actually offers.
const SALES = {
	"Tea Farmhouse":"Tea packing & tasting", "General Store":"Seeds & supplies", "Ranch":"Animals & feed", "Veterinarian":"Animal care",
	"Blacksmith":"Tool upgrades", "Carpentry":"Farm upgrades", "Mountain Carpentry":"Farm upgrades",
	"Café":"Café menu", "Restaurant":"Order a meal", "Inn":"Guest services",
	"Clinic":"Treatment", "Onsen Resort":"Bath tickets", "Mountain Lodge":"Rest at the lodge"
}
const SALES_MAT = Rect2(465,321,170,80)
const WALLET := Vector2(360,450)
var counter_point:=COUNTER
var sales_mat:=SALES_MAT
var kind := ""
var depleted := [false, false, false, false]
var solids: Array[Rect2] = []
var furnishings: Dictionary = {}
var lost_item_visible := false
var residents: Array[Node2D] = []

func setup(service: String) -> void:
	kind = service
	solids = [Rect2(360, 230, 380, 80)]
	if kind == "Mine":
		solids = [Rect2(250, 290, 100, 70), Rect2(750, 290, 100, 70), Rect2(250, 490, 100, 70), Rect2(750, 490, 100, 70)]
	elif kind == "General Store":
		solids.append_array([Rect2(130, 210, 140, 240), Rect2(830, 210, 140, 240), Rect2(160, 540, 170, 90)])
	elif kind == "Blacksmith":
		solids.append_array([Rect2(130, 200, 170, 200), Rect2(800, 230, 180, 110), Rect2(790, 530, 160, 100)])
	elif kind in ["Inn", "Tea Farmhouse", "Harbor Homes", "Hiro Cabin"]:
		solids.append_array([Rect2(140, 210, 150, 190), Rect2(810, 210, 150, 190), Rect2(170, 550, 160, 90)])
	elif kind in ["Town Hall", "Police Box", "Fire Station", "Archive", "Shrine Residence", "Mountain Lodge", "Tea Processing Shed", "Fishing Shop"]:
		solids.append_array([Rect2(150, 220, 160, 160), Rect2(800, 210, 150, 210), Rect2(160, 570, 180, 70)])
	elif kind == "Clinic":
		solids.append_array([Rect2(800, 210, 155, 240), Rect2(150, 220, 160, 80), Rect2(155, 540, 180, 65)])
	else:
		solids.append_array([Rect2(170, 440, 150, 100), Rect2(780, 440, 150, 100), Rect2(170, 650, 150, 100), Rect2(780, 650, 150, 100)])
	apply_expanded_layout()
	if kind in ["Ranch","Veterinarian"]: solids=[Rect2(125,205,150,480),Rect2(820,205,150,480),Rect2(370,230,370,90)]
	if preload("res://InteriorArtwork.gd").ROOMS.has(kind): solids=preload("res://InteriorArtwork.gd").furnishings(kind)
	if kind in preload("res://InteriorPlan.gd").ROOMS and not preload("res://InteriorArtwork.gd").ROOMS.has(kind): solids=preload("res://InteriorPlan.gd").furnishings(kind)
	if kind=="Restaurant": solids.assign(preload("res://world/town/RestaurantLayout.gd").SOLIDS)
	solids=preload("res://WallFurniture.gd").arrange(kind,solids)
	# Some residential and converted shop layouts have only side furniture.
	if kind=="Onsen Resort":
		solids=[preload("res://FarmBuildings.gd").ONSEN_GARDEN,Rect2(737,185,219,112)]
		sales_mat=Rect2(757,302,170,80)
		counter_point=sales_mat.get_center()
	elif SALES.has(kind):
		var has_till=false
		for piece in solids:
			if piece.get_center().x>360 and piece.get_center().x<750 and piece.position.y<300:has_till=true
		if not has_till:solids.append(Rect2(380,185,340,100))
	for rect in [Rect2(90, 150, 920, 20), Rect2(90, 790, 920, 20), Rect2(90, 170, 20, 620), Rect2(990, 170, 20, 620)]: obstacle(rect)
	for rect in solids: obstacle(rect)
	furnishings=preload("res://RoomFurnishings.gd").plan(kind,solids)
	for rect:Rect2 in furnishings: obstacle(rect)
	var people: Array = {"School": [], "Restaurant": ["Hana"], "General Store": ["Keiko", "Seira"], "Blacksmith": ["Gen", "Shohei"], "Café": ["Naomi", "Keiko", "Akira"], "Inn": ["Yumi", "Hana"], "Clinic": ["Kenji", "Aya"], "Town Hall": ["Akira"], "Police Box": ["Taro"], "Fire Station": ["Jiro", "Yuta"], "Archive": ["Haruka"], "Shrine Residence": ["Rei"], "Mountain Lodge": ["Emi", "Hiro"], "Tea Farmhouse": ["Sachiko", "Mika"], "Tea Processing Shed": ["Sachiko"], "Harbor Homes": ["Ken", "Masao"], "Fishing Shop": ["Masao"], "Hiro Cabin": ["Hiro"], "Mine": [], "Carpentry":["Kenta"], "Mountain Carpentry":["Kenta"], "Onsen Resort":[],"Barn":[],"Greenhouse":[],"Upper Floor":[],"Ranch":[],"Veterinarian":[]}[kind]
	var regular_count=people.size()
	for person in preload("res://ResidentRoutine.gd").extra_people(kind):
		if not people.has(person): people.append(person)
	for i in range(people.size()):
		var person: String = people[i]
		var keeper = preload("res://Npc.gd").new()
		add_child(keeper)
		keeper.setup(person, preload("res://CharacterArt.gd").walk(person))
		keeper.position = Vector2(550, 410) if i == 0 else Vector2(730, 540 + (i-1)*110)
		if kind in preload("res://InteriorPlan.gd").ROOMS:
			# Keep the greeting spot and guest on opposite sides of the aisle.
			keeper.position=Vector2(695,415) if i==0 else Vector2(390,555)
		if preload("res://TownInteriorLayout.gd").FURNITURE.has(kind): keeper.position=[Vector2(730,410),Vector2(375,480),Vector2(710,650)][i%3]
		if kind=="Inn" and i==1:
			keeper.position=Vector2(365,480)
		if kind=="Fishing Shop" and i==0:
			keeper.position=Vector2(680,415)
		if kind in ["Café","Restaurant"] and i<regular_count:
			keeper.position=[Vector2(694,410),Vector2(382,397),Vector2(618,650)][i]
		keeper.position=safe_point(keeper.position)
		if i>=regular_count:
			keeper.position=extra_resident_point()
			if kind=="Restaurant":
				keeper.position=safe_point(Vector2(478,600) if person=="Jiro" else Vector2(622,601))
		keeper.paused = i == 0
		if i > 0: keeper.set_route([])
		keeper.show_frame((1 if person=="Jiro" else 3) if kind=="Restaurant" and i>0 else 0, 1)
		keeper.z_index = 4
		residents.append(keeper)
	queue_redraw()

func counter_art()->Array:
	match kind:
		"Clinic","Veterinarian":return ["interior-special",7]
		"Blacksmith","Carpentry","Mountain Carpentry":return ["interior-north",6]
		"Restaurant","Café":return ["interior-special",2]
		_:return ["interior-north",2]

func obstacle(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 32
	body.position = rect.get_center()
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func is_walkable(point: Vector2) -> bool:
	if not Rect2(125, 185, 850, 585).has_point(point): return false
	if preload("res://TownInteriorLayout.gd").FURNITURE.has(kind) and point.y>710 and (point.x<480 or point.x>620): return false
	for rect:Rect2 in furnishings:
		if rect.grow(14).has_point(point): return false
	for rect in solids:
		if rect.grow(14).has_point(point): return false
	return true

func _draw() -> void:
	if get_parent().has_meta("angled_world"): return
	if kind=="Restaurant":
		draw_texture_rect(load("res://world/town/restaurant.png"),Rect2(Vector2.ZERO,SIZE),false)
		return
	if kind in ["Ranch","Veterinarian"]:
		preload("res://RanchServices.gd").draw_room(self);return
	if kind in ["Greenhouse","Upper Floor"]:
		preload("res://FarmBuildings.gd").draw_room(self)
		return
	if kind == "Barn":
		preload("res://BarnLife.gd").draw_room(self)
		return
	if kind == "Mine":
		preload("res://MineDecor.gd").draw_room(self)
		return
	if kind in preload("res://InteriorPlan.gd").ROOMS and not preload("res://InteriorArtwork.gd").ROOMS.has(kind):
		preload("res://InteriorPlan.gd").draw_room(self)
		return
	var artwork: Texture2D=preload("res://InteriorArtwork.gd").texture(kind)
	if artwork != null:
		draw_texture_rect(artwork,Rect2(Vector2.ZERO,SIZE),false)
		draw_wallet()
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("33473d"))
	draw_rect(Rect2(90, 70, 920, 740), Color("72523d"))
	draw_rect(Rect2(110, 90, 880, 80), Color("e3cda4"))
	draw_rect(Rect2(110, 170, 880, 620), Color("bfa177"))
	for y in range(190, 790, 65): draw_line(Vector2(110, y), Vector2(990, y), Color("aa8b64"), 2)
	for x in [220, 810]:
		draw_rect(Rect2(x, 100, 90, 55), Color("a8c7bd"))
		draw_rect(Rect2(x, 100, 90, 55), Color("72523d"), false, 5)
	draw_rect(Rect2(440, 670, 220, 120), Color("8d9b77"))
	for rect in solids:
		draw_rect(rect, Color("72523d"))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 15)), Color("a47a52"))
	if kind in ["Carpentry", "Mountain Carpentry"]:
		for rect in [Rect2(145,215,165,180),Rect2(810,215,150,200),Rect2(150,550,170,80)]:
			draw_rect(rect,Color("a98960"))
			for x in range(int(rect.position.x)+12,int(rect.end.x),25): draw_line(Vector2(x,rect.position.y+10),Vector2(x,rect.end.y-10),Color("795d40"),3)
		draw_rect(Rect2(175,240,105,100),Color("efdfbb"))
		draw_rect(Rect2(190,260,75,55),Color("98a888"),false,3)
		pass # Furniture is identified by its shape.
		pass # Furniture is identified by its shape.
		pass # Furniture is identified by its shape.
	elif kind in ["General Store", "Inn", "Blacksmith", "Café", "Clinic"]:
		draw_expanded_room()
	elif kind == "General Store":
		for x in [150, 850]:
			for y in [235, 310, 385]:
				draw_rect(Rect2(x, y, 100, 35), Color("d8c896"))
				draw_circle(Vector2(x + 30, y + 17), 10, Color("82946d"))
		draw_rect(Rect2(185, 560, 120, 45), Color("87976e"))
	elif kind == "Blacksmith":
		draw_rect(Rect2(150, 220, 130, 120), Color("514b45"))
		draw_rect(Rect2(180, 270, 70, 45), Color("d69a52"))
		draw_rect(Rect2(820, 250, 140, 50), Color("6d7170"))
		draw_rect(Rect2(865, 300, 50, 30), Color("545c58"))
		draw_circle(Vector2(870, 565), 30, Color("798d83"))
	elif kind in ["Town Hall", "Police Box", "Fire Station", "Archive", "Shrine Residence", "Mountain Lodge", "Tea Processing Shed", "Fishing Shop"]:
		var accent := Color("82947c") if kind == "Town Hall" else (Color("80979e") if kind == "Police Box" else Color("ae7964"))
		draw_rect(Rect2(170, 235, 115, 115), Color("e6d5ad"))
		draw_rect(Rect2(185, 250, 85, 85), accent)
		for y in [245, 305, 365]:
			draw_rect(Rect2(815, y, 120, 35), accent)
		draw_rect(Rect2(170, 585, 160, 40), accent)
		if kind == "Tea Processing Shed":
			for y in [245, 305, 365]:
				for x in [835, 870, 905]: draw_circle(Vector2(x, y + 17), 9, Color("82947c"))
		elif kind == "Fishing Shop":
			for x in [825, 865, 905]:
				draw_line(Vector2(x, 250), Vector2(x, 395), Color("d9c998"), 4)
				draw_circle(Vector2(x + 7, 385), 7, Color("697e79"))
		var labels := {"Town Hall": ["Town plan", "Archives", "Waiting seats"], "Police Box": ["Patrol desk", "Lost property", "Waiting seats"], "Fire Station": ["Drill board", "Equipment", "Rest bench"], "Archive": ["Old maps", "Family records", "Reading bench"], "Shrine Residence": ["Festival plan", "Tea cabinet", "Sitting area"], "Mountain Lodge": ["Trail map", "Supplies", "Rest bench"], "Tea Processing Shed": ["Sorting table", "Drying trays", "Packing bench"], "Fishing Shop": ["Gear desk", "Fishing tackle", "Repair bench"]}
		for item in [[labels[kind][0], Vector2(140, 415)], [labels[kind][1], Vector2(790, 455)], [labels[kind][2], Vector2(140, 675)]]:
			pass # Furniture is identified by its shape.
	elif kind in ["Inn", "Clinic", "Tea Farmhouse", "Harbor Homes", "Hiro Cabin"]:
		var beds := [Rect2(140, 210, 150, 190), Rect2(810, 210, 150, 190)] if kind in ["Inn", "Tea Farmhouse", "Harbor Homes", "Hiro Cabin"] else [Rect2(800, 210, 155, 240)]
		if kind == "Hiro Cabin": beds = [Rect2(140, 210, 150, 190)]
		for bed in beds:
			draw_rect(bed.grow(-8), Color("e8dbba"))
			draw_rect(Rect2(bed.position + Vector2(15, 15), Vector2(bed.size.x - 30, 40)), Color("f3e9d4"))
			draw_rect(Rect2(bed.position + Vector2(10, 65), bed.size - Vector2(20, 75)), Color("8d9b87") if kind == "Clinic" else Color("a9a783"))
		if kind in ["Inn", "Tea Farmhouse", "Harbor Homes", "Hiro Cabin"]:
			if kind == "Hiro Cabin":
				for y in [245, 305, 365]: draw_rect(Rect2(825, y, 115, 30), Color("8d9b87"))
			draw_rect(Rect2(135, 530, 240, 145), Color("bac096"), false, 5)
			draw_circle(Vector2(245, 590), 20, Color("ded1af"))
			pass # Furniture is identified by its shape.
			pass # Furniture is identified by its shape.
		else:
			draw_rect(Rect2(175, 235, 100, 45), Color("dedac6"))
			draw_line(Vector2(225, 245), Vector2(225, 270), Color("9c7768"), 6)
			draw_line(Vector2(213, 257), Vector2(237, 257), Color("9c7768"), 6)
			draw_rect(Rect2(165, 550, 160, 35), Color("8d9b87"))
			pass # Furniture is identified by its shape.
			pass # Furniture is identified by its shape.
	else:
		for point in [Vector2(245, 490), Vector2(855, 490), Vector2(245, 700), Vector2(855, 700)]:
			draw_circle(point, 24, Color("e5d6b4"))
			draw_circle(point + Vector2(12, -5), 8, Color("735d44"))
			for dx in [-100, 100]: draw_rect(Rect2(point + Vector2(dx - 18, -20), Vector2(36, 40)), Color("7d927b"))
	draw_wallet()

	if preload("res://InteriorLife.gd").ACTIVITIES.has(kind):
		draw_rect(Rect2(398,450,24,28),Color("f0dfb9"))
		draw_line(Vector2(410,450),Vector2(410,478),Color("795d42"),2)
		pass # Furniture is identified by its shape.
	preload("res://RoomDetails.gd").draw_details(self)
	preload("res://InteriorDecor.gd").draw_service(self)
	pass # Furniture is identified by its shape.
	draw_string(ThemeDB.fallback_font, Vector2(440, 775), "Exit ↓", HORIZONTAL_ALIGNMENT_CENTER, 220, 23, Color("493b2d"))

func nearest_resident(point: Vector2) -> Node2D:
	var closest:Node2D
	var reach:=120.0
	for resident in get_children():
		if resident.get_script()!=preload("res://Npc.gd") or not resident.visible:continue
		var distance=resident.position.distance_to(point)
		if distance<reach:
			closest=resident
			reach=distance
	return closest
func tick(delta: float) -> void:
	for resident in residents:
		if resident.visible: resident.tick(delta)
# Keep the central aisle and resident route open in every service room.
func apply_expanded_layout() -> void:
	match kind:
		"Greenhouse": solids=[preload("res://FarmBuildings.gd").CISTERN_BODY]
		"Upper Floor": solids=[Rect2(170,220,150,200),Rect2(710,220,150,200),Rect2(420,280,260,130)]
		"Barn":
			solids = [Rect2(420,185,260,75)]
			for i in range(8):
				var p: Vector2 = preload("res://BarnLife.gd").animal_point(i)
				var footprint=Vector2(136,84) if i%2==0 else Vector2(84,100)
				solids.append(Rect2(p-footprint*.5,footprint))
		"Onsen Resort": solids = [Rect2(360,230,380,80),Rect2(145,220,160,180),Rect2(790,425,175,210),Rect2(150,570,165,65)]
		"Carpentry", "Mountain Carpentry": solids = [Rect2(360,230,380,80),Rect2(145,215,165,180),Rect2(810,215,150,200),Rect2(150,550,170,80)]
		"General Store": solids = [Rect2(360,230,380,80), Rect2(135,200,155,240), Rect2(810,200,165,245), Rect2(150,550,170,80), Rect2(820,570,140,80)]
		"Inn": solids = [Rect2(360,230,380,80), Rect2(140,210,165,190), Rect2(810,210,165,190), Rect2(150,535,160,95), Rect2(825,535,140,95)]
		"Blacksmith": solids = [Rect2(360,230,380,80), Rect2(135,210,165,210), Rect2(815,220,160,160), Rect2(145,550,170,85), Rect2(825,555,140,85)]
		"Café": solids = [Rect2(360,230,380,80), Rect2(140,215,170,120), Rect2(815,215,160,120), Rect2(165,450,150,100), Rect2(815,450,150,100), Rect2(165,645,150,100), Rect2(815,645,150,100)]
		"Clinic": solids = [Rect2(360,230,380,80), Rect2(140,220,170,100), Rect2(810,215,165,240), Rect2(145,555,170,70), Rect2(825,565,145,80)]

func furnishing(rect: Rect2, color: Color) -> void:
	draw_rect(rect, Color("72523d"))
	draw_rect(Rect2(rect.position + Vector2(5,5), rect.size - Vector2(10,18)), color)

func room_label(text: String, point: Vector2) -> void:
	pass # Furniture is identified by its shape.

func draw_expanded_room() -> void:
	var cream := Color("e6d5ad")
	var sage := Color("8d9b77")
	match kind:
		"General Store":
			for x in [145,820]:
				for y in [220,290,360]:
					furnishing(Rect2(x,y,135,45), cream)
					for dx in [20,65,105]:
						draw_rect(Rect2(x+dx,y+8,21,22), sage if x == 145 else Color("c3a477"))
			furnishing(Rect2(155,555,160,70),sage)
			for x in [830,895]: furnishing(Rect2(x,580,55,55),cream)
			room_label("Seeds & produce",Vector2(130,490))
			room_label("Household supplies",Vector2(790,490))
			room_label("Seed display",Vector2(140,665))
			room_label("Stockroom crates",Vector2(790,690))
		"Inn":
			for x in [150,820]:
				draw_rect(Rect2(x,220,145,170),cream)
				draw_rect(Rect2(x+15,230,115,35),Color("f3e9d4"))
				draw_rect(Rect2(x+10,280,125,100),sage)
				draw_line(Vector2(x-10,185),Vector2(x-10,430),Color("72523d"),8)
			furnishing(Rect2(155,540,150,85),cream)
			draw_circle(Vector2(230,580),18,sage)
			furnishing(Rect2(830,540,130,85),sage)
			room_label("Guest room 1",Vector2(135,460))
			room_label("Guest room 2",Vector2(800,460))
			room_label("Shared dining",Vector2(135,670))
			room_label("Guest lounge",Vector2(800,670))
		"Blacksmith":
			furnishing(Rect2(145,220,145,185),Color("545c58"))
			draw_rect(Rect2(165,265,105,70),Color("493b2d"))
			draw_colored_polygon(PackedVector2Array([Vector2(180,325),Vector2(195,285),Vector2(215,310),Vector2(238,278),Vector2(260,325)]),Color("d69a52"))
			furnishing(Rect2(825,230,140,135),sage)
			for x in [850,890,930]:
				draw_line(Vector2(x,250),Vector2(x,340),Color("72523d"),7)
				draw_line(Vector2(x-15,250),Vector2(x+15,250),cream,9)
			furnishing(Rect2(155,555,150,70),Color("747970"))
			draw_colored_polygon(PackedVector2Array([Vector2(190,560),Vector2(275,560),Vector2(255,580),Vector2(240,580),Vector2(240,607),Vector2(210,607),Vector2(210,580)]),Color("545c58"))
			for x in [835,900]: furnishing(Rect2(x,565,55,60),Color("747970"))
			room_label("Forge",Vector2(145,460))
			room_label("Tool racks",Vector2(815,420))
			room_label("Anvil workbench",Vector2(130,670))
			room_label("Metal stock",Vector2(815,685))
		"Café":
			furnishing(Rect2(150,225,150,100),sage)
			draw_rect(Rect2(170,240,65,55),Color("747970"))
			draw_circle(Vector2(200,265),16,Color("493b2d"))
			furnishing(Rect2(825,225,140,100),cream)
			for x in [850,890,930]: draw_circle(Vector2(x,265),13,sage)
			for x in [175,825]:
				for y in [460,655]:
					furnishing(Rect2(x,y,130,85),cream)
					draw_circle(Vector2(x+65,y+35),15,sage)
					for dx in [15,95]: draw_rect(Rect2(x+dx,y+58,25,18),sage)
			room_label("Kitchen",Vector2(145,380))
			room_label("Tea & pastries",Vector2(800,380))
		"Clinic":
			furnishing(Rect2(150,230,150,80),cream)
			draw_line(Vector2(225,245),Vector2(225,290),sage,10)
			draw_line(Vector2(205,268),Vector2(245,268),sage,10)
			draw_rect(Rect2(820,225,145,220),cream)
			draw_rect(Rect2(835,235,115,45),Color("f3e9d4"))
			draw_rect(Rect2(830,295,125,140),sage)
			draw_line(Vector2(790,200),Vector2(790,470),Color("b5bcaa"),10)
			furnishing(Rect2(155,560,150,55),sage)
			for x in [835,900]: furnishing(Rect2(x,575,55,60),cream)
			room_label("Medical cabinet",Vector2(130,355))
			room_label("Examination area",Vector2(790,490))
			room_label("Waiting seats",Vector2(135,670))
			room_label("Clean supplies",Vector2(790,690))

func draw_wallet() -> void:
	if not lost_item_visible: return
	draw_circle(WALLET,28,Color(1,.9,.55,.35))
	draw_rect(Rect2(WALLET-Vector2(20,16),Vector2(40,32)),Color("956f4a"))
	draw_rect(Rect2(WALLET-Vector2(15,11),Vector2(30,22)),Color("d5b57e"))
	draw_circle(WALLET+Vector2(10,0),3,Color("725332"))

func safe_point(preferred: Vector2) -> Vector2:
	if is_walkable(preferred): return preferred
	for radius in range(24,600,24):
		for step in range(24):
			var candidate:=preferred+Vector2.from_angle(step*TAU/24)*radius
			if is_walkable(candidate): return candidate
	return ENTRY

func extra_resident_point()->Vector2:
	for y in [610,680,540]:
		for x in [480,620,760,340]:
			var point=Vector2(x,y)
			if not is_walkable(point):continue
			var clear=true
			for npc in residents:
				if npc.position.distance_to(point)<100:clear=false;break
			if clear:return point
	return safe_point(Vector2(550,600))
