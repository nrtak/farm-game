extends Node2D
# Presentation projection only: physics, saved positions and quest destinations stay in world units.
const BASIS = Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
const OUTDOOR_RESIDENT_SCALE = .44
const OUTDOOR_FARMER_SCALE = .42
const INDOOR_RESIDENT_SCALE = .55
const INDOOR_FARMER_SCALE = .50
const WALK_ZOOM = 1.5
const TOWN_ZOOM = WALK_ZOOM
const INDOOR_BASIS = Transform2D(Vector2(.85,0),Vector2(0,.5),Vector2.ZERO)
func presentation_basis()->Transform2D:
	return INDOOR_BASIS if farm!=null and (farm.inside_house or farm.location=="shop") else BASIS
var farm
var gestures=preload("res://FarmerActions.gd").new()
var character_visibility=preload("res://world/overhead/CharacterVisibility.gd").new()
var layers: Array = []
var outdoor_layers: Array = []
var room_views:Dictionary={}
var current_room:Node2D
var actor_roots: Array = []
var redraw_clock := 0.0
var travel_pan := Vector2.ZERO
var travel_left := 0.0
var door_transition=preload("res://world/overhead/DoorTransition.gd").new()
func depth_origin()->Vector2:
	return Vector2.ZERO if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS else farm.polish.area_origin()
func depth(foot:Vector2)->int:
	return clampi(int((presentation_basis()*(foot-depth_origin())).y*.1)+1000,1,4000)
# All scenery checks use the same padded camera rectangle for this frame.
var art_bounds:Rect2
func near_area(origin:Vector2,size:Vector2)->bool:
	return art_bounds.intersects(Rect2(origin,size))
# Measure the whole joined map so the framing stays continuous at district seams.
func distance_outside_map(point:Vector2,limit:float)->float:
	var nearest=limit*limit
	for area in preload("res://OutdoorContinuity.gd").AREAS:
		var outline=preload("res://OutdoorContinuity.gd").footprint(farm,area)
		if not farm.outdoor_search_bounds[area].grow(limit).has_point(point):continue
		if Geometry2D.is_point_in_polygon(point,outline):return 0.0
		for i in range(outline.size()):
			var edge=Geometry2D.get_closest_point_to_segment(point,outline[i],outline[(i+1)%outline.size()])
			nearest=minf(nearest,point.distance_squared_to(edge))
	return sqrt(nearest)

func outdoor_frame_offset(visible_width:float)->float:
	# Leave a glimpse of the landscape beyond either edge on a wide phone.
	var reach=minf(visible_width*.38,630)
	var limit=minf(visible_width*.20,280)
	var side=Vector2.RIGHT*reach
	return distance_outside_map(farm.player.position-side,limit)-distance_outside_map(farm.player.position+side,limit)

func cancel_outdoor_pan():
	travel_left=0.0
	travel_pan=Vector2.ZERO
func begin_outdoor_pan(direction:Vector2):
	travel_pan=-direction.normalized()*95.0
	travel_left=.42
func setup(f):
	farm=f;process_priority=1000

	f.add_child(door_transition)
	var boundaries=preload("res://world/overhead/LandBoundaries.gd").new();boundaries.farm=f;f.add_child(boundaries)
	f.set_meta("angled_world",true)
	f.set_meta("overhead_review",true)
	var entrances=preload("res://world/overhead/Entrances.gd").new();entrances.farm=f;f.add_child(entrances)
	var backdrop=preload("res://world/angled/WorldBackdrop.gd").new();backdrop.farm=f;f.add_child(backdrop)
	var connections=preload("res://world/angled/ConnectionGround.gd").new();connections.farm=f;f.add_child(connections)
	var cove=preload("res://world/angled/TidepoolCove.gd").new();cove.farm=f;f.add_child(cove)
	add_layer(f,"farm",Vector2.ZERO)
	add_layer(f.interior,"home",f.ROOM_ORIGIN)
	add_layer(f.road,"road",f.ROAD_ORIGIN)
	for area in f.regions: add_layer(f.regions[area],area,f.REGION_ORIGINS[area])
	for room in f.shops: add_layer(f.shops[room],"room",f.shops[room].position)
	gestures.hide()
	gestures.z_index=1
	f.player.add_child(gestures)
	for layer in outdoor_layers:
		if layer.kind=="harbor":gestures.pier=layer
	register_entrances()
	share_border_buildings()
	actor_roots=[f,f.town]+f.regions.values()+f.shops.values()
	_process(0)
