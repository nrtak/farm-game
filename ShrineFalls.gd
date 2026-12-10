extends RefCounted
const APPROACH=Vector2(700,610)
const WATERLINE=Vector2(700,475)
static func nearby(f) -> bool:
	return f.location=="historic" and not f.inside_house and (f.player.position-f.REGION_ORIGINS.historic).distance_to(APPROACH)<155

# Both playable maps use this torii from the town artwork, scaled to their own shrine.
static func gate_texture()->AtlasTexture:
	var texture=AtlasTexture.new()
	texture.atlas=preload("res://world/town/garden-atlas.png")
	texture.region=Rect2(610,640,644,614)
	texture.filter_clip=true
	return texture
