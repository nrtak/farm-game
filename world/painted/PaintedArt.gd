extends RefCounted
# Original generated PNGs are unchanged. Native atlas regions isolate each prop.
static var regions:Dictionary={}
static var sheets:Dictionary={}
static var textures:Dictionary={}
static var images:Dictionary={}
static func release_room():
 # Outdoor steps share the stone floor. Keep that material while releasing room atlases.
 for cache in [textures,sheets]:
  for key in cache.keys():
   if key.begins_with("coastal-painted") or key.begins_with("interior-") or key.begins_with("workshop-machines"):
    cache.erase(key)
static func sheet(name:String)->Texture2D:
 if not sheets.has(name):sheets[name]=load("res://world/painted/"+name+".png")
 return sheets[name]
static func region(name:String,index:int)->Rect2:
 if regions.is_empty():regions=JSON.parse_string(FileAccess.get_file_as_string("res://world/painted/regions.json"))
 var r=regions[name][index];return Rect2(r[0],r[1],r[2],r[3])
static func texture(name:String,index:int=0,east:bool=false)->Texture2D:
 var turned={5:0,11:1,14:2,10:3,15:5}
 if name=="interior-special" and east and turned.has(index):
  name="interior-overhead-special-east";index=turned[index]
 if name in ["interior-north","interior-east","interior-special"]:name=name.replace("interior-","interior-overhead-")
 var key=name+str(index)
 if not textures.has(key):
  var atlas=AtlasTexture.new();atlas.atlas=sheet(name);atlas.region=region(name,index);atlas.filter_clip=true;textures[key]=atlas
 return textures[key]
static func material_texture(name:String)->Texture2D:
 var source={"grass":"res://world/overhead/painted-grass.png","earth":"res://world/overhead/painted-earth.png","water":"res://world/overhead/painted-water.png"}
 if name in ["material-wood-floor","material-timber-wall"]:name+="-v2"
 var path=source.get(name,"res://world/painted/"+name+".png")
 if not sheets.has(path):sheets[path]=load(path)
 return sheets[path]
static func source_image(name:String)->Image:
 if not images.has(name):
  var image=material_texture(name).get_image()
  if image!=null and image.is_compressed():image.decompress()
  images[name]=image
 return images[name]
static func create(name:String,index:int,foot:Vector2,basis:Transform2D,origin:Vector2,width:float,east:bool=false,area_art=null)->Sprite2D:
 var sprite=Sprite2D.new()
 sprite.texture=area_art.region("res://world/painted/"+name+".png",region(name,index)) if area_art!=null else texture(name,index,east)
 sprite.centered=false;sprite.use_parent_material=true
 var ratio=width/sprite.texture.get_width()
 var linear=Transform2D(Vector2(ratio,0),Vector2(0,ratio),Vector2.ZERO)
 var anchor=Vector2(sprite.texture.get_width()*.5,sprite.texture.get_height()*(1.0 if name=="world-greenhouse" else .96))
 linear.origin=basis*foot-linear*anchor
 sprite.transform=basis.affine_inverse()*linear
 sprite.z_as_relative=false;sprite.z_index=1000+int((basis*(origin+foot)).y*.1)
 sprite.set_meta("painted_art",name);sprite.set_meta("art_index",index);sprite.set_meta("art_foot",foot)
 if name.begins_with("interior-"):sprite.set_meta("facing","east" if east else "north")
 return sprite
const MEADOW_TONE := Color(0.46,0.56,0.27,0.38)
static func fill(canvas:CanvasItem,poly:PackedVector2Array,name:String,tile_size:float=500.0,tint:Color=Color.WHITE,origin:Vector2=Vector2.ZERO):
 var uv=PackedVector2Array()
 for p in poly:uv.append((p+origin)/tile_size)
 canvas.draw_polygon(poly,PackedColorArray([tint]),uv,material_texture(name))
 if name=="grass":canvas.draw_colored_polygon(poly,MEADOW_TONE)
static func draw_floor(canvas:CanvasItem,room:String,r:Rect2):
 var stone=room in ["Mine","Blacksmith","Fire Station","Tea Processing Shed","Clinic","Veterinarian","Restaurant","Café","Greenhouse","Onsen Resort"]
 var tint=Color.WHITE
 if room=="Mine":tint=Color(.46,.51,.50)
 elif room=="Blacksmith":tint=Color(.70,.72,.65)
 elif room=="Barn":tint=Color(.84,.78,.65)
 elif room=="Clinic":tint=Color(.80,.94,.96)
 elif room=="Veterinarian":tint=Color(.88,.98,.87)
 elif room=="Onsen Resort":tint=Color(.75,.86,.81)
 elif room=="Fire Station":tint=Color(.83,.79,.74)
 elif room=="Archive":tint=Color(.88,.76,.65)
 elif room=="Fishing Shop" or room=="Harbor Homes":tint=Color(.84,.88,.86)
 elif room=="Shrine Residence" or room=="Tea Farmhouse":tint=Color(.91,.92,.78)
 var poly=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
 # The floor plan is foreshortened. Sample the painted tile at one density on both axes.
 var uv=PackedVector2Array()
 for point in poly:uv.append(canvas.B.basis_xform(point)/320.0)
 canvas.draw_polygon(poly,PackedColorArray([tint]),uv,material_texture("material-stone-floor" if stone else "material-wood-floor"))
static func draw_wall(canvas:CanvasItem,a:Vector2,b:Vector2,rise:Vector2,timber:bool,tint:Color):
 var poly=PackedVector2Array([a,b,b+rise,a+rise]);var length=a.distance_to(b)/500.0
 var uv=PackedVector2Array([Vector2(0,1),Vector2(length,1),Vector2(length,0),Vector2.ZERO])
 var color=Color.WHITE if timber else tint.lightened(.13)
 canvas.draw_polygon(poly,PackedColorArray([color]),uv,material_texture("material-timber-wall" if timber else "material-plaster-wall"))
static func greenhouse_bed(canvas:CanvasItem,p:Vector2,basis:Transform2D):
 var r=Rect2(p-Vector2(43,36),Vector2(86,72));var lift=basis.affine_inverse()*Vector2(0,-7)
 var a=Vector2(r.position.x,r.end.y);var b=r.end
 fill(canvas,PackedVector2Array([a,b,b+lift,a+lift]),"material-timber-wall",220.0,Color(.72,.66,.52))
 var top=PackedVector2Array([r.position+lift,Vector2(r.end.x,r.position.y)+lift,r.end+lift,Vector2(r.position.x,r.end.y)+lift])
 fill(canvas,top,"material-wood-floor",270.0,Color(.92,.84,.69))
 var inner=r.grow(-5)
 fill(canvas,PackedVector2Array([inner.position+lift,Vector2(inner.end.x,inner.position.y)+lift,inner.end+lift,Vector2(inner.position.x,inner.end.y)+lift]),"earth",350.0,Color(.58,.49,.36))