func register_entrances():
	var sprites=farm.town.visuals.building_sprites.duplicate()
	for layer in layers:
		if layer.kind not in preload("res://OutdoorContinuity.gd").AREAS:continue
		for sprite in layer.props:
			if sprite.has_meta("entrance"):sprites.append(sprite)
	for sprite in sprites:
		var foot:Vector2=sprite.get_parent().to_global(sprite.get_meta("entrance"))
		var art_name:String=sprite.get_meta("overhead_building","Greenhouse")
		var title:String=farm.town.G.ALIASES.get(art_name,art_name)
		var bounds:Rect2=preload("res://world/overhead/DoorwayMarker.gd").attach(sprite,title,farm.player,foot,preload("res://DoorEntry.gd").ENTRY_RADIUS)
		sprite.add_to_group(&"lit_buildings")
		# Leave the sill clear for the player's circular collision shape.
		var wall=bounds.grow_individual(-5,-4,-5,-(farm.PLAYER_RADIUS+3))
		if art_name=="Greenhouse":farm.polish.greenhouse_wall=wall.grow(farm.PLAYER_RADIUS)
		else:farm.obstacle(wall)

# A roof near a seam can reach pavement in the neighbouring map. Register
# those bounds once, using each map's own coordinates for its route checks.
func share_border_buildings():
	var continuity=preload("res://OutdoorContinuity.gd")
	var sources={}
	for area in continuity.AREAS:
		var host=continuity.node_for(farm,area)
		sources[area]=host.resident_buildings.duplicate()
	for area in continuity.AREAS:
		var host=continuity.node_for(farm,area)
		continuity.footprint(farm,area)
		var changed=false
		for other in sources:
			if other==area:continue
			var origin=continuity.origin_for(farm,other)
			for bounds:Rect2 in sources[other]:
				var world=Rect2(bounds.position+origin,bounds.size)
				if not farm.outdoor_search_bounds[area].intersects(world):continue
				host.resident_buildings.append(Rect2(host.to_local(world.position),world.size))
				changed=true
		if not changed:continue
		if host==farm.town:host.navigation.clear()
		for actor in host.get_children():
			if actor.get_script()==preload("res://Npc.gd") and not host.is_npc_walkable(actor.position):
				actor.position=host.safe_npc_point(actor.position)
				actor.set_route([])

func add_layer(host,kind:String,origin:Vector2):
	var layer=preload("res://world/angled/WorldScenery.gd").new()
	layer.farm=farm;layer.host=host;layer.kind=kind;layer.position=origin
	farm.add_child(layer);layers.append(layer)
	if kind in ["home","room"]:room_views[host]=layer
	else:outdoor_layers.append(layer)

func sync_room():
	var host=farm.interior if farm.inside_house else farm.shops.get(farm.shop_name) if farm.location=="shop" else null
	var next=room_views.get(host)
	if next==current_room:return
	if current_room!=null:current_room.close_view()
	current_room=next
	if current_room!=null:current_room.open_view()

func manual_direction(direction:Vector2)->Vector2:
	return (presentation_basis().affine_inverse()*direction).normalized()*minf(direction.length(),1.0) if direction.length()>0 else direction
func movement_velocity(direction:Vector2,speed:float)->Vector2:
	var strength=minf(direction.length(),1.0)
	if strength<=0.00001:return Vector2.ZERO
	# Normalize in the visible ground plane, not the skewed logical coordinate system.
	# .5 retains a calm regional pace while removing direction-dependent acceleration.
	var projected=presentation_basis()*direction.normalized()
	return direction.normalized()*(speed*.5*strength/projected.length())
