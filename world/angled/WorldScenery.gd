extends Node2D
# Ground uses logical map coordinates; upright props cancel only the ground projection.
var B = Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
const Layout = preload("res://ApprovedMapLayout.gd")
const Roads = preload("res://WideRoads.gd")
var farm
var host
var kind: String
var greenhouse_art=preload("res://world/overhead/AreaArt.gd").new()
var area_art=preload("res://world/overhead/AreaArt.gd").new()
# Isolated landmarks should not keep a whole sheet resident across a map seam.
var landmark_art:Dictionary={}
var room_surface:Texture2D
var grass_texture: Texture2D
var props: Array = []
var built_level := -1
var crop_nodes:=0
var greenhouse_visual:Sprite2D
var road_polygons:Array=[]
var merged_roads:Array=[]
var field_shapes:Array=[]
var field_count:=-1
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index=-1000
	if kind in ["home","room"]:
		B=preload("res://world/angled/WorldPerspective.gd").INDOOR_BASIS
		hide()
		return
	if kind in ["waterfall","road"]:grass_texture=load("res://world/town/grass.png")
	var seasonal=ShaderMaterial.new();seasonal.shader=load("res://SeasonScenery.gdshader");material=seasonal
	farm.season_scenery.materials.append(seasonal);seasonal.set_shader_parameter("season",float(int((farm.day-1)/28)%4))
	build_props()
	build_yards()
	build_verge_gardens()
	build_horizon()
	build_direction_signs()
	if kind=="harbor":
		harbor_effects=Node2D.new()
		harbor_effects.use_parent_material=true
		add_child(harbor_effects)
		harbor_effects.draw.connect(draw_harbor_effects)
		for i in range(80):
			var wave=Vector2(180+posmod(i*137,1400),680+posmod(i*83,560))
			if Geometry2D.is_point_in_polygon(wave,host.land_outline) or host.pier_area.grow(25).has_point(wave):continue
			waves.append(Vector3(wave.x,wave.y,i))
	if kind=="mountain":
		var bath=preload("res://world/angled/CedarBath.gd").new()
		bath.name="CedarBath"
		bath.position=bath.CENTER
		bath.z_as_relative=false
		bath.z_index=clampi(1000+int((B*(position+bath.CENTER+Vector2(0,110))).y*.1),1,4000)
		add_child(bath)
		spring_steam=bath.steam
		var study=preload("res://world/overhead/PaintedHighlands.gd").new();study.farm=farm;add_child(study)
		for p in [Vector2(243,242),Vector2(282,304),Vector2(402,339)]:painted_prop(4,p,48+fposmod(p.x,14))
		for p in [Vector2(243,276),Vector2(353,332),Vector2(258,642),Vector2(169,475),Vector2(1235,510),Vector2(1305,765)]:painted_prop(2,p,35+fposmod(p.x,15))
	for child in get_children():
		if child is Sprite2D and child.material==null:child.use_parent_material=true
# Only the steam needs new draw commands as it rises above the hot spring.
var spring_steam:Node2D
func active() -> bool:
	if kind=="home": return farm.inside_house
	if kind=="room": return farm.location=="shop" and host==farm.shops.get(farm.shop_name)
	if preload("res://OutdoorContinuity.gd").connected(farm.location,kind):return not farm.inside_house
	return farm.location==kind and not farm.inside_house
func landmark(sprite:Sprite2D,source_size:Vector2):
	var art=preload("res://world/overhead/AreaArt.gd").new()
	# Non-centered sprites use the top-left origin even while their art is unloaded.
	var bounds:Rect2=sprite.transform*Rect2(Vector2.ZERO,source_size)
	landmark_art[art]=Rect2(position+bounds.position,bounds.size)
	return art

func update_art(view:Rect2):
	area_art.set_loaded(visible)
	for art in landmark_art:
		# Preload before the edge and release farther away to avoid churn on reversals.
		var margin=165 if art.loaded else 110
		art.set_loaded(visible and view.grow(margin).intersects(landmark_art[art]))

func tree_prop(foot:Vector2,width:float):
	if not tree_clear(foot):return null
	return painted_prop(0,foot,width)

func shed_prop(index:int,foot:Vector2,width:float):
	var s=Sprite2D.new()
	# Keep the original hand-painted sheet margins and shed footprint.
	var rect=Rect2(362*(index%4),350 if index==5 else 0,362,340 if index==5 else 350)
	s.texture=area_art.region("res://world/angled/landmarks.png",rect.grow(-4))
	s.use_parent_material=true
	s.centered=false
	var ratio=width/rect.size.x
	s.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*foot-Vector2(width*.5,rect.size.y*ratio*.91))
	s.z_as_relative=false;s.z_index=1000+int((B*(foot+position)).y*.1)
	add_child(s);props.append(s)
	return s

func tree_clear(foot:Vector2)->bool:
	if kind=="farm" and (foot.y<300 or foot.y>1750):return false
	if kind=="mountain" and foot.distance_to(Vector2(1600,900))<260:return false
	if kind=="tea" and foot.distance_to(Vector2(0,675))<240:return false
	var world=foot+position
	if Rect2(-1850,-800,3560,950).has_point(world-farm.REGION_ORIGINS.mountain):return false
	if Rect2(-70,-660,1880,1020).has_point(world-farm.REGION_ORIGINS.tea):return false
	var g=preload("res://world/town/TownDisplayGeometry.gd")
	if kind=="farm" and g.WORLD.grow(90).has_point(g.unproject(world-farm.TOWN_ORIGIN)):return false
	for region in ["mountain","tea","historic"]:
		var local=world-farm.REGION_ORIGINS[region]
		var spec=Layout.spec(region)
		var water_shapes=spec.get("water_polygons",[]).duplicate()
		if spec.has("pond"):water_shapes.append(spec.pond)
		for points in water_shapes:
			var polygon=PackedVector2Array()
			for p in points:polygon.append(Vector2(p[0],p[1]))
			if Geometry2D.is_point_in_polygon(local,polygon):return false
			for i in range(polygon.size()):
				if local.distance_to(Geometry2D.get_closest_point_to_segment(local,polygon[i],polygon[(i+1)%polygon.size()]))<70:return false
	for route in Roads.ROUTES.get(kind,[]):
		if foot.distance_to(Geometry2D.get_closest_point_to_segment(foot,route[0],route[1]))<135:return false
	return true
func yard_or_boat(label:String,region:Rect2,foot:Vector2,width:float):
	var sprite=Sprite2D.new()
	sprite.name=label
	area_art.bind(sprite,"res://world/overhead/farm-and-harbor.png")
	sprite.region_enabled=true
	sprite.region_filter_clip_enabled=true
	sprite.region_rect=region
	sprite.centered=false
	var ratio=width/region.size.x
	sprite.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*foot-Vector2(width*.5,region.size.y*ratio))
	sprite.z_as_relative=false
	sprite.z_index=clampi(int((B*(foot+position)).y*.1)+1000,1,4000)
	add_child(sprite)
	props.append(sprite)

func refresh_props():
	if greenhouse_visual!=null:
		greenhouse_visual.visible=bool(farm.interior_progress.get("greenhouse",false))
		greenhouse_art.set_loaded(greenhouse_visual.visible)
	if kind=="farm":
		while crop_nodes<farm.plots.size():
			var plant=preload("res://world/angled/CropPlant.gd").new();plant.farm=farm;plant.index=crop_nodes;add_child(plant);crop_nodes+=1
	if kind=="home" and built_level!=host.home_level:
		for p in props:p.queue_free()
		props.clear();build_props();queue_redraw()
	if kind=="room" and host.kind=="Mine":
		for i in range(mini(props.size(),host.depleted.size())):
			props[i].visible=not host.depleted[i]
	elif kind=="tea":
		for s in tea_plants:
			var picked:bool=farm.tea_picked_days[s.get_meta("tea_index")]>=farm.day
			s.self_modulate=Color("91a878") if picked else Color.WHITE

