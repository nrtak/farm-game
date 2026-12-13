extends RefCounted
static var textures:Array=[]
static func create(index:int,foot:Vector2,basis:Transform2D,origin:Vector2,width:float)->Sprite2D:
 if textures.is_empty():
  var regions=JSON.parse_string(FileAccess.get_file_as_string("res://world/overhead/painted-garden-regions.json"))
  for r in regions:
   var texture=AtlasTexture.new();texture.atlas=load("res://world/overhead/painted-garden.png");texture.region=Rect2(r[0],r[1],r[2],r[3]);texture.filter_clip=true;textures.append(texture)
  var tree=AtlasTexture.new();tree.atlas=load("res://world/overhead/painted-leaf-tree.png");var scale=tree.atlas.get_size()/Vector2(1225,1284);tree.region=Rect2(Vector2(49,18)*scale,Vector2(1115,1222)*scale);tree.filter_clip=true;textures[0]=tree
 var sprite=Sprite2D.new();sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;sprite.texture=textures[index];sprite.centered=false;sprite.use_parent_material=true
 if index in [0,2,3]:
  sprite.add_to_group(&"wind_foliage")
 if index==0 and width>=75:sprite.add_to_group(&"mature_landscape_trees")
 var ratio=width/sprite.texture.get_width();var height=sprite.texture.get_height()*ratio
 sprite.transform=basis.affine_inverse()*Transform2D(0,Vector2.ONE*ratio,0,basis*foot-Vector2(width*.5,height*.96))
 sprite.z_as_relative=false;sprite.z_index=1000+int((basis*(origin+foot)).y*.1)
 return sprite
