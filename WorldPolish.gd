extends Node2D
var farm
var greenhouse_wall:=Rect2()
var path: Array[Vector2] = []
var harvest_target:=-1
var greenhouse_target:=false
var stalled_time := 0.0
var attempted_detour := false
var crossing_target:Variant=null
var grids := {}
var marker := Vector2.ZERO
var marker_time := 0.0
var light: CanvasModulate
var light_time := 0.0
var movement_query := PhysicsShapeQueryParameters2D.new()
var movement_shape := CircleShape2D.new()
func setup(game) -> void:
	farm = game
	light = CanvasModulate.new()
	add_child(light)
	z_index = 300
	movement_shape.radius=farm.PLAYER_RADIUS+1
	movement_query.shape=movement_shape
	movement_query.exclude=[farm.player.get_rid()]
func _process(delta: float) -> void:
	if farm == null: return
	light_time -= delta
	if light_time <= 0:
		light_time = 0.5
		light.color = daylight(farm.clock_minutes) if farm.location != "shop" and not farm.inside_house else Color.WHITE
	var marker_was_visible := marker_time > 0
	marker_time = 1.0 if not path.is_empty() else maxf(0,marker_time-delta)
	if marker_was_visible: queue_redraw()
static func daylight(minute: float) -> Color:
	var times := [0.0,300.0,420.0,600.0,900.0,1050.0,1140.0,1260.0,1440.0]
	var colors := [Color("687896"),Color("687896"),Color("fffdf8"),Color.WHITE,Color.WHITE,Color("fff3e8"),Color("d9dfea"),Color("687896"),Color("687896")]
	for i in range(times.size()-1):
		if minute <= times[i+1]: return colors[i].lerp(colors[i+1],clampf((minute-times[i])/(times[i+1]-times[i]),0,1))
	return colors[-1]