var tea_plants:Array[Sprite2D]=[]
func tea_plant(foot:Vector2,width:float,index:int):
	var plant=painted_prop(3,foot,width)
	plant.set_meta("tea_index",index)
	tea_plants.append(plant)

func home_prop(index:int,foot:Vector2,width:float):
	return fresh_prop("interior-special",index,foot,width)
func build_props():
	if kind=="farm":
		var ranch_sign=preload("res://world/angled/DirectionSign.gd").new()
		var sign_foot=Vector2(1320,160)
		ranch_sign.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*1.02,0,B*sign_foot)
		ranch_sign.z_as_relative=false;ranch_sign.z_index=1000+int((B*sign_foot).y*.1)
		add_child(ranch_sign)
		yard_or_boat("ShippingStation",Rect2(22,670,580,580),farm.Yard.SHIPPING_FOOT,158)
		yard_or_boat("FarmWell",Rect2(718,646,467,588),farm.Yard.WELL_FOOT,123)
		single_door_house()
		for i in range(farm.plots.size()):
			var plant=preload("res://world/angled/CropPlant.gd").new();plant.farm=farm;plant.index=i;add_child(plant);crop_nodes+=1
		overhead_building("Barn",farm.BARN_DOOR,190,132)
		# Low wildflowers along the rails leave both entrances and the grazing lane open.
		var pasture=preload("res://AnimalPasture.gd").BOUNDS
		for offset in [Vector2(52,82),Vector2(500,64),Vector2(36,357),Vector2(503,610),Vector2(481,645),Vector2(60,978),Vector2(495,1000)]:
			painted_prop(2,pasture.position+offset,36)

		greenhouse_visual=preload("res://world/painted/PaintedArt.gd").create("world-greenhouse",0,farm.FarmBuildings.GREENHOUSE_DOOR,B,Vector2.ZERO,250,false,greenhouse_art)
		greenhouse_visual.set_meta("entrance",farm.FarmBuildings.GREENHOUSE_DOOR);add_child(greenhouse_visual);props.append(greenhouse_visual)
		farm.resident_greenhouse_bounds=preload("res://world/overhead/BuildingArt.gd").resident_bounds(greenhouse_visual,farm)
		# Small, broken stands leave views across the water between the crowns.
		for foot in [Vector2(160,2130),Vector2(318,2170),Vector2(725,2140),Vector2(890,2180),Vector2(1350,2074),Vector2(1910,2100),Vector2(2090,2150),Vector2(2670,2160)]:
			tree_prop(foot,105+fmod(foot.x,32))
		for foot in [Vector2(490,2030),Vector2(1160,2034),Vector2(1412,2010),Vector2(1770,2000),Vector2(2250,2010),Vector2(2800,2020)]:
			painted_prop(4,foot,44)
			painted_prop(2,foot+Vector2(35,10),29)
		# The east windbreak shelters the field. The western edge meets the wooded bank.
		for y in range(390,1760,165):
			tree_prop(Vector2(farm.FARM_BOUNDS.end.x+18,y),110)
	elif kind in ["tea","harbor","mountain","historic"]:
		var indices={"Tea Farmhouse":3,"Tea Processing Shed":2,"Fishing Shop":4,"Harbor Homes":5,"Onsen Resort":6,"Mountain Lodge":7,"Mountain Carpentry":7,"Mine":9,"Shrine Residence":8}
		for title in Layout.doors(kind):
			var width=(155.0 if title=="Mountain Lodge" else 180.0) if kind=="mountain" else 205.0
			# Keep the courtyard between the two harbor storefronts open to the headland.
			if kind=="harbor":width=150.0
			var building=overhead_building(title,Layout.doors(kind)[title],width,width*.74)
			host.resident_buildings.append(preload("res://world/overhead/BuildingArt.gd").resident_bounds(building,host))

		# Secondary sheds are solid too: give every blocked footprint a visible structure.
		var doors=Layout.doors(kind).values()
		var all_buildings=Layout.buildings(kind)
		for i in range(doors.size(),all_buildings.size()):
			var r:Rect2=all_buildings[i]
			var shed=shed_prop(5 if kind=="harbor" else 2,Vector2(r.get_center().x,r.end.y),120)
			shed.set_meta("resident_shed",true)
			host.resident_buildings.append(preload("res://world/overhead/BuildingArt.gd").resident_bounds(shed,host))
		for npc in host.npcs:
			npc.position=host.safe_npc_point(npc.position)
		if kind=="harbor":
			for p in [Vector2(512,75),Vector2(1225,65)]:coastal_prop(3,p,85)
			coastal_prop(4,Vector2(1210,800),115)
			# Opposite berths leave the whole center of the timber pier walkable.
			yard_or_boat("FishingBoat",Rect2(130,4,365,622),Vector2(189,489),75)
			yard_or_boat("Rowboat",Rect2(776,73,330,550),Vector2(220,838),60)
			coastal_prop(6,Vector2(540,800),42)
			coastal_prop(6,Vector2(657,965),42)
			coastal_prop(7,Vector2(1285,165),80)
		if kind=="historic":
			var shrine_door:Vector2=Layout.doors(kind)["Shrine Residence"]
			var foot=shrine_door+Vector2(-205,88)
			var gate=Sprite2D.new()
			gate.name="ShrineGate"
			gate.texture=preload("res://ShrineFalls.gd").gate_texture()
			gate.centered=false
			var ratio=92.0/gate.texture.get_width()
			gate.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*foot-Vector2(46,gate.texture.get_height()*ratio*.96))
			gate.use_parent_material=true
			gate.z_as_relative=false;gate.z_index=1000+int((B*(position+foot)).y*.1)
			add_child(gate)
			wide_waterfall(Vector2(850,390),355)
			for y in range(90,1200,145):
				for x in range(90,1600,145):
					var point=Vector2(x,y)
					if x<210 or Rect2(400,0,1200,600).has_point(point) or (point.y>900 and absf(point.x-1440)<300):continue
					if Geometry2D.is_point_in_polygon(point,host.walk_outline):continue
					var beside_path=false
					for i in range(host.walk_outline.size()):
						if point.distance_to(Geometry2D.get_closest_point_to_segment(point,host.walk_outline[i],host.walk_outline[(i+1)%host.walk_outline.size()]))<65:beside_path=true
					if not beside_path and horizon_clear(point) and not Rect2(1200,0,400,480).has_point(point):tree_prop(point,130)
		if kind=="tea":
			for point in [Vector2(600,1310),Vector2(1090,1400),Vector2(370,1545)]:painted_prop(2,point,40)
			for i in range(farm.NORTH_TEA_START):tea_plant(farm.TEA_SPOTS[i],78,i)
			build_north_tea_field()
	elif kind=="waterfall":
		wide_waterfall(Vector2(800,455),470)
		for y in range(200,1300,140):
			for x in [-120,30,170,1400,1550,1710]:tree_prop(Vector2(x,y),130)
	elif kind=="road":
		for y in range(150,850,150):
			for x in [-70,1070]:tree_prop(Vector2(x,y),120)
	elif kind in ["home","room"]:
		if kind=="room" and host.kind=="Greenhouse":
			var buildings=preload("res://FarmBuildings.gd")
			fresh_prop("interior-overhead-special-east",4,buildings.CISTERN_BODY.get_center()+Vector2(0,buildings.CISTERN_BODY.size.y*.5),47)
			set_meta("water_source",buildings.CISTERN)
		if kind=="room" and host.kind=="School":fresh_prop("interior-special",12,Vector2(550,225),110)
		var solid_list: Array=[]
		var choices: Array=[]
		if kind=="home":
			solid_list.assign(host.SOLIDS);solid_list.append_array(preload("res://HomeExpansion.gd").solids(host.home_level))
			choices=[0,3,2,4,1];built_level=host.home_level
			home_prop(0,Vector2(host.BED.get_center().x,host.BED.end.y),145)
			home_prop(1,Vector2(host.TABLE.get_center().x,host.TABLE.end.y),125)
			fresh_prop("interior-overhead-utilities",1,Vector2(570,265),95).set_meta("interaction","calendar")
			fresh_prop("interior-overhead-utilities",0,Vector2(185,285),75).set_meta("interaction","weather_tv")
			home_prop(4,Vector2(host.CHEST.get_center().x,host.CHEST.end.y),85)
		else:
			solid_list.assign(host.solids)
			if host.kind=="Greenhouse":
				for i in range(preload("res://FarmBuildings.gd").greenhouse(farm).size()):
					var plant=preload("res://world/angled/CropPlant.gd").new();plant.farm=farm;plant.index=i;plant.greenhouse=true;add_child(plant)
			choices={"General Store":[2,5,5,1],"Blacksmith":[6,7,6],"Carpentry":[6,6,1],"Mountain Carpentry":[6,6,1],"Clinic":[9,8,8],"Veterinarian":[8,1,9],"Ranch":[12,12,2],"Barn":[12],"Mine":[14],"Archive":[1],"Shrine Residence":[13,1,3],"Tea Processing Shed":[11],"Tea Farmhouse":[11,3,1],"Café":[2,3,4],"Restaurant":[3,3,4],"Police Box":[9,1],"Fire Station":[10,9],"Town Hall":[9,1],"Greenhouse":[5,15],"Upper Floor":[0,1,3],"School":[1,1,9,9,9,9],"Inn":[2,1,0,3,3]}.get(host.kind,[2,0,3,1])
			var specific={"Shrine Residence":[13,13,15,3],"Mountain Lodge":[2,4,0,3],"Tea Farmhouse":[3,11,3,15],"Harbor Homes":[3,0,4,15],"Fishing Shop":[2,6,6,6],"Hiro Cabin":[6,0,4,3],"Onsen Resort":[2,15,3,15],"Carpentry":[6,6,6,6],"Mountain Carpentry":[6,6,6,6],"Fire Station":[9,10,10,10]}
			if specific.has(host.kind):choices=specific[host.kind]
		for i in range(solid_list.size()):
			if kind=="home" and i<5:continue
			var r: Rect2=solid_list[i]
			var foot=Vector2(r.get_center().x,r.end.y)
			if kind=="room" and host.kind=="Onsen Resort":
				if r==preload("res://FarmBuildings.gd").ONSEN_GARDEN:
					add_child(preload("res://world/angled/OnsenGarden.gd").new())
				else:
					fresh_prop("interior-north",2,foot,120)
				continue
			if kind=="room" and host.kind=="Mine":
				var ore=fresh_prop("coastal-painted",3,foot,64)
				ore.modulate=Color("e4ac87") if i%2==0 else Color("b2c9cd")
				continue
			if kind=="room" and i>0 and host.kind in ["Blacksmith","Carpentry","Mountain Carpentry"]:
				var first=0 if host.kind=="Blacksmith" else 2
				fresh_prop("workshop-machines",first+i-1,foot,r.size.x*.49)
				continue
			if kind=="room" and host.kind=="Tea Farmhouse" and i>0:
				if i==1:fresh_prop("interior-special",15,foot,105)
				else:fresh_prop("interior-east",3,foot,100,true)
				continue
			if kind=="room" and host.kind=="Greenhouse":continue # Cistern has its own painted fixture above.
			var width=clampf((r.size.x*.46+r.size.y*.28),55,150)
			if kind=="home":
				var expansion=preload("res://HomeExpansion.gd")
				var role={host.READING_CHAIR:["interior-special",3],host.LINEN_CABINET:["interior-special",5],expansion.STORAGE:["interior-special",4],expansion.LINEN:["interior-special",5],expansion.PANTRY:["interior-north",5],expansion.STOVE:["interior-special",2]}
				if role.has(r):fresh_prop(role[r][0],role[r][1],foot,width);continue
			if kind=="room" and host.kind in ["Café","Restaurant"] and i>=3:
				fresh_prop("interior-special",1,foot,132)
				continue
			if kind=="room" and r.get_center().x<360:
				var west_count=0
				for other in solid_list:
					if other.get_center().x<360:west_count+=1
				width=minf(width,140.0 if west_count<3 else 78.0)
			if kind=="room":
				if foot.x>360 and foot.x<750 and r.position.y<300:
					var centerpiece=preload("res://RoomFurnishings.gd").CENTERPIECES.get(host.kind,[])
					if not centerpiece.is_empty():
						fresh_prop(centerpiece[0],centerpiece[1],foot,width)
						continue
				var feature=-1
				if host.kind=="Ranch" and (foot.x<360 or foot.x>750):feature=1 if foot.x<360 else 3
				if host.kind=="Fire Station" and foot.x<360 and r.size.y>=300:feature=0
				if host.kind=="Archive" and foot.x>360 and foot.x<750:feature=2
				if feature>=0:
					fresh_prop("interior-landmarks",feature,foot,r.size.x*.73,foot.x>750)
					continue
				if preload("res://ShopInterior.gd").SALES.has(host.kind) and foot.x>360 and foot.x<750 and r.position.y<300:
					var till:Array=host.counter_art()
					fresh_prop(till[0],till[1],foot,width)
					continue
			if kind=="room" and (foot.x<360 or foot.x>750):
				var displays=preload("res://RoomFurnishings.gd").WALL_DISPLAYS
				if displays.has(host.kind):
					var roles:Array=displays[host.kind]
					var item:Array=preload("res://RoomFurnishings.gd").ITEMS[roles[i%roles.size()]]
					var east=foot.x>750
					fresh_prop("interior-east" if east and item[0]=="interior-north" else item[0],item[1],foot,width,east)
					continue
			if kind=="room" and foot.x>360 and foot.x<750 and r.position.y<300:
				if host.kind=="Fire Station":fresh_prop("interior-special",9,foot,width);continue
			if kind=="room" and foot.x>750 and not (host.kind=="School" and i>=2):
				if host.kind=="Police Box" and r.position.y>500:
					fresh_prop("interior-special",5,foot,width,true);continue
				var east_index=choices[i%choices.size()]
				if host.kind=="Barn":east_index=12
				east_prop(east_index,foot,70 if host.kind=="Barn" else minf(width,112))
				continue
			if kind=="room" and host.kind in ["Police Box","Fire Station","Town Hall"]:
				var items={"Police Box":[0,1,4,2,5],"Fire Station":[4,3,3,2,5],"Town Hall":[4,5,4,2,5]}
				service_prop(items[host.kind][i%5],foot,width)
			elif kind=="room" and host.kind=="Barn":
				var stall=fresh_prop("interior-special",4,foot,100) if i==0 else fresh_prop("interior-north",12,foot,78)
				if i>0:stall.flip_h=false
			elif kind=="room" and host.kind=="Fishing Shop" and i>0:
				fresh_prop("interior-special",14,foot,width,foot.x>750)
			elif kind=="room" and host.kind=="School" and i>=2:school_desk(foot)
			else:
				var choice=choices[i%choices.size()]
				if choice==15:fresh_prop("interior-special",5,foot,width)
				elif kind=="room" and host.kind in ["Clinic","Veterinarian"] and choice==9:fresh_prop("interior-special",10,foot,width)
				else:fresh_prop("interior-north",choice,foot,width)
		if kind=="room":
			for rect:Rect2 in host.furnishings:
				var item:Array=host.furnishings[rect]
				var east=rect.get_center().x>750
				var sheet="interior-east" if east and item[0]=="interior-north" else str(item[0])
				fresh_prop(sheet,item[1],Vector2(rect.get_center().x,rect.end.y),rect.size.x*.81,east)
