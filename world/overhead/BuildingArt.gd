extends RefCounted
# Native atlas regions: original PNGs remain unmodified.
const TOWN={"Inn":0,"Restaurant":1,"Store":2,"Cafe":3,"Town Hall":4,"Library":5,"School":6,"Hospital":7,"Police":8,"Fire":9,"Carpenter":10,"Blacksmith":11,"Ranch":12,"Vet":13,"Home":14,"Barn":15}
const REGIONS={"Tea Farmhouse":0,"Tea Processing Shed":1,"Fishing Shop":2,"Harbor Homes":3,"Onsen Resort":4,"Mountain Lodge":5,"Mine":6,"Shrine Residence":7}
const DETAILED={"Home":Rect2(34,9,592,598),"Barn":Rect2(628,20,626,582),
 "Inn":Rect2(9,622,622,608),"Town Hall":Rect2(634,610,616,620)}
static var bounds:Dictionary={}
# World-unit clearance for the full standing/walking figure at the outdoor
# presentation scale. The head extends above the foot, so the south margin
# is deeper than the north margin. Includes wide poses and the school cast.
static func resident_bounds(sprite:Sprite2D,area:Node2D)->Rect2:
 var local=area.global_transform.affine_inverse()*sprite.global_transform
 return (local*sprite.get_rect()).grow_individual(76,15,76,195)

# Last resort for an obsolete or distant position in a save or a scripted scene.
# Use the same resident test as movement, including structures on a joined map.
static func nearest_open_ground(area,point:Vector2,size:Vector2)->Vector2:
 var best=Vector2.ZERO
 var distance=INF
 for y in range(16,ceili(size.y),32):
  for x in range(16,ceili(size.x),32):
   var candidate=Vector2(x,y)
   var squared=point.distance_squared_to(candidate)
   if squared<distance and area.is_npc_walkable(candidate):
    best=candidate
    distance=squared
 assert(distance<INF,"Outdoor map has no open ground for a resident")
 return best

static func create(title:String,foot:Vector2,basis:Transform2D,origin:Vector2,width:float,height:float,area_art=null)->Sprite2D:
 if bounds.is_empty():bounds=JSON.parse_string(FileAccess.get_file_as_string("res://world/overhead/atlas-regions.json"))
 var sheet="regional" if REGIONS.has(title) else "buildings"
 var index:int=REGIONS.get(title,0) if sheet=="regional" else TOWN.get(title,0)
 if title in ["Fire","Blacksmith"]:sheet="entry-doors";index=0 if title=="Fire" else 1
 # Keep the original footprint and entrance alignment across artwork revisions.
 var region=bounds[sheet][index]
 var rect:Rect2=DETAILED.get(title,Rect2(region[0],region[1],region[2],region[3]))
 var path="res://world/overhead/"+("landmarks-detailed" if DETAILED.has(title) else sheet)+".png"
 var sprite=Sprite2D.new()
 sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 if area_art!=null:
  sprite.texture=area_art.region(path,rect)
 else:
  var texture=AtlasTexture.new()
  texture.region=rect;texture.atlas=load(path);texture.filter_clip=true
  sprite.texture=texture
 height=width*rect.size.y/rect.size.x
 sprite.self_modulate=Color("f6f3ea")
 sprite.centered=false
 sprite.use_parent_material=true
 sprite.transform=basis.affine_inverse()*Transform2D(0,Vector2(width,height)/rect.size,0,basis*foot-Vector2(width*.5,height))
 sprite.z_as_relative=false;sprite.z_index=1000+int((basis*(origin+foot)).y*.1)-1
 sprite.set_meta("entrance",foot);sprite.set_meta("overhead_building",title)
 return sprite
