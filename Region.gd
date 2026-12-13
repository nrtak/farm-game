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
var background_path:String
# The pack audit checks the original maps without loading them during gameplay.
var background:Texture2D:
	get:return load(background_path) if not background_path.is_empty() else null
var scenery_circles: Array = []
var land_outline := PackedVector2Array()
var pond_outline := PackedVector2Array()
var pier_area := Rect2()
var walk_outline := PackedVector2Array()
var water_polygons: Array[PackedVector2Array] = []
var water_bounds: Array[Rect2] = []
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
	title = {"tea": "Tea Country", "harbor": "Western Harbor", "mountain": "Highlands", "historic": "Shrine Grounds"}[kind]
	var art := {"harbor":"map-harbor-open-v2.png","mountain":"map-mountain-open-v2.png","historic":"map-historic-approved-v1.png","tea":"map-tea-open-v2.png"}
	background_path="res://assets/"+art[kind]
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
	if area=="harbor":
		var basin=preload("res://world/angled/TidepoolCove.gd").pool()
		water_polygons.append(basin)
		var bounds=Rect2(basin[0],Vector2.ZERO)
		for vertex in basin:bounds=bounds.expand(vertex)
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
	if kind=="mountain":
		preload("res://world/angled/CedarBath.gd").add_collision(self)
	# Joined outdoor maps have no invisible rectangular edge colliders.
	for i in range(people.size()):
		var person: String = people[i]
		var npc := NpcScript.new()
		add_child(npc)
		var posts := {"Mika":Vector2(960,445),"Sachiko":Vector2(1425,555),"Ken":Vector2(770,470),"Masao":Vector2(1230,480),"Emi":Vector2(470,520),"Hiro":Vector2(1210,530),"Haruka":Vector2(1260,550),"Rei":Vector2(950,750)}
		npc.position = safe_npc_point(posts.get(person,Vector2(800,600)))
		var index := Cast.index_of(person)
		var walk = preload("res://CharacterArt.gd").walk(person)
		if walk != null: npc.setup(person, walk)
		else: npc.setup_turnaround(person, SpriteLibrary.turnaround(index.x), index.y, index.x)
		npc.z_index = 4
		npc.set_route([])
		npcs.append(npc)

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
	if kind=="mountain" and preload("res://world/angled/CedarBath.gd").blocks(point):return false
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
		if kind=="harbor" and not Geometry2D.is_point_in_polygon(foot,land_outline) and not pier_area.has_point(foot) and not Rect2(130,510,330,90).has_point(foot): return false
		if kind=="tea" and Geometry2D.is_point_in_polygon(foot,pond_outline) and not pier_area.has_point(foot): return false
	# Axis samples alone can leave a one-person "safe" dot between diagonal water edges.
	# Match the round player body so recovery never strands somebody on that false ledge.
	for i in range(water_polygons.size()):
		if i>=water_bounds.size() or not water_bounds[i].has_point(point):continue
		var water=water_polygons[i]
		for edge in range(water.size()):
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,water[edge],water[(edge+1)%water.size()]))<169:return false
	if not (Rect2(Vector2.ZERO,land_size()).grow(20) if joined_edge else Rect2(Vector2(24,24),land_size()-Vector2(48,48))).has_point(point):return false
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
	# Retired offshore cove saves may be too far from the new beach for a local search.
	if kind=="harbor":return Vector2(965,709)
	return Vector2(800,600)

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