func build_north_tea_field():
	# Shaped rows follow the hillside, interrupted by two cross-aisles to the work yard.
	for tier in range(3):
		for plot in range(3):
			tea_soil(Vector2(264+plot*530+tier*12,-262+tier*95-plot*9),225)
			for bush in range(3):
				var foot=Vector2(125+plot*530+bush*139+tier*12,-265+tier*95-plot*9+absf(bush-1)*6)
				painted_prop(3,foot,75+2*sin(plot+bush))
	for row in range(farm.NORTH_TEA_START,farm.TEA_SPOTS.size()):
		var landing:Vector2=farm.TEA_SPOTS[row]
		var foot=landing-Vector2(0,44)
		tea_soil(foot,173)
		for dx in [-77,77]:
			tea_plant(foot+Vector2(dx,0),84,row)
		var bed=Rect2(foot-Vector2(147,25),Vector2(294,29))
		host.solids.append(bed)
		host.obstacle(bed)
	var table_foot=Vector2(984,261)
	var table=Sprite2D.new()
	var crop=Rect2(627,0,627,627)
	var width=167.0
	var ratio=width/crop.size.x
	table.centered=false
	table.scale=Vector2.ONE*ratio
	table.position=table_foot-Vector2(width*.5,crop.size.y*ratio*.97)
	table.texture=landmark(table,crop.size).region("res://world/angled/tea-production-v1.png",crop)
	table.z_as_relative=false
	table.z_index=1000+int((B*(table_foot+position)).y*.1)
	add_child(table)
	var legs=Rect2(table_foot-Vector2(64,53),Vector2(128,55))
	host.solids.append(legs)
	host.obstacle(legs)

