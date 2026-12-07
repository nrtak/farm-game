extends Node2D

const SIZE := Vector2(1600, 1200)
const NpcScript = preload("res://Npc.gd")
const SpriteLibrary = preload("res://SpriteLibrary.gd")
const Cast = preload("res://Cast.gd")
var kind := ""
var fishing_state := 0
var fishing_spot := Vector2.ZERO
var npcs: Array[Node2D] = []
var solids: Array[Rect2] = []
var resident_buildings: Array[Rect2] = []
var title := ""
var background: Texture2D
var scenery_polygons: Array = []
var scenery_circles: Array = []
var land_outline := PackedVector2Array()
var pond_outline := PackedVector2Array()
var pier_area := Rect2()
var walk_outline := PackedVector2Array()
var water_polygons: Array[PackedVector2Array] = []
var water_bounds: Array[Rect2] = []
const PARK_BENCHES := preload("res://world/overhead/TeaPark.gd").BENCHES
const TEA_LAND := Vector2(1600,1650)
const TEA_SLOPE_START := 800.0
static func tea_east_edge(y:float)->float:
	return lerpf(TEA_LAND.x,1180.0,clampf((y-TEA_SLOPE_START)/(TEA_LAND.y-TEA_SLOPE_START),0.0,1.0))

func land_size() -> Vector2:
	return TEA_LAND if kind=="tea" else SIZE

# Open headland behind the harbor shops, from the cove to the town verge.
const HARBOR_HEADLAND = [Vector2(185,75),Vector2(147.92,0),Vector2(330,-175),Vector2(420,-410),Vector2(750,-408),Vector2(1260,-398),Vector2(1660,-382),Vector2(1675,730),Vector2(1575,840),Vector2(1540,26)]

const MINE_DOOR := Vector2(1380,205)

