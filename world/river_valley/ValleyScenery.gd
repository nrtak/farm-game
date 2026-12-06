extends RefCounted

const GARDEN = preload("res://world/overhead/PaintedGarden.gd")
const PAINT = preload("res://world/painted/PaintedArt.gd")
const FARM = preload("res://world/angled/farm-props-v2.png")
const TEA = preload("res://world/angled/tea-production-v1.png")
const COAST = preload("res://world/angled/CoastalGardenArt.gd")
const BARN = preload("res://BarnLife.gd")

# Each entry gives the object, its ground anchor, and its width on the plan.
const SHIPPING_CRATE=Vector2(180,600)
const YARDS = [
	# Farm gate, orchard and grazing meadow
	["well",76,601,14],["crate",SHIPPING_CRATE.x,SHIPPING_CRATE.y,12],["tractor",207,616,25],
	["cow",75,457,17],["sheep",93,472,12],["sheep",64,468,11],["trough",84,445,16],
	# School yard, archive garden and civic forecourt
	["playground",405,352,31],["notice",518,329,13],["bench",585,327,14],["bench",606,328,14],
	# Market displays and café terrace face the public square
	["produce",557,468,28],
	["cafe_table",602,471,24],
	["notice",537,530,13],["flowers",622,525,8],["bench",609,545,13],
	# Workshop Lane and Station Green
	["tools",862,377,20],
	["forge",933,378,16],["bench",826,553,13],["station_board",906,581,23],["bench",947,590,14],["flowers",944,602,7],["flowers",810,548,9],
	# Festival Green and its approach
	["lantern",454,677,10],["lantern",513,677,10],["florist",549,670,22],
	["bench",535,686,16],["flowers",494,667,8],["notice",508,701,10],
	# Shrine garden, mountain trail and the tea harvest yard
	["lantern",331,179,9],["rock",315,136,13],["rock",265,172,9],
	["reeds",304,183,10],["bench",386,199,13],["rock",623,139,23],["rock",672,150,15],["ore_cart",637,149,15],
	["tea_baskets",989,225,19],["tea_press",922,227,18],["bench",873,237,14],
	# The working wharf and the walk out to the cove
	["fish",550,765,22],["mooring",613,771,14],["boat",634,849,31],
	["parasol",480,795,23],
	["palm",462,782,25],["palm",322,785,26],["rock",323,809,14],
	["palm",542,780,21],["bench",491,775,14]
]

# Broken clumps frame long walks; orchard trees have their own regular spacing.
const COPSES = [
	[71,561,33,21,7],[226,574,30,17,6],[213,669,22,10,5],[237,390,33,20,7],
	[248,479,20,14,5],[359,481,25,12,5],[358,547,26,22,7],[262,608,22,18,6],
	[412,343,22,16,5],[511,273,26,10,5],[630,281,24,15,5],[711,361,28,14,6],
	[461,477,17,12,4],[604,441,16,8,3],[699,482,22,14,5],[698,538,20,14,6],
	[765,484,22,18,5],[910,501,20,10,4],[828,608,23,15,5],[951,620,33,23,8],
	[437,676,21,12,4],[568,693,21,10,4],[488,741,26,13,6],[669,747,28,18,7],
	[341,741,27,19,7],[233,741,35,18,7],[724,658,27,15,6],[401,545,17,16,4],
	[377,162,25,12,5],[601,185,22,12,5],[747,244,29,13,6],[827,173,21,15,5],
	[968,285,25,15,5],[774,396,18,12,4],[988,672,31,20,8],[94,532,20,14,4]
]

const RESIDENTS = [
	["Midori",Vector2(172,449),Vector2(213,453)],["Renji",Vector2(105,454),Vector2(131,471)],
	["Akira",Vector2(519,344),Vector2(563,344)],["Haruka",Vector2(600,344),Vector2(632,344)],
	["Seira",Vector2(527,481),Vector2(566,483)],["David",Vector2(550,501),Vector2(599,505)],
	["Kenta",Vector2(839,386),Vector2(860,388)],["Taro",Vector2(854,567),Vector2(884,567)],
	["Naomi",Vector2(497,690),Vector2(518,699)],["Rei",Vector2(343,191),Vector2(371,192)],
	["Hiro",Vector2(568,156),Vector2(598,155)],["Mika",Vector2(886,240),Vector2(912,240)],
	["Masao",Vector2(573,784),Vector2(603,785)]
]