func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		path.clear()
		crossing_target=null
		harvest_target=-1
		greenhouse_target=false
		marker_time=0.0
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if farm == null or not farm.window_focused or farm.choosing_character or farm.dialogue_open or farm.confirming_sleep or farm.sleep_in_progress or farm.paused_by_player: return
	# Native touch and mouse events are handled once. Their emulated counterparts
	# can arrive after the stick releases and must not create a second walk target.
	if event.device==InputEvent.DEVICE_ID_EMULATION:return
	if farm.joystick.finger!=-1:return
	if event is InputEventScreenTouch and event.pressed and not event.canceled: tap(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed: tap(event.position)
func area_node():
	if farm.location == "shop": return farm.shops[farm.shop_name]
	if farm.inside_house: return farm.interior
	if farm.location == "town": return farm.town
	if farm.regions.has(farm.location): return farm.regions[farm.location]
	return farm
func area_origin() -> Vector2:
	if farm.location == "shop": return farm.SHOP_ORIGIN
	if farm.inside_house: return farm.ROOM_ORIGIN
	if farm.location == "town": return farm.TOWN_ORIGIN
	if farm.regions.has(farm.location): return farm.REGION_ORIGINS[farm.location]
	return Vector2.ZERO
func tap(screen: Vector2) -> void:
	var world: Vector2 = farm.get_canvas_transform().affine_inverse() * screen
	if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS:
		var board:Sprite2D=farm.town.visuals.station_board
		if board.get_rect().has_point(board.to_local(world)):
			if farm.interaction_action()=="station_notices":
				path.clear()
				farm.open_station_notices()
				get_viewport().set_input_as_handled()
				return
			world=farm.TOWN_ORIGIN+farm.town.G.project(farm.town.station_calendar+Vector2.DOWN*30)
		else:world=preload("res://DoorEntry.gd").tap_target(farm,world)
	var crop=preload("res://CropTarget.gd").tapped_ripe(farm,world)
	var greenhouse=farm.location=="shop" and farm.shop_name=="Greenhouse"
	if crop>=0:
		if greenhouse:
			var pos=preload("res://FarmBuildings.gd").greenhouse(farm)[crop].position
			world=farm.SHOP_ORIGIN+Vector2(pos[0],pos[1])
		else:world=farm.plots[crop].position
	plan(world)
	if crop>=0 and (not path.is_empty() or farm.player.position.distance_to(world)<=110):
		harvest_target=crop
		greenhouse_target=greenhouse
		try_harvest()
	get_viewport().set_input_as_handled()
func resume_crossing():
	if crossing_target==null or path.is_empty():crossing_target=null;return
	var target:Vector2=crossing_target
	plan(target)
func plan(world: Vector2, local_only:bool=false, approach_door:bool=true) -> void:
	harvest_target=-1
	stalled_time=0.0
	attempted_detour=false
	path.clear()
	var outdoors=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
	if outdoors and approach_door:
		for door in preload("res://DoorEntry.gd").doors(farm):
			if world.distance_to(door.point)>1:continue
			var delta:Vector2=farm.player.position-door.point
			if delta.dot(door.out)<45 or absf(delta.dot(door.out.orthogonal()))>44:
				for distance in [70,50,34,90,110,130]:
					var landing:Vector2=door.point+door.out*distance
					if not clear_position(landing) or not segment_clear(landing,door.point):continue
					plan(landing,local_only,false)
					if not path.is_empty():
						path.append(door.point)
						marker=door.point
						return
			break
	if outdoors:
		crossing_target=null
		if segment_clear(farm.player.position,world):
			path.append(world);marker=world;marker_time=1.0;queue_redraw();return
	var area = area_node()
	var origin := Vector2(-3200,-3100) if outdoors else area_origin()
	var dimensions: Vector2 = Vector2(7200,5150) if outdoors else (farm.WORLD if area == farm else area.SIZE)
	if outdoors and not local_only:
		var nearby=Rect2(farm.player.position,Vector2.ZERO).expand(world).grow(320).intersection(Rect2(origin,dimensions))
		origin=Vector2(floor(nearby.position.x/16)*16,floor(nearby.position.y/16)*16)
		dimensions=nearby.end-origin
	var local := world-origin
	var cell_size:=16 if outdoors else 32
	if not Rect2(Vector2.ZERO,dimensions).has_point(local): return
	var key: String = "joined-world"+str(origin)+str(dimensions)+str(farm.interior_progress.get("greenhouse",false)) if outdoors else farm.location+str(farm.inside_house)+farm.shop_name+str(dimensions)
	if not grids.has(key):
		if grids.size()>8:grids.clear()
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(Vector2i.ZERO,Vector2i(ceil(dimensions.x/cell_size),ceil(dimensions.y/cell_size)))
		grid.cell_size = Vector2(cell_size,cell_size)
		grid.offset = Vector2.ONE*cell_size/2.0
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for y in range(grid.region.size.y):
			for x in range(grid.region.size.x):
				var point := Vector2(x*cell_size+cell_size/2.0,y*cell_size+cell_size/2.0)
				var clear: bool = preload("res://OutdoorContinuity.gd").walkable(farm,point+origin) if outdoors else area.is_walkable(point)
				clear = clear and not blocked(point+origin)
				grid.set_point_solid(Vector2i(x,y),not clear)
		grids[key] = grid
	var grid: AStarGrid2D = grids[key]
	var start := nearest_cell(grid,Vector2i((farm.player.position-origin)/cell_size))
	var goal := nearest_cell(grid,Vector2i(local/cell_size))
	# A projected building corner can intersect an edge between two clear cells.
	# Reject that edge's destination cell and search again, rather than steering into it.
	for attempt in range(24):
		path.clear()
		var previous:Vector2=farm.player.position
		var rejected=false
		for point in grid.get_point_path(start,goal):
			var world_point:Vector2=point+origin
			if not segment_clear(previous,world_point):
				var cell=Vector2i(point/float(cell_size))
				if cell==start or cell==goal:path.clear();break
				grid.set_point_solid(cell,true);grids.erase(key);rejected=true;break
			path.append(world_point);previous=world_point
		if not rejected:break
		path.clear()
	if path.is_empty():
		if outdoors and not local_only:plan(world,true);return
		farm.say("That spot is blocked. Tap an open path.");return
	# Finish at the actual tapped doorway, not a nearby grid cell.
	if clear_position(world):
		var exact_clear=true
		var last:Vector2=path[-1]
		for i in range(1,17):
			var sample:Vector2=last.lerp(world,i/16.0)
			if not clear_position(sample):exact_clear=false;break
		if exact_clear:path.append(world)
	# Pull straight, body-clear lines through the grid so the player does not weave.
	var smooth:Array[Vector2]=[]
	var anchor:Vector2=farm.player.position
	var index=0
	while index<path.size():
		var furthest=index
		for next in range(index+1,path.size()):
			if not segment_clear(anchor,path[next]):break
			furthest=next
		smooth.append(path[furthest]);anchor=path[furthest];index=furthest+1
	path=smooth
	marker = path[-1]
	marker_time = 1.0
	queue_redraw()
func segment_clear(start:Vector2,finish:Vector2)->bool:
	var count=maxi(1,ceili(start.distance_to(finish)/4.0))
	for i in range(count+1):
		if not clear_position(start.lerp(finish,float(i)/count)):return false
	return true
func blocked(point: Vector2) -> bool:
	if farm.interior_progress.get("greenhouse",false) and greenhouse_wall.has_point(point):return true
	movement_query.transform=Transform2D(0,point)
	movement_query.collision_mask=21 if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS else farm.player.collision_mask
	return not farm.get_world_2d().direct_space_state.intersect_shape(movement_query,1).is_empty()

func nearest_cell(grid: AStarGrid2D, cell: Vector2i) -> Vector2i:
	cell.x = clampi(cell.x,0,grid.region.size.x-1)
	cell.y = clampi(cell.y,0,grid.region.size.y-1)
	if not grid.is_point_solid(cell): return cell
	var nearest := cell
	var distance := INF
	for radius in range(1,8):
		for y in range(maxi(0,cell.y-radius),mini(grid.region.size.y-1,cell.y+radius)+1):
			for x in range(maxi(0,cell.x-radius),mini(grid.region.size.x-1,cell.x+radius)+1):
				var candidate := Vector2i(x,y)
				if grid.is_point_solid(candidate): continue
				var candidate_distance := Vector2(candidate-cell).length_squared()
				if candidate_distance < distance:
					nearest=candidate
					distance=candidate_distance
		if distance < float(radius*radius): return nearest
	return nearest
func direction(manual: Vector2) -> Vector2:
	if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS:farm.player.collision_mask=21
	if manual.length() > 0.1: path.clear();harvest_target=-1;crossing_target=null; return manual
	while not path.is_empty() and farm.player.position.distance_to(path[0]) < 5.0: path.pop_front()
	return (path[0]-farm.player.position).normalized() if not path.is_empty() else Vector2.ZERO
func try_harvest():
	if harvest_target<0:return
	var i=harvest_target
	if greenhouse_target and farm.location=="shop" and farm.shop_name=="Greenhouse":
		var bed:Dictionary=preload("res://FarmBuildings.gd").greenhouse(farm)[i]
		var foot:Vector2=farm.SHOP_ORIGIN+Vector2(bed.position[0],bed.position[1])
		if bed.stage==3:
			if farm.player.position.distance_to(foot)<=105:
				harvest_target=-1
				path.clear()
				if farm.health<2:farm.say("Rest before working.")
				elif not farm.backpack_has_room():farm.say("Your backpack is full.")
				else:preload("res://FarmBuildings.gd").tend(farm,i,"harvest","")
				return
			if not path.is_empty():return
	elif not greenhouse_target and farm.location=="farm" and not farm.inside_house and farm.plots[i].stage==3:
		if farm.player.position.distance_to(farm.plots[i].position)<=110 and segment_clear(farm.player.position,farm.plots[i].position):
			harvest_target=-1
			path.clear()
			farm.work_plot(i,2)
			return
		if not path.is_empty():return
	harvest_target=-1

func check_progress(previous:Vector2,delta:float):
	if path.is_empty() or previous.distance_to(path[0])-farm.player.position.distance_to(path[0])>.01:
		stalled_time=0.0
		attempted_detour=false
		return
	stalled_time+=delta
	if stalled_time>=1.5:
		path.clear()
		crossing_target=null
		farm.say("The path is blocked.")
	elif stalled_time>=.35 and not attempted_detour:
		attempted_detour=true
		var start:Vector2=farm.player.position
		var goal:Vector2=path[0]
		var direction=start.direction_to(goal)
		# Step around a local obstruction and rejoin the same route beyond it.
		for offset in [44,-44,76,-76]:
			var side=start+direction.orthogonal()*offset
			var beyond=goal if start.distance_to(goal)<100 else start+direction*100
			if segment_clear(start,side) and segment_clear(side,beyond) and clear_position(beyond):
				if beyond!=goal:path.push_front(beyond)
				path.push_front(side)
				return
func nearest_pet():
	for pet in farm.town.pets:
		if pet.is_visible_in_tree() and pet.global_position.distance_to(farm.player.position) < 95: return pet
	return null
func pet_animal() -> void:
	var pet = nearest_pet()
	if pet == null: return
	pet.wait = 5.0
	pet.resting = false
	pet.facing = signf(farm.player.global_position.x-pet.global_position.x)
	pet.affection_time = 2.0
	pet.update_shiba()
	farm.player.velocity = Vector2.ZERO
	path.clear()
	farm.say("The cat leans into your hand and purrs." if pet.kind == "cat" else ("The Shiba wags its curled tail!" if pet.kind == "shiba" else "The dog wags its tail and enjoys a gentle pat."))
func _draw() -> void:
	if marker_time > 0:
		draw_arc(marker,18,0,TAU,24,Color(0.96,0.89,0.7,marker_time),3)

func clear_position(world: Vector2) -> bool:
	var area=area_node()
	if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS:
		return preload("res://OutdoorContinuity.gd").walkable(farm,world) and not blocked(world)
	return area.is_walkable(world-area_origin()) and not blocked(world)
func recover_player() -> bool:
	if clear_position(farm.player.position): return false
	var start: Vector2=farm.player.position
	for radius in range(12,385,12):
		for step in range(32):
			var candidate:=start+Vector2.from_angle(step*TAU/32)*radius
			if clear_position(candidate):
				farm.player.position=candidate
				farm.player.velocity=Vector2.ZERO
				path.clear()
				return true
	return false
func constrain_motion(previous: Vector2) -> void:
	if clear_position(farm.player.position): return
	var moved: Vector2=farm.player.position-previous
	farm.player.position=previous
	for motion in [Vector2(moved.x,0),Vector2(0,moved.y)]:
		var candidate: Vector2=farm.player.position+motion
		if clear_position(candidate) and not farm.player.test_move(farm.player.global_transform,motion):
			farm.player.position=candidate

func yield_residents(direction: Vector2, delta: float) -> void:
	if direction.length_squared()<0.1 or farm.dialogue_open or farm.festival_active: return
	var area=area_node()
	var origin:=area_origin()
	for npc in area.get_children():
		if npc.get_script()!=preload("res://Npc.gd") or not npc.visible or npc==farm.talking_npc: continue
		var separation:Vector2=npc.global_position-farm.player.position
		if separation.length()>92 or separation.dot(direction)<-15: continue
		for side in [direction.orthogonal(),-direction.orthogonal()]:
			var next:Vector2=npc.position+side.normalized()*minf(100*delta,18)
			if area.has_method("is_npc_walkable") and not area.is_npc_walkable(next): continue
			var occupied:=false
			for neighbor in area.get_children():
				if neighbor!=npc and neighbor.get_script()==preload("res://Npc.gd") and neighbor.visible:
					var distance:float=neighbor.position.distance_to(next)
					if distance<48 and distance<=neighbor.position.distance_to(npc.position): occupied=true
			if occupied: continue
			if clear_position(origin+next):
				npc.position=next
				npc.set_route([])
				break
