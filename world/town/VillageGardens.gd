extends RefCounted
# These small rows flank the backs of two lots. The street and front steps stay open.
static func sites(data:Dictionary)->Array:
	var result=[]
	for lot in data.buildings:
		if lot[0] not in ["School","Ranch"]:continue
		var side=lot[1]-22
		for y in [lot[2]+8,lot[2]+64]:
			var foot=Vector2(side,y)
			if not preload("res://world/town/TownDisplayGeometry.gd").on_road(foot,data):result.append(foot)
	return result