const GREETINGS = {
	"Midori":"The pasture grass is sweet this morning.","Renji":"The sheep always find the clover first.",
	"Akira":"Festival Green is just across the south bridge.","Haruka":"I like the walk from the library up to the shrine.",
	"Seira":"I saved the sunny spot for the produce stand.","David":"One more delivery, then I'm stopping at the café.",
	"Kenta":"If you hear a hammer, you've found Workshop Lane.","Taro":"The middle bridge will take you straight back to the farm.",
	"Naomi":"You can hear the music all the way down the harbor path.","Rei":"The falls are loudest just below the shrine.",
	"Hiro":"The cool air coming out of the mine feels good after a hike.","Mika":"These terraces get the morning sun first.",
	"Masao":"Look between the pier posts. You can see the fish from here."
}

static func cell(sheet:Texture2D,index:int,cols:int,rows:int)->Texture2D:
	var atlas=AtlasTexture.new()
	var size=sheet.get_size()/Vector2(cols,rows)
	atlas.atlas=sheet
	atlas.region=Rect2(Vector2(index%cols,floori(float(index)/cols))*size,size)
	atlas.filter_clip=true
	return atlas

static func add_prop(v,texture:Texture2D,p:Vector2,width:float,solid:bool=true):
	var sprite=Sprite2D.new()
	sprite.texture=texture
	sprite.centered=false
	sprite.scale=Vector2.ONE*(width/texture.get_width())
	sprite.position=p-Vector2(width*.5,texture.get_height()*sprite.scale.y*.95)
	sprite.z_index=1000+roundi(p.y)
	v.terrain.add_child(sprite)
	if solid:v.footprints.append(Rect2(p-Vector2(width*.29,width*.16),Vector2(width*.58,width*.16)))
	return sprite

static func tree(v,p:Vector2,w:float):
	if v.planted_or_rocky_north(p) or not v.walkable(p) or v.near_road(p,18):return
	if v.tree_covers_building(p,w):return
	for key in v.stations:
		if p.distance_to(v.stations[key])<14:return
	var cell_id=Vector2i(p/24)
	for dx in range(-1,2):
		for dy in range(-1,2):
			for other in v.tree_grid.get(cell_id+Vector2i(dx,dy),[]):
				if p.distance_to(other)<12:return
	var sprite=GARDEN.create(0,p,Transform2D.IDENTITY,Vector2.ZERO,w)
	sprite.z_index=1000+roundi(p.y)
	v.terrain.add_child(sprite)
	if not v.tree_grid.has(cell_id):v.tree_grid[cell_id]=[]
	v.tree_grid[cell_id].append(p)