func setup(area: String, people: Array) -> void:
	kind = area
	if area=="mountain":
		var board=Label.new();board.text="TEA COUNTRY →";board.position=Vector2(865,1015);board.z_index=220;board.add_theme_font_size_override("font_size",20);board.add_theme_color_override("font_color",Color("493b2d"));var style=StyleBoxFlat.new();style.bg_color=Color("f1dfb3");style.border_color=Color("886742");style.set_border_width_all(2);style.content_margin_left=8;style.content_margin_right=8;style.content_margin_top=5;style.content_margin_bottom=5;board.add_theme_stylebox_override("normal",style);add_child(board)
	title = {"tea": "Tea Country", "harbor": "Western Harbor", "mountain": "Mountain & Lake", "historic": "Shrine Grounds"}[kind]
	var art := {"harbor":"map-harbor-open-v2.png","mountain":"map-mountain-open-v2.png","historic":"map-historic-approved-v1.png","tea":"map-tea-open-v2.png"}
	background = load("res://assets/"+art[kind])
	var spec: Dictionary=preload("res://ApprovedMapLayout.gd").spec(kind)
	for point in spec.get("walk_outline",[]): walk_outline.append(Vector2(point[0],point[1]))
	if area=="tea":walk_outline=PackedVector2Array([Vector2.ZERO,Vector2(TEA_LAND.x,0),Vector2(TEA_LAND.x,TEA_SLOPE_START),Vector2(tea_east_edge(TEA_LAND.y),TEA_LAND.y),Vector2(0,TEA_LAND.y)])
	for outline in spec.get("water_polygons",[]):
		var polygon := PackedVector2Array()
		for point in outline: polygon.append(Vector2(point[0],point[1]))
		water_polygons.append(polygon)
		var bounds=Rect2(polygon[0],Vector2.ZERO)
		for vertex in polygon:bounds=bounds.expand(vertex)
		water_bounds.append(bounds.grow(13))
	for point in spec.get("land",[]): land_outline.append(Vector2(point[0],point[1]))
	for point in spec.get("pond",[]): pond_outline.append(Vector2(point[0],point[1]))
	var dock: Array=spec.get("pier",spec.get("dock",[]))
	if dock.size()==4: pier_area=Rect2(dock[0],dock[1],dock[2],dock[3])
	# The overhead forest uses individual visible trunks, not old artwork-sized
	# rectangular no-walk patches across otherwise open grass.
	for rect in preload("res://ApprovedMapLayout.gd").buildings(kind)+preload("res://RegionBorders.gd").rects(kind):
		solids.append(rect)
		obstacle(rect)
	if area=="tea":
		for bench in PARK_BENCHES:
			solids.append(bench)
			obstacle(bench)
	scenery_polygons=[]
	scenery_circles=[]
	for polygon in scenery_polygons:
		var body := StaticBody2D.new()
		body.collision_layer=16; body.collision_mask=0
		var shape := CollisionPolygon2D.new()
		shape.polygon=polygon; body.add_child(shape); add_child(body)
	for circle in scenery_circles:
		var body := StaticBody2D.new()
		body.collision_layer=16; body.collision_mask=0; body.position=circle[0]
		var collider := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius=circle[1]; collider.shape=shape
		body.add_child(collider); add_child(body)
	# Joined outdoor maps have no invisible rectangular edge colliders.
	for i in range(people.size()):
		var person: String = people[i]
		var npc := NpcScript.new()
		add_child(npc)
		var posts := {"Mika":Vector2(960,445),"Sachiko":Vector2(1425,555),"Ken":Vector2(770,470),"Masao":Vector2(1230,480),"Emi":Vector2(470,520),"Hiro":Vector2(1210,530),"Haruka":Vector2(1260,550),"Rei":Vector2(950,750)}
		npc.position = safe_npc_point(posts.get(person,Vector2(800,600)))
		var index := Cast.index_of(person)
		var walk_path := "res://assets/npc-%s-walk.png" % person.to_lower()
		if preload("res://CharacterArt.gd").walk(person) != null: npc.setup(person, preload("res://CharacterArt.gd").walk(person))
		else: npc.setup_turnaround(person, SpriteLibrary.turnaround(index.x), index.y, index.x)
		npc.z_index = 4
		npc.set_route([])
		npcs.append(npc)
	add_label(title, Vector2(570, 60), Vector2(460, 50))
	var return_labels := {"harbor":["East · Town",Vector2(1350,555)],"tea":["West · Town",Vector2(24,555)],"historic":["South · Town",Vector2(810,1070)],"mountain":["South · Town",Vector2(680,1070)]}
	if kind not in ["tea","harbor"]: add_label(return_labels[kind][0],return_labels[kind][1],Vector2(260,45))
	# Signs are painted beside each building in the approved artwork.
	queue_redraw()