func tea_soil(center:Vector2,half_width:float):
	# A softly feathered bed of worked earth extends just beyond the trimmed leaves.
	var bed=Polygon2D.new()
	var vertices=PackedVector2Array([Vector2(0,-9)])
	var shades=PackedColorArray([Color(.65,.42,.25,.85)])
	var faces:Array[PackedInt32Array]=[]
	for ring in [0.78,1.0]:
		for i in range(16):
			var angle=TAU*i/16.0
			var x=cos(angle)
			var y=sin(angle)
			var tip=Vector2(signf(x)*pow(absf(x),.55)*half_width,y*(33+3*sin(i*2.0))) * ring
			vertices.append(tip-Vector2(0,8))
			shades.append(Color(.70,.49,.31,.70 if ring<1.0 else 0.0))
	for i in range(16):
		var a=1+i
		var b=1+(i+1)%16
		faces.append(PackedInt32Array([0,a,b]))
		faces.append(PackedInt32Array([a,a+16,b+16,b]))
	bed.polygon=vertices
	bed.polygons=faces
	bed.vertex_colors=shades
	bed.position=center
	bed.z_as_relative=false
	bed.z_index=-805
	add_child(bed)

func wide_waterfall(foot:Vector2,width:float):
	var sprite=Sprite2D.new();sprite.centered=false
	var source=Vector2(1774,887)
	var ratio=width/source.x
	sprite.region_rect=Rect2(Vector2.ZERO,source)
	sprite.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*foot-Vector2(width*.5,source.y*ratio*.90))
	landmark(sprite,source).bind(sprite,"res://world/angled/wide-waterfall-v1.png")
	sprite.z_as_relative=false;sprite.z_index=1000+int((B*(foot+position)).y*.1);add_child(sprite);props.append(sprite)
func school_desk(foot:Vector2):
	return fresh_prop("interior-special",11,foot,59)
func build_yards():
	# The regional building paintings already include pots, lights and shop details.
	if kind=="tea":
		# Frame the eastern field with two short rows and an open central aisle.
		for x in [1180,1330,1480]:
			for y in [845,1080]:painted_prop(3,Vector2(x,y),62)
	if kind=="farm":
		coastal_prop(2,Vector2(2530,260),48)
	if kind=="historic":
		for point in [Vector2(388,842),Vector2(461,852),Vector2(1570,580)]:painted_prop(2,point,32)
func build_horizon():
	# Continue the scenery past the navigation bounds; never put new solids in a road.
	if kind not in ["tea","mountain","historic","waterfall","harbor"]:return
	for y in [-380,-230,-80,1280,1430]:
		for x in range(-260,1900,150):
			if not horizon_clear(Vector2(x,y)):continue
			if kind=="harbor" and (y!=-380 or x<250):continue
			if y>1200:continue
			if kind=="historic" and (x<220 or (y>1200 and x>1300)):continue
			tree_prop(Vector2(x,y),120+posmod(x,31))
	if kind=="tea":
		var hills=Sprite2D.new();hills.centered=false
		var width=850.0;var scale=width/1536.0;var foot=Vector2(2500,860)
		hills.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*scale,0,B*foot-Vector2(width*.5,1024.0*scale*.93))
		landmark(hills,Vector2(1536,1024)).bind(hills,"res://world/angled/tea-hills-v2.png")
		hills.z_as_relative=false;hills.z_index=-950;add_child(hills)
		# Hide the cut edge of the distant valley beyond the walkable tea slope.
		for ridge in [Vector2(1658,268),Vector2(1725,187),Vector2(1810,112),Vector2(1910,72),Vector2(2010,25)]:
			if ridge.x>host.tea_east_edge(ridge.y) and horizon_clear(ridge):
				painted_prop(0,ridge,121+9*sin(ridge.x))
				painted_prop(3,ridge+Vector2(8,20),80)
				painted_prop(4,ridge+Vector2(-29,28),43)
		for y in range(130,int(host.land_size().y)+1,160):
			var edge_foot=Vector2(host.tea_east_edge(y)+48+15*sin(y*.02),y)
			if horizon_clear(edge_foot):tree_prop(edge_foot,120+10*cos(y*.03))
	elif kind=="mountain":
		for y in range(140,1180,170):
			var foot=Vector2(-180,y)
			if absf(y-900)>=180 and horizon_clear(foot):tree_prop(foot,145)
func garden_clear(point:Vector2)->bool:
	if kind not in ["mountain","tea","historic"]:return false
	if not tree_clear(point) or not host.is_walkable(point):return false
	for building:Rect2 in Layout.buildings(kind):
		if building.grow(130).has_point(point):return false
	# Keep the full painted cluster away from the road, including the join lanes.
	for route in Roads.ROUTES.get(kind,[]):
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point,route[0],route[1]))<190:return false
	return true
func build_verge_gardens():
	var sites={"mountain":[Vector2(320,180),Vector2(1120,220),Vector2(1250,1130)],"tea":[Vector2(280,920),Vector2(640,1000),Vector2(1450,420)],"historic":[Vector2(300,940),Vector2(1010,1060),Vector2(1160,280)]}
	for center in sites.get(kind,[]):
		for offset in [Vector2(-38,8),Vector2(20,-16),Vector2(55,18)]:
			var foot=center+offset
			if not garden_clear(foot):continue
			var flower=painted_prop(2 if offset.x<30 else 4,foot,28 if offset.x<30 else 35)
			flower.set_meta("verge_garden",foot)
func horizon_clear(point:Vector2)->bool:
	var world=point+position
	if kind!="farm" and Rect2(Vector2.ZERO,Vector2(3000,2000)).grow(120).has_point(world):return false
	if kind!="town" and Rect2(farm.TOWN_ORIGIN,farm.town.SIZE).grow(120).has_point(world):return false
	for area in ["tea","mountain","historic","harbor"]:
		if area!=kind and Rect2(farm.REGION_ORIGINS[area],farm.regions[area].land_size()).grow(120).has_point(world):return false
	return true
