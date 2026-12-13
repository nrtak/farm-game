extends RefCounted
const YARD=preload("res://FarmYard.gd")
const BARN_TURN=Vector2(YARD.BARN_DOOR.x,YARD.BARN_LANE)
const SHRINE_LAWN_WALK := [
	[Vector2(700,700),Vector2(410,700)],
	[Vector2(410,700),Vector2(350,845)],
	[Vector2(350,845),Vector2(330,965)],
	[Vector2(330,965),Vector2(1440,965)]
]
# The back of the beach links the harbor storefronts on dry sand above the basin.
const HARBOR_WALK=[
 [Vector2(500,585),Vector2(665,585)], [Vector2(665,585),Vector2(770,440)],
 [Vector2(770,440),Vector2(1110,440)], [Vector2(1110,440),Vector2(1220,585)],
 [Vector2(1220,585),Vector2(1600,585)]]
const ROUTES:={
"town":[[Vector2(495,1260),Vector2(495,1350)],[Vector2(2105,560),Vector2(2105,800)],[Vector2(330,805),Vector2(1100,805)],[Vector2(1100,940),Vector2(1650,940)],[Vector2(500,1350),Vector2(2080,1350)]],
"mountain":[[Vector2(0,1080),Vector2(70,1080)],[Vector2(70,800),Vector2(70,1080)],[Vector2(70,1080),Vector2(640,1080)],[Vector2(640,1080),Vector2(800,1080)],[Vector2(800,1200),Vector2(800,1080)],[Vector2(960,1090),Vector2(830,1090)],[Vector2(800,1080),Vector2(800,540)],[Vector2(600,550),Vector2(1240,550)],[Vector2(830,900),Vector2(1600,900)]],
"tea":[[Vector2(70,675),Vector2(1260,675)],[Vector2(1090,675),Vector2(1090,410)],[Vector2(685,410),Vector2(1270,410)],[Vector2(685,410),Vector2(685,325)],[Vector2(1270,410),Vector2(1270,325)],[Vector2(860,675),Vector2(860,1260)],[Vector2(500,675),Vector2(500,550)],[Vector2(920,675),Vector2(920,550)]],
"harbor":HARBOR_WALK+[[Vector2(460,310),Vector2(1480,310)],[Vector2(660,200),Vector2(660,585)],[Vector2(1080,200),Vector2(1080,440)],[Vector2(1480,310),Vector2(1480,660)],[Vector2(600,585),Vector2(600,700)]],
"historic":[[Vector2(950,1200),Vector2(950,965)],[Vector2(1440,363),Vector2(1440,965)],[Vector2(1440,965),Vector2(1520,1080)],[Vector2(1520,1080),Vector2(1600,1080)],[Vector2(700,700),Vector2(1440,700)],[Vector2(700,700),Vector2(700,540)]]+SHRINE_LAWN_WALK,
"farm":[[Vector2(1485,140),Vector2(1485,808)],
 [Vector2(YARD.HOME_DOOR.x,620),Vector2(1485,620)],[Vector2(YARD.HOME_DOOR.x,620),YARD.HOME_DOOR],
 [Vector2(1485,YARD.BARN_LANE),BARN_TURN],[BARN_TURN,YARD.BARN_DOOR],
 [Vector2(630,620),Vector2(630,1250)]]}
static func clearances(kind: String) -> Array[Rect2]:
	var result: Array[Rect2]=[]
	for route in ROUTES.get(kind,[]):
		result.append(Rect2(route[0].min(route[1]),(route[1]-route[0]).abs()).grow( sixty(kind)))
	return result
static func sixty(kind: String) -> float: return 44.0 if kind=="town" else (90.0 if kind!="farm" else 85.0)
static func clip(kind: String,rects: Array) -> Array:
	var result: Array=rects.duplicate()
	for clearance in clearances(kind):
		var next: Array=[]
		for rect: Rect2 in result:
			if not rect.intersects(clearance): next.append(rect);continue
			var cut:=rect.intersection(clearance)
			for piece in [Rect2(rect.position,Vector2(rect.size.x,cut.position.y-rect.position.y)),Rect2(Vector2(rect.position.x,cut.end.y),Vector2(rect.size.x,rect.end.y-cut.end.y)),Rect2(Vector2(rect.position.x,cut.position.y),Vector2(cut.position.x-rect.position.x,cut.size.y)),Rect2(Vector2(cut.end.x,cut.position.y),Vector2(rect.end.x-cut.end.x,cut.size.y))]:
				if piece.size.x>0 and piece.size.y>0: next.append(piece)
		result=next
	return result
static func draw(surface,kind: String) -> void:
	# Feather the dirt into existing terrain instead of drawing outlined strips.
	for route in ROUTES.get(kind,[]):
		var axis: Vector2=(route[1]-route[0]).normalized()
		var side:=axis.orthogonal()
		var half:=sixty(kind)
		if kind=="mountain" and route[0]==Vector2(830,760):
			surface.draw_line(route[0],route[1],Color("d9c395"),95,true)
		for band in range(-int(half),int(half),4):
			var alpha:=0.25*(1.0-pow(absf(band)/half,3))
			var offset:=side*band
			surface.draw_line(route[0]+offset,route[1]+offset,Color(0.94,0.78,0.48,alpha),5,true)