func add_label(text: String, where: Vector2, dimensions: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = where
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", Color("493b2d"))
	add_child(label)

func obstacle(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	body.position = rect.get_center()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func tick(delta: float, _minute: float) -> void:
	for npc in npcs:
		if not npc.visible: continue
		npc.position = safe_npc_point(npc.position)
		npc.tick(delta)
		npc.z_index = clampi(int(npc.position.y / 10), 1, 119)

func nearest_npc(point: Vector2) -> Node2D:
	var result: Node2D
	var distance := 120.0
	for npc in get_children():
		if npc.get_script() != NpcScript or not npc.visible: continue
		var candidate := point.distance_to(npc.position)
		if candidate < distance:
			distance = candidate
			result = npc
	return result

func is_walkable(point: Vector2, joined_edge:bool=false) -> bool:
	if kind=="harbor" and Geometry2D.is_point_in_polygon(point,preload("res://world/angled/TidepoolCove.gd").land()):
		if not preload("res://world/angled/TidepoolCove.gd").walkable(point,land_outline):return false
		for rect in solids:
			if rect.grow(16).has_point(point):return false
		return true
	if kind=="harbor" and Geometry2D.is_point_in_polygon(point,HARBOR_HEADLAND):
		for trunk in scenery_circles:
			if point.distance_to(trunk[0])<float(trunk[1])+16:return false
		for rect in solids:
			if rect.grow(16).has_point(point):return false
		return true
	if preload("res://OutdoorContinuity.gd").corridor(kind,point) and not joined_edge:return true
	for offset in [Vector2.ZERO,Vector2(12,0),Vector2(-12,0),Vector2(0,12),Vector2(0,-12)]:
		var foot: Vector2=point+offset
		# At a joined map edge the neighbouring ground can support the rest of the body.
		if not walk_outline.is_empty() and (not joined_edge or offset==Vector2.ZERO):
			if not Geometry2D.is_point_in_polygon(foot,walk_outline):return false
		for water in water_polygons:
			if Geometry2D.is_point_in_polygon(foot,water): return false
		if kind=="harbor" and not Geometry2D.is_point_in_polygon(foot,land_outline) and not Geometry2D.is_point_in_polygon(foot,preload("res://world/angled/TidepoolCove.gd").land()) and not pier_area.has_point(foot) and not Rect2(130,510,330,90).has_point(foot): return false
		if kind=="tea" and Geometry2D.is_point_in_polygon(foot,pond_outline) and not pier_area.has_point(foot): return false
	# Axis samples alone can leave a one-person "safe" dot between diagonal water edges.
	# Match the round player body so recovery never strands somebody on that false ledge.
	for i in range(water_polygons.size()):
		if i>=water_bounds.size() or not water_bounds[i].has_point(point):continue
		var water=water_polygons[i]
		for edge in range(water.size()):
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,water[edge],water[(edge+1)%water.size()]))<169:return false
	if not (Rect2(Vector2.ZERO,land_size()).grow(20) if joined_edge else Rect2(Vector2(24,24),land_size()-Vector2(48,48))).has_point(point):return false
	for polygon in scenery_polygons:
		if Geometry2D.is_point_in_polygon(point,polygon): return false
	for circle in scenery_circles:
		if point.distance_to(circle[0]) < float(circle[1])+16: return false
	for rect in solids:
		if rect.grow(16).has_point(point): return false
	return true

func safe_point(preferred: Vector2) -> Vector2:
	if is_walkable(preferred): return preferred
	for radius in range(32,481,32):
		for i in range(24):
			var candidate := preferred+Vector2(radius,0).rotated(TAU*i/24.0)
			if is_walkable(candidate): return candidate
	return Vector2(800,600)