func road(a: Vector2,b: Vector2,width: float=115):
	var direction=(b-a).normalized()
	if direction==Vector2.ZERO:return
	var side=direction.orthogonal()
	# Merge simple corridors first, then round the complete junction silhouette.
	# Fine shoulder noise made every straight road look saw-toothed at phone scale.
	var shoulder=side*(width*.5+8)
	var outline=PackedVector2Array([a+shoulder,b+shoulder,b-shoulder,a-shoulder])
	road_polygons.append(outline)
func flush_roads():
	if kind in ["farm","mountain","tea","historic"]:return
	if merged_roads.is_empty():
		for polygon in road_polygons:
			var current=polygon
			var changed=true
			while changed:
				changed=false
				for i in range(merged_roads.size()):
					var union=Geometry2D.merge_polygons(current,merged_roads[i])
					if union.size()==1:
						current=union[0];merged_roads.remove_at(i);changed=true;break
			merged_roads.append(current)
	for polygon in merged_roads:
		var smooth=preload("res://world/angled/TerrainFinish.gd").rounded(polygon)
		preload("res://world/angled/TerrainFinish.gd").dirt(self,smooth,position)
		var bounds=Rect2(smooth[0],Vector2.ZERO)
		for point in smooth:bounds=bounds.expand(point)
		for x in range(int(bounds.position.x),int(bounds.end.x),32):
			for y in range(int(bounds.position.y),int(bounds.end.y),32):
				var p=Vector2(x+sin(y)*9,y+cos(x)*9)
				if Geometry2D.is_point_in_polygon(p,smooth):draw_line(p,p+Vector2(3,1),Color(.55,.45,.27,.18),1,true)
func water(poly: PackedVector2Array):
	if poly.size()<3:return
	preload("res://world/angled/TerrainFinish.gd").shore_water(self,poly,position)
func fishing_float() -> Vector2:
	# Cast beside the dock, not onto the next fishing mark on its planks.
	for candidate in [Vector2(host.pier_area.end.x+70,host.fishing_spot.y),Vector2(host.pier_area.position.x-70,host.fishing_spot.y),Vector2(host.fishing_spot.x,host.pier_area.end.y+70)]:
		if not host.pier_area.grow(20).has_point(candidate) and not Geometry2D.is_point_in_polygon(candidate,host.land_outline):return candidate
	return Vector2(host.pier_area.end.x+70,host.pier_area.end.y+70)
func _draw():
	if not active():return
	if kind in ["home","room"]:
		draw_room();return
	road_polygons.clear()
	var size=Vector2(3000,2000) if kind=="farm" else Vector2(1600,1200)
	if kind=="tea":size=host.land_size()
	if kind=="road":size=Vector2(1000,1000)
	var grass=Color("8eae62")
	var ground_rect=Rect2(Vector2.ZERO,size)
	var vertices=PackedVector2Array([ground_rect.position,Vector2(ground_rect.end.x,ground_rect.position.y),ground_rect.end,Vector2(ground_rect.position.x,ground_rect.end.y)])
	if kind not in ["farm","mountain","tea","historic","harbor"]:
		draw_rect(ground_rect,grass)
		draw_texture_rect(grass_texture,ground_rect,true,Color(.95,.98,.90,.26))
		preload("res://world/angled/TerrainFinish.gd").grass_variation(self,vertices,position)
	if kind!="harbor":preload("res://world/angled/TerrainFinish.gd").meadow(self,ground_rect,position)
	if kind=="harbor":
		var coast:PackedVector2Array=host.land_outline.duplicate()
		coast.remove_at(coast.size()-1)
		coast.insert(0,Vector2(80,0))
		var land=coast.duplicate()
		# A shaped dune edge replaces the rectangular sand fade.
		for y in range(880,-1,-40):
			land.append(Vector2(1660+sin(y*.012)*38+sin(y*.039)*12,y))
		var a=farm.TOWN_ORIGIN+farm.town.G.project(Vector2(300,910))-position
		var b=Vector2(1480,585);var side=(a-b).normalized().orthogonal()*95
		var joined=Geometry2D.merge_polygons(land,PackedVector2Array([a+side,b+side,b-side,a-side]))
		if joined.size()==1:land=preload("res://world/angled/TerrainFinish.gd").rounded(joined[0])
		# Dunes blend over meadow; seawater occupies only the actual coast.
		preload("res://world/angled/TerrainFinish.gd").natural(self,land,position,"sand",host.land_outline)
		for y in range(30,850,25):
			var edge=Vector2(1660+sin(y*.012)*38+sin(y*.039)*12,y)
			if Geometry2D.is_point_in_polygon(edge+Vector2(12,0),land):continue
			for blade in range(3):
				var p=edge+Vector2(4+blade*5,sin(y+blade)*7)
				draw_line(p,p+Vector2(-3,-7-blade*2),Color("839f53"),2,true)
		preload("res://world/angled/TerrainFinish.gd").shade(self,land,position)
		preload("res://world/angled/TerrainFinish.gd").shoreline(self,coast,position,true)
	elif kind=="tea":water(host.pond_outline)
	elif kind=="historic":
		for poly in host.water_polygons:water(poly)

	elif kind=="waterfall":
		draw_texture_rect(grass_texture,Rect2(Vector2.ZERO,size),true)
		water(PackedVector2Array([Vector2(-1400,-1400),Vector2(2800,-1400),Vector2(2800,360),Vector2(1380,460),Vector2(1050,485),Vector2(550,485),Vector2(220,520),Vector2(-1400,440)]))

		for i in range(90):
			var p=Vector2(350+posmod(i*137,900),600+posmod(i*71,500))
			if absf(p.x-800)>145:
				draw_circle(p,6,Color("779646"));draw_circle(p+Vector2(0,-4),2,Color("eadfb2"))
		road(Vector2(800,1240),Vector2(800,580),230)
	elif kind=="road":road(Vector2(500,40),Vector2(500,960),250)
	if kind!="harbor":
		for route in Roads.ROUTES.get(kind,[]):
			if kind=="farm" and route[0].x<1000:continue
			if kind=="mountain" and route[0]==Vector2(800,1200):road(Vector2(800,1250),route[1],145)
			else:road(route[0],route[1],180)
	# Continue the exit scenery beyond the trigger without advertising an out-of-bounds route.
	if kind=="tea":road(Vector2(0,675),Vector2(180,675),180)
	for door: Vector2 in ([] if kind=="harbor" else Layout.doors(kind).values()):
		var best=door+Vector2(0,120);var distance=INF
		for route in Roads.ROUTES.get(kind,[]):
			var p=Geometry2D.get_closest_point_to_segment(door,route[0],route[1])
			if p.distance_to(door)<distance:best=p;distance=p.distance_to(door)
		road(door,best,95)
	if kind in ["harbor","tea"] and host.pier_area.has_area():
		if kind=="harbor":
			# Raised timber deck: shaded fascia and piles continue below it into the water.
			var r=host.pier_area
			var drop=B.affine_inverse()*Vector2(0,16)
			for edge in [[Vector2(r.position.x,r.end.y),r.end],[Vector2(r.end.x,r.position.y),r.end]]:
				draw_colored_polygon(PackedVector2Array([edge[0],edge[1],edge[1]+drop,edge[0]+drop]),Color("67472f"))
			for x in [r.position.x+8,r.end.x-8]:
				for y in range(740,1000,72):
					var foot=Vector2(x,y)
					draw_set_transform_matrix(B.affine_inverse()*Transform2D(0,B*foot))
					draw_circle(Vector2(3,22),10,Color(0.1,0.25,0.28,0.22))
					draw_line(Vector2(0,3),Vector2(0,27),Color("654c36"),8)
					draw_line(Vector2(-2,4),Vector2(-2,24),Color("a58153"),2)
					draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_rect(host.pier_area,Color("94734b"))
		for y in range(int(host.pier_area.position.y),int(host.pier_area.end.y),18):
			var left=host.pier_area.position.x;var right=host.pier_area.end.x
			var plank=Rect2(left,y,right-left,16)
			preload("res://world/painted/PaintedArt.gd").fill(self,PackedVector2Array([plank.position,Vector2(plank.end.x,plank.position.y),plank.end,Vector2(plank.position.x,plank.end.y)]),"material-wood-floor",320.0,Color(.75,.72,.63),position)
			draw_line(Vector2(left,y),Vector2(right,y),Color("cfb181"),2)
			for x in range(int(left)+8,int(right)-5,29):
				draw_line(Vector2(x,y+7),Vector2(minf(x+22,right-4),y+9),Color(.34,.23,.12,.25),1,true)
			for x in [left+7,right-7]:draw_circle(Vector2(x,y+8),1.4,Color("625842"))
	for fence in preload("res://RegionBorders.gd").rects(kind):
		var rise=B.affine_inverse()*Vector2(0,-26)
		preload("res://world/angled/YardFence.gd").paint(self,fence.position,fence.end,rise*1.25)
	if kind=="harbor":
		marina_deck()
		draw_beach_details()

	if kind=="farm":
		road(Vector2(1485,140),Vector2(1485,530),140)
		if field_count!=farm.plots.size():
			field_count=farm.plots.size();field_shapes.clear()
			for plot in farm.plots:
				var r=Rect2(plot.position-Vector2(50,40),Vector2(100,80))
				var shape=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
				var changed=true
				while changed:
					changed=false
					for i in range(field_shapes.size()):
						var merged=Geometry2D.merge_polygons(shape,field_shapes[i])
						if merged.size()==1:shape=merged[0];field_shapes.remove_at(i);changed=true;break
				field_shapes.append(shape)
		for shape in field_shapes:preload("res://world/angled/TerrainFinish.gd").natural(self,shape,position,"field")
		for plot in farm.plots:
			for furrow in [-24,-8,8,24]:
				draw_line(plot.position+Vector2(-48,furrow),plot.position+Vector2(48,furrow),Color(.38,.27,.14,.15),2,true)
		south_beds()
	flush_roads()

