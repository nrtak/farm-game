extends RefCounted
# Bindings keep positions and door footprints alive without retaining image data.
# Godot shares a loaded sheet across all visible users of the same path.
var bindings:Dictionary={}
var loaded:=false
# Preserve atlas geometry for collision setup and pathfinding while offscreen.
var empty:=PlaceholderTexture2D.new()

func bind(target:Object,path:String,property:StringName=&"texture"):
	if not bindings.has(path):bindings[path]=[]
	bindings[path].append([target,property])
	if loaded:target.set(property,load(path))

func region(path:String,rect:Rect2)->AtlasTexture:
	var texture=AtlasTexture.new()
	texture.atlas=empty
	texture.region=rect
	texture.filter_clip=true
	bind(texture,path,&"atlas")
	return texture

func set_loaded(enabled:bool):
	if enabled==loaded:return
	loaded=enabled
	for path in bindings:
		var texture=load(path) if enabled else null
		for pair in bindings[path]:
			pair[0].set(pair[1],empty if not enabled and pair[1]==&"atlas" else texture)