func _draw() -> void:
	if get_parent().has_meta("angled_world"): return
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, SIZE), false)
		preload("res://WideRoads.gd").draw(self,kind)
		if kind == "mountain":
			draw_rect(Rect2(1350,795,210,44),Color("e6c995"))
			draw_string(ThemeDB.fallback_font,Vector2(1360,825),"Waterfall →",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("493b2d"))
			draw_string(ThemeDB.fallback_font, MINE_DOOR+Vector2(-40,45), "Mine", HORIZONTAL_ALIGNMENT_CENTER, 110, 24, Color("493b2d"))
		if kind == "tea":
			for spot in [Vector2(860,826),Vector2(860,996),Vector2(1333,844)]:
				draw_circle(spot, 25, Color("d8c393"))
				draw_line(spot + Vector2(0, 10), spot + Vector2(0, -10), Color("60834f"), 4)
				draw_circle(spot + Vector2(-7, -3), 8, Color("60834f"))
				draw_circle(spot + Vector2(7, -9), 8, Color("60834f"))
		if kind == "harbor":
			for spot in [Vector2(600,865),Vector2(600,965)]:
				draw_circle(spot, 26, Color(0.90, 0.83, 0.63, 0.7))
				draw_line(spot + Vector2(-8, 8), spot + Vector2(8, -8), Color("493b2d"), 4)
				draw_string(ThemeDB.fallback_font, spot + Vector2(-42, -36), "Fish", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("493b2d"))
			if fishing_state > 0:
				var bob := fishing_spot + Vector2(0, 75)
				draw_line(fishing_spot, bob, Color("e4dab9"), 2)
				draw_circle(bob, 7, Color("b97764") if fishing_state == 1 else Color("e5cb85"))
				if fishing_state == 2: draw_circle(bob, 16, Color("e5cb85"), false, 3)
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("92aa77"))
	if kind == "harbor":
		draw_rect(Rect2(0, 800, 1600, 400), Color("78a7ae"))
		draw_rect(Rect2(0, 790, 1600, 80), Color("d8c393"))
		for x in [280, 1250]:
			draw_rect(Rect2(x, 820, 100, 270), Color("a18c64"))
	elif kind == "tea":
		for y in range(720, 1100, 65):
			for x in [100, 1050]:
				draw_style_box(hedge_box(), Rect2(x, y, 440, 30))
	elif kind == "mountain":
		draw_circle(Vector2(1230, 880), 240, Color("82adb0"))
		for x in range(40, 1500, 160): draw_circle(Vector2(x, 90), 65, Color("607e55"))
	elif kind == "historic":
		draw_rect(Rect2(1110, 90, 18, 75), Color("a66b52"))
		draw_rect(Rect2(1250, 90, 18, 75), Color("a66b52"))
		draw_line(Vector2(1090, 80), Vector2(1280, 80), Color("a66b52"), 16)
	draw_rect(Rect2(680, 440, 240, 760), Color("d8c393"))
	draw_rect(Rect2(200, 460, 1200, 180), Color("d8c393"))
	for rect in solids:
		draw_rect(rect, Color("c8ad7f"))
		draw_rect(Rect2(rect.position - Vector2(20, 0), Vector2(rect.size.x + 40, 110)), Color("596267"))
		draw_rect(Rect2(rect.get_center().x - 35, rect.end.y - 100, 70, 100), Color("786246"))
		for x in [rect.position.x + 40, rect.end.x - 95]: draw_rect(Rect2(x, rect.end.y - 100, 55, 55), Color("e6d3a5"))

func hedge_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("60834f")
	box.set_corner_radius_all(12)
	return box

func mine_arch() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("747970")
	box.corner_radius_top_left = 45
	box.corner_radius_top_right = 45
	return box

func draw_mountain_resort() -> void:
	preload("res://EntrancePaths.gd").draw_path(self,PackedVector2Array([Vector2(350,750),Vector2(480,770),Vector2(650,800),Vector2(800,800)]))
	preload("res://EntrancePaths.gd").draw_path(self,PackedVector2Array([Vector2(1310,880),Vector2(1170,910),Vector2(970,920),Vector2(800,930)]))
	draw_texture_rect(preload("res://assets/onsen-exterior-v1.png"),Rect2(140,480,420,260),false)
	draw_texture_rect(preload("res://assets/carpentry-exterior-v1.png"),Rect2(1130,630,360,250),false)
	# Steam belongs to the natural spring at the left shoreline.
	for p in [Vector2(180,940),Vector2(360,1030),Vector2(480,1110)]:
		draw_arc(p,28,-1.7,0.4,14,Color(0.95,0.97,0.93,0.55),3)

func is_npc_walkable(point:Vector2)->bool:
	for bounds in resident_buildings:
		if bounds.has_point(point):return false
	return is_walkable(point)

func safe_npc_point(preferred: Vector2) -> Vector2:
	var doors: Array = preload("res://ApprovedMapLayout.gd").doors(kind).values()
	for radius in range(0,500,32):
		for step in range(1 if radius==0 else 24):
			var candidate := preferred+Vector2.from_angle(step*TAU/24)*radius
			if not is_npc_walkable(candidate) or not (preload("res://ApprovedMapLayout.gd").is_path(kind,candidate,SIZE) or preload("res://MapHabitat.gd").sample(kind,candidate,SIZE,"grass")): continue
			var clear := true
			for door in doors:
				if absf(candidate.x-door.x)<180 and candidate.y>door.y-40 and candidate.y<door.y+180: clear=false
			if clear: return candidate
	return preload("res://world/overhead/BuildingArt.gd").nearest_open_ground(self,preferred,land_size())