func south_beds():
	var yard=preload("res://FarmYard.gd")
	for i in 3:
		var start=yard.FIELD_FIRST+Vector2(50+i*300,80*yard.FIELD_ROWS)
		var restored=farm.plots.size()>=115+i*3
		draw_rect(Rect2(start+Vector2(0,-38),Vector2(299,81)),Color("5d3c2390"))
		for y in [-40,32]:
			draw_rect(Rect2(start+Vector2(0,y),Vector2(298,9)),Color("713e23"))
			draw_rect(Rect2(start+Vector2(0,y),Vector2(298,5)),Color("d49858"))
			for x in [7,288]:draw_circle(start+Vector2(x,y+4),2,Color("483926"))
		for x in [0,291]:draw_rect(Rect2(start+Vector2(x,-40),Vector2(7,81)),Color("ab6c37"))
		if not restored:
			for x in [48,140,233]:
				var texture=preload("res://world/overhead/PaintedGarden.gd").textures[4 if x==140 else 3]
				draw_texture_rect(texture,Rect2(start+Vector2(x-51,-45),Vector2(102,76)),false)

# Gameplay rooms retain their collisions, residents and progress. Only the
# occupied room owns painted furniture, animated beds and the exterior wash.
# Furniture sprites update separately. Static floors and walls only need
# rebuilding when the clock, stairs, or quest item actually change.
var room_stamp:=-1
func refresh_room():
	var stamp=int(farm.clock_minutes/30)*4
	if kind=="home" and farm.interior_progress.get("second_story",false):stamp+=1
	if kind=="room" and host.lost_item_visible:stamp+=2
	if stamp!=room_stamp or (kind=="room" and host.kind in ["Barn","Greenhouse"]):
		room_stamp=stamp
		queue_redraw()

func open_view():
	add_indoor_view()
	room_surface=load("res://world/painted/mine-chamber.png" if kind=="room" and host.kind=="Mine" else "res://world/painted/room-walls.jpg")
	build_props()
	show()
	queue_redraw()

func close_view():
	hide()
	RenderingServer.canvas_item_clear(get_canvas_item())
	props.clear()
	for child in get_children():child.free()
	room_surface=null
	preload("res://world/painted/PaintedArt.gd").release_room()

func add_indoor_view():
	var area="farm"
	if kind=="room" and host.kind not in ["Barn","Greenhouse","Upper Floor"]:
		area=farm.REGIONAL_ROOMS.get(host.kind,["town"])[0]
	var painting=ColorRect.new()
	painting.name="ExteriorWash"
	painting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	painting.show_behind_parent=true
	painting.position=Vector2(-5000,-3200)
	painting.size=Vector2(11000,7500)
	var wash=ShaderMaterial.new()
	wash.shader=preload("res://world/angled/IndoorView.gdshader")
	wash.set_shader_parameter("scenery",load("res://assets/indoor-view-"+area+".jpg"))
	painting.material=wash
	add_child(painting)