static func dress(v):
	var yard_art=preload("res://world/river_valley/village-yards.webp")
	var props={
		"well":cell(FARM,1,2,2),"crate":cell(FARM,0,2,2),
		"tractor":preload("res://world/angled/harvest-tractor-v1.png"),
		"playground":preload("res://world/angled/playground-open-v2.png"),
		"fish":preload("res://world/angled/fishing-display-v1.png"),
		"tea_baskets":cell(TEA,3,2,2),"tea_press":cell(TEA,1,2,2),
		"produce":cell(yard_art,0,3,2),"florist":cell(yard_art,3,3,2),
		"notice":cell(yard_art,1,3,2),"mooring":cell(yard_art,4,3,2),"reeds":cell(yard_art,5,3,2),
		"tools":PAINT.texture("interior-overhead-north",6),"forge":PAINT.texture("interior-overhead-north",7),
		"ore_cart":PAINT.texture("interior-overhead-north",14),"cafe_table":cell(yard_art,2,3,2),
		"trough":PAINT.texture("interior-overhead-north",12),
		"rock":PAINT.texture("coastal-painted",3),"parasol":COAST.texture(4),
		"palm":COAST.texture(3),"boat":COAST.texture(5),"lantern":COAST.texture(6)
	}
	BARN.prepare_art()
	for i in range(2):
		var t=AtlasTexture.new()
		t.atlas=BARN.art;t.region=BARN.art_regions[i];t.filter_clip=true
		props[["cow","sheep"][i]]=t
	for item in YARDS:
		var p=v.from_plan(Vector2(item[1],item[2]))
		if item[0] in ["flowers","bench"]:
			var s=GARDEN.create(2 if item[0]=="flowers" else 1,p,Transform2D.IDENTITY,Vector2.ZERO,item[3])
			s.z_index=1000+roundi(p.y);v.terrain.add_child(s)
			if item[0]=="bench":v.footprints.append(Rect2(p-Vector2(item[3]*.38,2),Vector2(item[3]*.76,2)))
		elif item[0]=="station_board":
			v.station_board=add_prop(v,props.notice,p,item[3])
			preload("res://world/town/NoticeboardHeader.gd").attach(v.station_board)
		else:add_prop(v,props[item[0]],p,item[3],item[0] not in ["boat","reeds"])
	# Keep the opened path through the orchard; no boundary fence is needed.
	for x in [70,88,106,124]:
		for y in [569,583]:tree(v,v.from_plan(Vector2(x,y)),15)
	var rng=RandomNumberGenerator.new();rng.seed=8171
	for grove in COPSES:
		for i in range(grove[4]*2):
			var theta=rng.randf()*TAU
			var p=Vector2(grove[0],grove[1])+Vector2(cos(theta)*grove[2],sin(theta)*grove[3])*sqrt(rng.randf())
			tree(v,v.from_plan(p),rng.randf_range(15,24))
	# The same low border art reads as a planted bed when grouped around a yard.
	for row in [
		[Vector2(538,318),Vector2(518,317),4],[Vector2(570,318),Vector2(587,316),4],
		[Vector2(485,494),Vector2(493,494),3],[Vector2(657,493),Vector2(665,493),3],
		[Vector2(571,468),Vector2(585,468),4],[Vector2(541,521),Vector2(551,521),3],
		[Vector2(622,522),Vector2(630,522),3],[Vector2(499,454),Vector2(482,455),3],[Vector2(663,465),Vector2(678,462),3],
		[Vector2(773,549),Vector2(759,547),3],[Vector2(966,547),Vector2(981,546),3],
		[Vector2(454,666),Vector2(441,675),4],[Vector2(509,667),Vector2(520,662),3],
		[Vector2(111,586),Vector2(102,580),3],[Vector2(198,590),Vector2(211,589),4],
		[Vector2(339,170),Vector2(327,168),3],[Vector2(952,232),Vector2(963,235),3]]:
		for i in range(row[2]):
			var foot=v.from_plan(row[0].lerp(row[1],float(i)/(row[2]-1)))
			var flower=GARDEN.create(2,foot,Transform2D.IDENTITY,Vector2.ZERO,7.5)
			flower.z_index=1000+roundi(foot.y)
			v.terrain.add_child(flower)
	# Granite outcrops give the trail below the mountains a distinctive edge.
	for group in [[399,136],[469,117],[600,118],[698,163],[778,185],[1007,234],[353,766]]:
		for delta in [Vector2.ZERO,Vector2(8,-2),Vector2(-6,2)]:
			var foot=v.from_plan(Vector2(group[0],group[1]))+delta
			if v.walkable(foot) and not v.near_road(foot,10):
				add_prop(v,props.rock,foot,15 if delta==Vector2.ZERO else 9)
	# Bright flags mark the stage from the far side of the lawn.
	var a=v.from_plan(Vector2(454,677))-Vector2(0,15);var b=v.from_plan(Vector2(513,677))-Vector2(0,15)
	var string=Line2D.new();string.width=.38;string.default_color=Color("8b734c")
	string.z_index=1678;v.terrain.add_child(string)
	for i in range(21):
		var t=i/20.0
		var p=a.lerp(b,t)+Vector2(0,sin(t*PI)*3.3)
		string.add_point(p)
		if i%2:
			var flag=Polygon2D.new()
			flag.polygon=PackedVector2Array([p,p+Vector2(2.7,.1),p+Vector2(1.1,3.4)])
			flag.color=[Color("dc865c"),Color("f0cc74"),Color("79a9a0")][i%3]
			string.add_child(flag)
