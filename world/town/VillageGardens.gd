extends RefCounted
const POINTS=[Vector2(420,1450),Vector2(650,1460),Vector2(890,1450),Vector2(1520,320),Vector2(1760,330)]
static func sites(data:Dictionary)->Array:
	var result=[]
	for p in POINTS:
		if preload("res://world/town/TownGeometry.gd").on_road(p,data):continue
		var clear=true
		for b in data.buildings:
			if Rect2(b[1],b[2],b[3],b[4]).grow(40).has_point(p):clear=false
		if clear:result.append(p)
	return result