func draw_room():
	var floor_rect:Rect2=host.FLOOR if kind=="home" else Rect2(110,170,880,620)
	var name:String="Home" if kind=="home" else host.kind
	var colors={"Clinic":"c0d8cc","Veterinarian":"c2d5da","Police Box":"b9c7d0","Fire Station":"d9c2af","Shrine Residence":"c7c398","Archive":"c8b5a0","Tea Farmhouse":"c5d0a3","Tea Processing Shed":"bdc99b","Mine":"817e78","Greenhouse":"b2c4a0","Restaurant":"d2b19b"}
	if name=="Mine":
		draw_texture_rect(room_surface,Rect2(69,43,962,761),false)
		for y in [761,774,787]:draw_rect(Rect2(507,y,86,6),Color("83664c"))
		return
	var room_outline=Rect2(floor_rect.position-Vector2(12,72),floor_rect.size+Vector2(24,72))
	draw_rect(Rect2(room_outline.position+Vector2(-6,1),room_outline.size+Vector2(12,12)),Color(.24,.21,.15,.12))
	draw_rect(Rect2(room_outline.position+Vector2(-2,2),room_outline.size+Vector2(4,4)),Color(.24,.21,.15,.21))
	draw_rect(floor_rect,Color(colors.get(name,"c6ad89")))
	for y in range(int(floor_rect.position.y),int(floor_rect.end.y),42):draw_line(Vector2(floor_rect.position.x,y),Vector2(floor_rect.end.x,y),Color(0.3,.25,.20,.16),2)
	for x in range(int(floor_rect.position.x),int(floor_rect.end.x),105):draw_line(Vector2(x,floor_rect.position.y),Vector2(x,floor_rect.end.y),Color(0.3,.25,.20,.10),1)
	preload("res://world/angled/RoomMaterials.gd").floor_detail(self,name,floor_rect)
	if kind=="home":
		var rug=preload("res://world/angled/RoomMaterials.gd").rug_bounds(self,host.BED.grow(12))
		draw_texture_rect(preload("res://world/painted/PaintedArt.gd").texture("interior-special",6),rug,false,Color(.8,.94,1))
		var mat=preload("res://world/angled/RoomMaterials.gd").rug_bounds(self,host.TABLE.grow(8))
		draw_texture_rect(preload("res://world/painted/PaintedArt.gd").texture("interior-special",6),mat,false)
	# North-up cutaway: the back wall is shallow; side trim remains outside
	# the floor so it cannot cover the furniture, central aisle or south exit.
	var art=preload("res://world/painted/PaintedArt.gd")
	var a=floor_rect.position;var b=Vector2(floor_rect.end.x,a.y)
	preload("res://world/angled/RoomMaterials.gd").north_wall(self,name,a,b)
	draw_line(a,b,Color("87623e"),4,true)
	for x in [floor_rect.position.x-12,floor_rect.end.x]:
		var trim=Rect2(x,floor_rect.position.y,12,floor_rect.size.y)
		art.fill(self,PackedVector2Array([trim.position,Vector2(trim.end.x,trim.position.y),trim.end,Vector2(trim.position.x,trim.end.y)]),"material-timber-wall",320.0,Color(.84,.80,.72))
	preload("res://world/angled/RoomMaterials.gd").wall_clock(self,name,a,b,int(farm.clock_minutes/30)*30)
	if name in ["Clinic","Veterinarian"]:
		var mark=a.lerp(b,.5)+Vector2(0,-35)
		draw_line(mark-Vector2(15,0),mark+Vector2(15,0),Color("a85f52"),8,true)
		draw_line(mark-Vector2(0,15),mark+Vector2(0,15),Color("a85f52"),8,true)
	if kind=="room" and host.SALES.has(name):
		preload("res://world/angled/RoomMaterials.gd").sales_counter(self,host)
	var exit_point:Vector2=host.EXIT if kind=="home" else Vector2(550,780)
	draw_texture_rect(preload("res://world/painted/PaintedArt.gd").texture("interior-special",6),Rect2(exit_point-Vector2(65,40),Vector2(130,40)),false)
	if name=="Greenhouse":
		for bed in preload("res://FarmBuildings.gd").greenhouse(farm):
			var p=Vector2(bed.position[0],bed.position[1]);preload("res://world/painted/PaintedArt.gd").greenhouse_bed(self,p,B)
	if kind=="home":
		for level in range(host.home_level):
			var x=910+level*220
			for wall in [Rect2(x,230,10,300),Rect2(x,630,10,90)]:draw_rect(wall,Color("816c50"))
		# Calendar and weather TV are dedicated painted fixtures above the floor.
		if farm.interior_progress.get("second_story",false):
			for i in range(6):draw_rect(Rect2(555,540+i*12,110,10),Color("97744f"))
	if name=="Barn":
		farm.BarnLife.prepare_art()
		if not preload("res://AnimalPasture.gd").outside(farm):
			var animals:Array=farm.BarnLife.state(farm).animals
			for i in range(animals.size()):
				var p:Vector2=farm.BarnLife.animal_point(i)
				var r:Rect2=farm.BarnLife.art_regions[farm.BarnLife.SPECIES.keys().find(animals[i].species)]
				var size=r.size*(65.0/r.size.y)
				draw_set_transform_matrix(B.affine_inverse()*Transform2D(0,B*p))
				draw_texture_rect_region(farm.BarnLife.art,Rect2(Vector2(-size.x*.5,-size.y),size),r)
				draw_set_transform_matrix(Transform2D.IDENTITY)
	if kind=="room" and host.lost_item_visible:
		draw_rect(Rect2(host.WALLET-Vector2(10,6),Vector2(20,12)),Color("836047"))

# Only waves and the fishing line move. Keep the terrain and deck cached.
var harbor_effects:Node2D
var waves:=PackedVector3Array()
func draw_harbor_effects():
	var phase=Time.get_ticks_msec()*.0007
	for wave in waves:
		var p=Vector2(wave.x+sin(phase+wave.z)*6,wave.y)
		harbor_effects.draw_line(p,p+Vector2(18+int(wave.z)%13,0),Color(.83,.95,.94,.5),2,true)

func draw_beach_details():
	# Sand flecks and shells follow dry land, keeping the promenade unobstructed.
	for i in range(190):
		var p=Vector2(350+posmod(i*137,1200),430+posmod(i*83,490))
		if not Geometry2D.is_point_in_polygon(p,host.land_outline):continue
		draw_circle(p,1.5 if i%4 else 2.5,Color("c8b77d"))
		if i%17==0:
			draw_arc(p,5,PI,TAU,8,Color("fff0d1"),2,true)
	# Wind ripples, shell fragments and driftwood across the open dry sand.
	var sand_rng=RandomNumberGenerator.new();sand_rng.seed=6209
	for i in range(100):
		var p=Vector2(sand_rng.randf_range(300,1550),sand_rng.randf_range(390,750))
		var end=p+Vector2(sand_rng.randf_range(7,24),sand_rng.randf_range(-2,5))
		if not Geometry2D.is_point_in_polygon(p,host.land_outline) or not Geometry2D.is_point_in_polygon(end,host.land_outline):continue
		draw_line(p,end,Color(.65,.53,.32,.17),1.5,true)
		draw_line(p+Vector2(0,2),end+Vector2(0,2),Color(.99,.93,.74,.38),1.5,true)
		if i%19==0:
			draw_circle(p,3,Color("a79778"));draw_circle(p+Vector2(-1,-1),2,Color("f2dfb3"))
		if i%71==0:draw_line(p,p+Vector2(18,-5),Color("aa8c62"),4,true)
	# Wooden boardwalk along the north-side shops.
	preload("res://world/angled/TerrainFinish.gd").timber(self,Vector2(470,307),Vector2(1420,307),124,position)
	for x in [660,1080]:
		# The access planks start flush with the promenade and taper into sand.
		preload("res://world/angled/TerrainFinish.gd").timber(self,Vector2(x,370),Vector2(x,425),96,position)
	# Pier rails, lamps and flags sit outside its open central walking lane.
	for x in [host.pier_area.position.x+8,host.pier_area.end.x-8]:
		for y in range(740,1000,72):
			var foot=Vector2(x,y)
			draw_set_transform_matrix(B.affine_inverse()*Transform2D(0,B*foot))
			draw_line(Vector2.ZERO,Vector2(0,-27),Color("765239"),5)
			draw_circle(Vector2(0,-28),4,Color("c8a16a"))
			for band in [-9,-12,-15]:draw_line(Vector2(-4,band),Vector2(4,band),Color("d6ba84"),2,true)
			if y<950:
				var next=B*Vector2(0,72)
				draw_line(Vector2(0,-9),next+Vector2(0,-9),Color("97734d"),4,true)
				draw_line(Vector2(0,20),next+Vector2(0,4),Color("785b3d"),5,true)
				draw_line(Vector2(0,4),next+Vector2(0,20),Color("785b3d"),5,true)
				var rope=PackedVector2Array()
				for step in range(13):
					var t=step/12.0;rope.append(Vector2(0,-18)+next*t+Vector2(0,sin(t*PI)*7))
				draw_polyline(rope,Color("d8bd86"),2,true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
func marina_deck():
	var r=Rect2(130,510,330,90)
	var drop=B.affine_inverse()*Vector2(0,15)
	var front=Vector2(r.position.x,r.end.y)
	draw_colored_polygon(PackedVector2Array([front,r.end,r.end+drop,front+drop]),Color("654c35"))
	draw_rect(r,Color("98764e"))
	for x in range(130,460,18):
		var plank=Rect2(x,510,16,90)
		preload("res://world/painted/PaintedArt.gd").fill(self,PackedVector2Array([plank.position,Vector2(plank.end.x,plank.position.y),plank.end,Vector2(plank.position.x,plank.end.y)]),"material-wood-floor",320.0,Color(.80,.76,.65),position)
		draw_line(Vector2(x+2,514),Vector2(x+2,596),Color("d0ad79"),1,true)
	# Moor each hull to its own side of the pier. Keep the deck center clear.
	for line in [PackedVector2Array([Vector2(189,477),Vector2(208,504),Vector2(225,511)]),PackedVector2Array([Vector2(225,598),Vector2(227,629),Vector2(220,650)])]:
		draw_polyline(line,Color("684226"),5,true)
		draw_polyline(line,Color("edcd91"),2.5,true)
	for x in [140,225,310]:
		for y in [518,592]:
			var post=Vector2(x,y)
			var cap=post-Vector2(0,10)
			draw_line(cap,post+Vector2(0,46 if y==592 else 4),Color("664128"),14,true)
			draw_line(cap-Vector2(3,0),post+Vector2(-3,42 if y==592 else 3),Color("ac7746"),4,true)
			for band in [0,4]:draw_line(post+Vector2(-7,band),post+Vector2(7,band),Color("e2b776"),2,true)
			draw_circle(cap,9,Color("6c4226"),true,-1,true)
			draw_circle(cap,7,Color("dba76a"),true,-1,true)
			draw_circle(cap,4,Color("aa7245"),false,1.5,true)
func coastal_prop(index:int,foot:Vector2,width:float):
	if index in [0,1,2,7]:return painted_prop({0:0,1:0,2:2,7:1}[index],foot,width)
	if index in [3,4,6]:return fresh_prop("coastal-painted",{3:0,4:1,6:2}[index],foot,width)
	if kind=="mountain" and index==2:return painted_prop(2,foot,width)
	var sprite=Sprite2D.new();sprite.texture=preload("res://world/angled/CoastalGardenArt.gd").texture(index);sprite.centered=false
	var size=sprite.texture.get_size();var ratio=width/size.x
	sprite.transform=B.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,B*foot-Vector2(width*.5,size.y*ratio*.94))
	sprite.z_as_relative=false;sprite.z_index=clampi(int((B*(foot if kind in ["home","room"] else foot+position)).y*.1)+1000,1,4000)
	add_child(sprite);props.append(sprite)
	return sprite