# Follow the farmer in projected room coordinates. A continuous curve keeps
# short steps near the center steady and eases to a stop at either wall.
func indoor_focus(bounds:Rect2, half_frame:Vector2, feet:Vector2) -> Vector2:
	var center=bounds.get_center()
	var travel=(bounds.size*.5-half_frame).max(Vector2.ZERO)
	var progress=smoothstep(bounds.position.y+98.0,bounds.end.y-35.0,feet.y)
	var focus=Vector2(center.x,lerpf(center.y-travel.y,center.y+travel.y,progress))
	# Keep characters clear of the thumb controls at either end of an aisle.
	var offset=feet.x-center.x
	var reach=bounds.size.x*.5
	var pan=maxf(0.0,reach-half_frame.x*.48)
	# Keep screen motion monotonic, including in an expanded farmhouse.
	focus.x+=offset*pan/reach
	return focus

func _process(_delta):
	if farm==null or not is_instance_valid(farm.player):return
	var scene="inside:home" if farm.inside_house else ("inside:"+farm.shop_name if farm.location=="shop" else "outside")
	door_transition.observe(scene,not farm.choosing_character)
	sync_room()
	if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS:
		farm.outdoor_world.show()
	travel_left=maxf(0,travel_left-_delta)
	var basis=presentation_basis()
	var inverse=basis.affine_inverse()
	var screen_scale=clampf(farm.get_viewport_rect().size.y/603.0,.60,1.65)
	# One renderer owns the viewport for every area. Camera2D remains only as
	# compatibility storage for scripted festival zoom; it must never overwrite this transform.
	farm.camera.enabled=false
	var indoor=farm.inside_house or farm.location=="shop"
	var zoom=(.85 if farm.festival_active else WALK_ZOOM)*screen_scale
	if farm.location=="town":
		if not farm.festival_active:farm.camera.zoom=Vector2.ONE*TOWN_ZOOM
		zoom=farm.camera.zoom.x*screen_scale
	var camera_target:Vector2=farm.player.position
	if indoor:
		var floor_rect:Rect2=farm.interior.FLOOR if farm.inside_house else Rect2(110,170,880,620)
		var origin:Vector2=farm.ROOM_ORIGIN if farm.inside_house else farm.SHOP_ORIGIN
		# Include the wall and upright art above the floor when fitting the room.
		var room_bounds:Rect2=basis*floor_rect
		room_bounds=room_bounds.grow_individual(10,105,10,12)
		var viewport_size=farm.get_viewport_rect().size
		var fit=minf(viewport_size.x/room_bounds.size.x,viewport_size.y/room_bounds.size.y)
		# A shorter home should not magnify the player beyond the shop scale.
		zoom=minf(fit*1.16,viewport_size.y/368.0)
		var feet=basis*(farm.player.position-origin)
		var focus=indoor_focus(room_bounds,viewport_size/(2*zoom),feet)
		camera_target=origin+inverse*focus
		if is_instance_valid(farm.onsen_sequence):
			var visit=farm.onsen_sequence
			camera_target=camera_target.lerp(origin+visit.focus,visit.zoom_weight)
			var bath_zoom=minf(zoom*1.70,viewport_size.x/436.0)
			zoom=lerpf(zoom,bath_zoom,visit.zoom_weight)
	var view=basis.scaled(Vector2.ONE*zoom)
	if not indoor and farm.location in preload("res://OutdoorContinuity.gd").AREAS:
		camera_target.x+=outdoor_frame_offset(farm.get_viewport_rect().size.x/view.x.length())
	view.origin=farm.get_viewport_rect().size/2+(Vector2.ZERO if indoor else Vector2(0,65))-view*camera_target
	if travel_left>0:view.origin+=travel_pan*pow(travel_left/.42,2)
	farm.get_viewport().canvas_transform=view
	var camera_bounds:Rect2=view.affine_inverse()*Rect2(Vector2.ZERO,farm.get_viewport_rect().size)
	art_bounds=camera_bounds.grow(450)
	if farm.location=="town" and not farm.inside_house:farm.town.visuals.follow_player(farm.player.position-farm.TOWN_ORIGIN)
	if not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS:
		farm.town.visible=near_area(farm.TOWN_ORIGIN,farm.town.SIZE)
		for area in ["mountain","tea","harbor","historic"]:farm.regions[area].visible=near_area(farm.REGION_ORIGINS[area],farm.regions[area].SIZE)
	farm.town.visuals.area_art.set_loaded(farm.town.visible and not indoor)
	# Upright character artwork, independent of the projected ground plane.
	var frame:int=maxi(0,farm.walk_frame)%100
	var row:int=int(frame/4)
	var index=(3 if row==1 else row)*4+frame%4
	index=clampi(index,0,farm.side_offsets.size()-1)
	var actor_scale=INDOOR_FARMER_SCALE if indoor else OUTDOOR_FARMER_SCALE
	var offset:Vector2=farm.side_offsets[index]*farm.front_scale*actor_scale
	if farm.farmer.flip_h:offset.x*=-1
	farm.farmer.transform=inverse*Transform2D(0,Vector2.ONE*farm.front_scale*actor_scale,0,offset)
	farm.player.z_index=3000 if farm.sleep_in_progress else depth(farm.player.position)
	gestures.sync(farm,_delta,basis,indoor)
	if farm.item_moment.visible:
		var head_y=(basis*(farm.farmer.transform*farm.farmer.get_rect())).position.y
		var lift=Vector2(0,head_y-49-sin((.9-farm.pickup_time)*PI/.9)*5)
		farm.item_moment.transform=inverse*Transform2D(0,Vector2.ONE*.7,0,lift)
	redraw_clock+=_delta
	var occluders:Array=[]
	if current_room!=null:
		current_room.refresh_props()
		occluders.append_array(current_room.props)
		if redraw_clock>=.12:current_room.refresh_room()
	for layer in outdoor_layers:
		var was_visible:bool=layer.visible
		layer.visible=layer.active() and near_area(layer.position,Vector2(3000,2000) if layer.kind=="farm" else (layer.host.land_size() if layer.kind=="tea" else Vector2(1600,1200)))
		layer.update_art(camera_bounds)
		if not layer.visible:
			layer.greenhouse_art.set_loaded(false)
			if was_visible:preload("res://world/angled/TerrainFinish.gd").unload(layer)
		if layer.visible:
			layer.refresh_props()
			occluders.append_array(layer.props)
			if not was_visible or (layer.kind=="farm" and layer.field_count!=farm.plots.size()):
				layer.queue_redraw()
			if redraw_clock>=.12:
				if layer.harbor_effects!=null:layer.harbor_effects.queue_redraw()
				if layer.spring_steam!=null:layer.spring_steam.queue_redraw()
	if redraw_clock>=.12:redraw_clock=0
	var visible_actors:Array=[]
	for root in actor_roots:
		if not root.visible:continue
		for actor in root.get_children():
			var script=actor.get_script()
			if script!=preload("res://Npc.gd") and script!=preload("res://AmbientPet.gd"):continue
			visible_actors.append(actor)
			if script==preload("res://Npc.gd") and is_instance_valid(actor.label):
				var fade_name=not indoor and not farm.festival_active and farm.active_scene.is_empty() and actor!=farm.talking_npc and actor.label.text==actor.first_name
				var distance=actor.global_position.distance_to(farm.player.position)
				actor.label.self_modulate.a=1.0-smoothstep(140.0,300.0,distance) if fade_name else 1.0
				if is_instance_valid(farm.onsen_sequence):actor.label.self_modulate.a*=1.0-farm.onsen_sequence.zoom_weight
			var size=.57 if script==preload("res://AmbientPet.gd") else (INDOOR_RESIDENT_SCALE if indoor else OUTDOOR_RESIDENT_SCALE)
			actor.set_meta("ground_projection",basis)
			actor.transform=Transform2D(inverse.x*size,inverse.y*size,actor.position)
			actor.z_as_relative=false;actor.z_index=depth(actor.global_position)

	if farm.has_node("FarmDog"):
		var dog=farm.get_node("FarmDog")
		var pet_size=dog.art_scale(dog.adult(farm))
		dog.pet.transform=Transform2D(inverse.x*pet_size,inverse.y*pet_size,dog.pet.position)
		dog.pet.z_as_relative=false;dog.pet.z_index=depth(dog.pet.position)
		if dog.visible:visible_actors.append(dog.pet)

	if farm.town.is_visible_in_tree():
		for child in farm.town.visuals.get_children():
			if child is Sprite2D:occluders.append(child)
	character_visibility.update(farm,visible_actors,occluders)