func overhead_building(title:String,foot:Vector2,width:float,height:float):
	var sprite=preload("res://world/overhead/BuildingArt.gd").create(title,foot,B,position,width,height,area_art)
	add_child(sprite);props.append(sprite)
	if kind=="farm":farm.resident_buildings.append(preload("res://world/overhead/BuildingArt.gd").resident_bounds(sprite,farm))
	return sprite
func single_door_house():
	overhead_building("Home",farm.farmhouse.DOOR_POSITION,255,170)

func service_prop(index:int,foot:Vector2,width:float):
	if host.kind=="Fire Station" and index==5:return fresh_prop("interior-north",4,foot,width)
	var mapping=[["interior-north",9],["interior-special",8],["interior-north",4],["interior-north",10],["interior-north",9],["interior-special",12]]
	var entry=mapping[index]
	return fresh_prop(entry[0],entry[1],foot,width,foot.x>750)
func build_direction_signs():
	if kind=="mountain":
		painted_prop(5,Vector2(1535,700),102)
		return
	var signs={"historic":[Vector2(810,1110),"Town"],"mountain":[Vector2(1480,735),"Tea Farm"]}
	if not signs.has(kind):return
	var entry=signs[kind];var sign=preload("res://world/angled/DirectionSign.gd").new();sign.destination=entry[1]
	if kind=="mountain":sign.directions=[["Highlands",true],["Tea Farm",false]]
	sign.transform=B.affine_inverse()*Transform2D(0,B*entry[0]);sign.z_as_relative=false;sign.z_index=1000+int((B*(entry[0]+position)).y*.1);add_child(sign)

func east_prop(index:int,foot:Vector2,width:float):
	if host.kind=="Tea Processing Shed" and index==11:return fresh_prop("interior-special",15,foot,width,true)
	if index==15:return fresh_prop("interior-special",5,foot,width,true)
	if host.kind in ["Clinic","Veterinarian"] and index==9:return fresh_prop("interior-special",10,foot,width,true)
	if kind=="room" and host.kind=="Fishing Shop":return fresh_prop("interior-special",14,foot,width,true)
	if kind=="room" and host.kind in ["Police Box","Town Hall"]:index=9 if index!=1 else 1
	if kind=="room" and host.kind=="Fire Station":index=10
	return fresh_prop("interior-east",index,foot,width,true)
func painted_prop(index:int,foot:Vector2,width:float):
	var sprite=preload("res://world/overhead/PaintedGarden.gd").create(index,foot,B,position,width)
	if index==0 and kind in ["tea","mountain","harbor","historic"]:
		# One visible tree, one trunk. Grass between canopies remains walkable.
		host.scenery_circles.append([foot,10.0])
		var trunk=StaticBody2D.new();trunk.position=foot;trunk.collision_layer=16;trunk.collision_mask=0
		var shape=CollisionShape2D.new();var circle=CircleShape2D.new();circle.radius=10;shape.shape=circle
		trunk.add_child(shape);add_child(trunk);sprite.set_meta("solid_trunk",foot)
	add_child(sprite);props.append(sprite);return sprite

func fresh_prop(sheet:String,index:int,foot:Vector2,width:float,east:bool=false):
	var spacing_height=INF
	var slots:Array
	if kind in ["home","room"]:
		slots=host.SOLIDS.duplicate() if kind=="home" else host.solids+host.furnishings.keys()
		if kind=="home":slots.append_array(preload("res://HomeExpansion.gd").solids(host.home_level))
		for slot:Rect2 in slots:
			if Vector2(slot.get_center().x,slot.end.y).distance_to(foot)<24:
				width=minf(width,slot.size.x*(.81 if kind=="room" and host.furnishings.has(slot) else .73))
	if kind in ["home","room"] and (foot.x<360 or foot.x>750):
		var nearest=INF
		for r:Rect2 in slots:
			var other=Vector2(r.get_center().x,r.end.y)
			if kind=="home":
				if absf(other.x-foot.x)<40 and other.y<foot.y-24:spacing_height=minf(spacing_height,(B*(foot-other)).length()*.85)
			elif ((other.x<360 and foot.x<360) or (other.x>750 and foot.x>750)) and other.distance_to(foot)>24:nearest=minf(nearest,(B*(other-foot)).length())
		if kind=="room":
			width=minf(width,nearest*.68)
			spacing_height=nearest*.78
	var origin=Vector2.ZERO if kind in ["home","room"] else position
	if kind in ["home","room"]:
		var floor_top=host.FLOOR.position.y if kind=="home" else 170.0
		var texture=preload("res://world/painted/PaintedArt.gd").texture(sheet,index,east)
		var available_height=minf(maxf(35.0,(foot.y-floor_top)*B.y.y+54.0),spacing_height)
		width=minf(width,available_height*texture.get_width()/texture.get_height())
	var sprite=preload("res://world/painted/PaintedArt.gd").create(sheet,index,foot,B,origin,width,east,area_art if kind=="harbor" else null)
	if kind in ["home","room"]:
		# Ground the display at its footprint without tinting the painted sprite.
		var shade=Node2D.new()
		shade.transform=sprite.transform.affine_inverse()*Transform2D(0,foot)
		shade.show_behind_parent=true
		shade.draw.connect(draw_contact.bind(shade,width))
		sprite.add_child(shade)
	add_child(sprite);props.append(sprite);return sprite

func draw_contact(shade:Node2D,width:float):
	for step in range(3):
		shade.draw_set_transform(Vector2(0,-3),0,Vector2(width*(.63-.07*step),width*(.18-.04*step)))
		shade.draw_circle(Vector2.ZERO,1,Color(.24,.12,.05,.085),true,-1,true)
