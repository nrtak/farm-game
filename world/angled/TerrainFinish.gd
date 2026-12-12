extends RefCounted
# Shared, world-anchored ground tones. Decorative only: routes and collisions stay unchanged.
static var tones:Texture2D
static var soil_tones:Texture2D
static var water_tones:Texture2D
static func water_texture()->Texture2D:
 return preload("res://world/painted/PaintedArt.gd").material_texture("water")
static func water(canvas:CanvasItem,poly:PackedVector2Array,origin:Vector2=Vector2.ZERO):
 var uv=PackedVector2Array()
 for p in poly:uv.append((p+origin)/380.0)
 canvas.draw_polygon(poly,PackedColorArray([Color.WHITE]),uv,water_texture())
static func shore_water(canvas:CanvasItem,poly:PackedVector2Array,origin:Vector2=Vector2.ZERO):
 water(canvas,poly,origin)
 shoreline(canvas,poly,origin,false)
 # Sparse glints stay away from the shore's shallow band.
 for y in range(30,1200,57):
  for x in range(20,1600,90):
   var p=Vector2(x+sin(y)*20,y)
   if Geometry2D.is_point_in_polygon(p,poly):canvas.draw_line(p,p+Vector2(27,0),Color(.8,.95,.94,.20),2,true)
static var shore_cache:Dictionary={}
static func shoreline(canvas:CanvasItem,outline:PackedVector2Array,origin:Vector2=Vector2.ZERO,beach:bool=false,open_bank:bool=false):
 if outline.size()<2:return
 var key=str(hash(outline))+str(origin)+str(beach)+str(open_bank)
 if not shore_cache.has(key):shore_cache[key]=shore_samples(outline,origin,beach,open_bank)
 var samples=shore_cache[key]
 # Vertex colors interpolate smoothly across the whole shallow bank.
 canvas.draw_mesh(samples.mesh,null)
 if beach:
  # Soft, overlapping surf strokes leave gaps and never trace a hard white border.
  for start in range(0,samples.points.size()-1,19):
   var stroke=PackedVector2Array();var outer=PackedVector2Array()
   for j in range(start,mini(start+13,samples.points.size())):
    var p:Vector2=samples.points[j];var n:Vector2=samples.normals[j];var w=p+origin
    var drift=sin(w.x*.013+w.y*.017)*7
    stroke.append(p+n*(19+drift));outer.append(p+n*(72+drift*1.5))
   if stroke.size()>1:
    canvas.draw_polyline(stroke,Color(.87,.96,.91,.12),7,true)
    canvas.draw_polyline(stroke,Color(.96,.98,.92,.35),1.8,true)
    canvas.draw_polyline(outer,Color(.90,.97,.94,.12),2.2,true)
  return
 for i in range(samples.points.size()-1):
  var p:Vector2=samples.points[i];var normal:Vector2=samples.normals[i]
  var world=p+origin
  var hash_value=sin(world.x*12.9898+world.y*78.233)*43758.5453
  var random=hash_value-floor(hash_value)
  if random>.38:
   var center=p+normal*(-5+random*8)
   var radius=3.5+random*5.5
   var rock=PackedVector2Array()
   for n in range(6):
    var angle=TAU*n/6.0
    rock.append(center+Vector2(cos(angle)*radius,sin(angle)*radius*.72)*(1.0+sin(n*7+hash_value)*.16))
   var shadow=PackedVector2Array()
   for point in rock:shadow.append(point+Vector2(1.7,2))
   canvas.draw_colored_polygon(shadow,Color(.25,.34,.25,.45))
   var tone=Color("788574").lerp(Color("b2af8d"),random)
   canvas.draw_colored_polygon(rock,tone)
   canvas.draw_line(rock[3],rock[4],tone.lightened(.20),1.3,true)
   if random>.82:
    var tuft=p-normal*17
    canvas.draw_line(tuft,tuft+Vector2(-3,-6),Color("6a8b47"),1.3,true)
    canvas.draw_line(tuft+Vector2(2,0),tuft+Vector2(3,-7),Color("a4b768"),1.3,true)
static func shore_samples(outline:PackedVector2Array,origin:Vector2,beach:bool,open_bank:bool=false)->Dictionary:
 var open=beach or open_bank
 var area=0.0
 for i in range(outline.size()):area+=outline[i].cross(outline[(i+1)%outline.size()])
 var inward=-1.0 if open or area>0 else 1.0
 var normals=PackedVector2Array()
 for i in range(outline.size()):
  var before=outline[maxi(0,i-1)] if open else outline[posmod(i-1,outline.size())]
  var after=outline[mini(outline.size()-1,i+1)] if open else outline[(i+1)%outline.size()]
  var incoming=(outline[i]-before).normalized().orthogonal()*inward
  var outgoing=(after-outline[i]).normalized().orthogonal()*inward
  normals.append((incoming+outgoing).normalized())
 var points=PackedVector2Array();var directions=PackedVector2Array()
 var noise=noise_at(971,.009) if beach else noise_at(970,.037)
 var segments=outline.size()-1 if open else outline.size()
 for i in range(segments):
  var next=(i+1)%outline.size()
  var length=outline[i].distance_to(outline[next]);var count=maxi(1,int(ceil(length/(6.0 if beach else 12.0))))
  for step in range(count):
   var t=float(step)/count
   var p=outline[i].lerp(outline[next],t)
   var normal=normals[i].lerp(normals[next],t).normalized()
   var wave=(noise.get_noise_2dv(p+origin)*7+sin((p.x+origin.x)*.02+(p.y+origin.y)*.015)*1.7) if beach else noise.get_noise_2dv(p+origin)*12+sin((p.x+origin.x)*.21+(p.y+origin.y)*.17)*1.7
   points.append(p+normal*wave);directions.append(normal)
 if open:
  points.append(outline[-1]);directions.append(normals[-1])
 else:
  points.append(points[0]);directions.append(directions[0])
 var offsets=[-27.0,-14.0,-5.0,5.0,19.0,43.0,68.0]
 var colors=[Color(.45,.57,.29,0),Color(.40,.49,.29,.25),Color(.52,.59,.40,.65),Color(.64,.77,.68,.72),Color(.47,.70,.67,.48),Color(.38,.64,.67,.18),Color(.35,.62,.67,0)]
 if beach:
  offsets=[-130.0,-90.0,-55.0,-20.0,0.0,25.0,60.0,100.0,155.0]
  colors=[Color(.75,.64,.43,0),Color(.69,.60,.42,.08),Color(.60,.55,.42,.20),Color(.56,.61,.48,.30),Color(.56,.72,.60,.40),Color(.48,.78,.73,.42),Color(.36,.73,.75,.32),Color(.30,.68,.73,.14),Color(.29,.64,.70,0)]
 var vertices=PackedVector3Array();var shades=PackedColorArray();var indices=PackedInt32Array()
 for i in range(points.size()):
  for j in range(offsets.size()):
   var point=points[i]+directions[i]*offsets[j]
   vertices.append(Vector3(point.x,point.y,0));shades.append(colors[j])
 for i in range(points.size()-1):
  for j in range(offsets.size()-1):
   var a=i*offsets.size()+j;var b=a+offsets.size()
   indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
 var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=shades;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return {"points":points,"normals":directions,"mesh":mesh}
static func texture() -> Texture2D:
 if tones==null:
  var noise=FastNoiseLite.new();noise.seed=307;noise.frequency=.035;noise.fractal_octaves=3
  var source=noise.get_seamless_image(128,128)
  var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
  for y in range(128):
   for x in range(128):
    var n=source.get_pixel(x,y).r
    image.set_pixel(x,y,Color(.22,.32,.12,.24*(.5-n)*2) if n<.5 else Color(.87,.80,.43,.20*(n-.5)*2))
  tones=ImageTexture.create_from_image(image)
 return tones
static func shade(canvas:CanvasItem,polygon:PackedVector2Array,origin:Vector2=Vector2.ZERO):
 var uv=PackedVector2Array()
 for p in polygon:uv.append((p+origin)/720.0)
 canvas.draw_polygon(polygon,PackedColorArray([Color.WHITE]),uv,texture())
static func soil_texture() -> Texture2D:
 if soil_tones==null:
  var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
  # Broad periodic gradients avoid high-frequency patches and visible tiling seams.
  var shade=Color("c4aa7e");var light=Color("ddc79f")
  for y in range(128):
   for x in range(128):
    var u=TAU*float(x)/128.0;var v=TAU*float(y)/128.0
    var blend=.5+.22*sin(u+.5*sin(v))+.16*cos(v+.4*cos(u))+.08*sin(u+v)
    image.set_pixel(x,y,shade.lerp(light,clampf(blend,0,1)))
  soil_tones=ImageTexture.create_from_image(image)
 return soil_tones
static func rounded(poly:PackedVector2Array) -> PackedVector2Array:
 var result=poly
 for iteration in range(3):
  var next=PackedVector2Array()
  for i in range(result.size()):
   var a=result[i];var b=result[(i+1)%result.size()]
   var amount=minf(.25,48.0/maxf(1,a.distance_to(b)))
   next.append(a.lerp(b,amount));next.append(a.lerp(b,1-amount))
  result=next
 return result
# The same world coordinates drive both sides of every former area boundary.
# Bake each surface once; ordinary redraws only draw the cached texture.
static var natural_surfaces:Dictionary={}
static var meadow_tones:Texture2D
const GRAIN=2.0
const FINISH_REVISION="painted-world-v2"
static func noise_at(seed_value:int,frequency:float)->FastNoiseLite:
 var noise=FastNoiseLite.new();noise.seed=seed_value;noise.frequency=frequency
 noise.fractal_octaves=3;noise.fractal_gain=.52
 return noise
static func meadow_texture()->Texture2D:
 if meadow_tones==null:
  if ResourceLoader.exists("res://world/terrain/meadow-v3.png"):
   meadow_tones=load("res://world/terrain/meadow-v3.png");return meadow_tones
  var broad=noise_at(871,.016);var detail=noise_at(129,.11)
  var source=broad.get_seamless_image(512,512);var grain=detail.get_seamless_image(512,512)
  var image=Image.create(512,512,false,Image.FORMAT_RGBA8)
  for y in range(512):
   for x in range(512):
    var patch=source.get_pixel(x,y).r;var fleck=grain.get_pixel(x,y).r
    var dry=smoothstep(.48,.76,patch)
    var c=Color("799c50").lerp(Color("b5b173"),dry*.72)
    c=c.lightened((fleck-.5)*.14) if fleck>.5 else c.darkened((.5-fleck)*.12)
    c.a=.52;image.set_pixel(x,y,c)
  meadow_tones=ImageTexture.create_from_image(image)
  if OS.get_environment("FARM_BAKE_TERRAIN")=="1":image.save_png("res://world/terrain/meadow-v3.png")
 return meadow_tones
static func grass_variation(canvas:CanvasItem,poly:PackedVector2Array,origin:Vector2=Vector2.ZERO):
 preload("res://world/painted/PaintedArt.gd").fill(canvas,poly,"grass",400.0,Color.WHITE,origin)
static func dirt(canvas:CanvasItem,poly:PackedVector2Array,origin:Vector2=Vector2.ZERO):
 natural(canvas,poly,origin,"dirt")
static func natural(canvas:CanvasItem,poly:PackedVector2Array,origin:Vector2=Vector2.ZERO,kind:String="dirt",coast:PackedVector2Array=PackedVector2Array()):
 if poly.size()<3:return
 var key=(str(hash(poly))+str(origin)+kind+FINISH_REVISION+(str(hash(coast))+"soft-coast-v3" if not coast.is_empty() else "")).sha256_text().substr(0,20)
 if not natural_surfaces.has(key):
  var file="res://world/terrain/ground-"+key+".png"
  if ResourceLoader.exists(file):natural_surfaces[key]={"bounds":surface_bounds(poly,kind),"texture":load(file)}
  else:
   natural_surfaces[key]=bake_surface(poly,origin,kind,coast)
   if OS.get_environment("FARM_BAKE_TERRAIN")=="1":natural_surfaces[key].texture.get_image().save_png(file)
 var surface=natural_surfaces[key]
 canvas.draw_texture_rect(surface.texture,surface.bounds,false)
static func surface_bounds(poly:PackedVector2Array,kind:String)->Rect2:
 var feather=140.0 if kind=="sand" else (42.0 if kind=="field" else 94.0)
 var bounds=Rect2(poly[0],Vector2.ZERO)
 for point in poly:bounds=bounds.expand(point)
 bounds=bounds.grow(feather)
 bounds.position=(bounds.position/GRAIN).floor()*GRAIN
 bounds.size=(bounds.size/GRAIN).ceil()*GRAIN+Vector2.ONE*GRAIN
 return bounds
static func bake_surface(poly:PackedVector2Array,origin:Vector2,kind:String,coast:PackedVector2Array)->Dictionary:
 var feather=140.0 if kind=="sand" else (42.0 if kind=="field" else 94.0)
 var bounds=surface_bounds(poly,kind)
 var width=int(bounds.size.x/GRAIN);var height=int(bounds.size.y/GRAIN)
 var count=width*height
 var inside=PackedByteArray();inside.resize(count)
 # Scanline fill is linear in the image area, even for merged world-spanning roads.
 for y in range(height):
  var scan_y=bounds.position.y+(y+.5)*GRAIN
  var crossings:Array[float]=[]
  for i in range(poly.size()):
   var a=poly[i];var b=poly[(i+1)%poly.size()]
   if (a.y>scan_y)!=(b.y>scan_y):crossings.append(a.x+(scan_y-a.y)*(b.x-a.x)/(b.y-a.y))
  crossings.sort()
  for i in range(0,crossings.size()-1,2):
   var left=clampi(int(ceil((crossings[i]-bounds.position.x)/GRAIN-.5)),0,width)
   var right=clampi(int(ceil((crossings[i+1]-bounds.position.x)/GRAIN-.5)),0,width)
   for x in range(left,right):inside[y*width+x]=1
 var distance=PackedFloat32Array();distance.resize(count);distance.fill(10000.0)
 for y in range(1,height-1):
  for x in range(1,width-1):
   var i=y*width+x;var v=inside[i]
   if v!=inside[i-1] or v!=inside[i+1] or v!=inside[i-width] or v!=inside[i+width]:distance[i]=0.0
 for y in range(1,height):
  for x in range(1,width-1):
   var i=y*width+x
   distance[i]=minf(distance[i],minf(distance[i-1]+1.0,minf(distance[i-width]+1.0,minf(distance[i-width-1]+1.414214,distance[i-width+1]+1.414214))))
 for y in range(height-2,-1,-1):
  for x in range(width-2,0,-1):
   var i=y*width+x
   distance[i]=minf(distance[i],minf(distance[i+1]+1.0,minf(distance[i+width]+1.0,minf(distance[i+width-1]+1.414214,distance[i+width+1]+1.414214))))
 var broad=noise_at(307,.008);var clumps=noise_at(713,.034);var fine=noise_at(119,.29)
 var image=Image.create(width,height,false,Image.FORMAT_RGBA8)
 var dark=Color("b99d70");var light=Color("d4bb8e")
 var painted=preload("res://world/painted/PaintedArt.gd").source_image("material-sand" if kind=="sand" else "earth")
 if kind=="sand":dark=Color("c8b781");light=Color("e5d6a6")
 elif kind=="field":dark=Color("8f7049");light=Color("ac8b5b")
 for y in range(height):
  for x in range(width):
   var i=y*width+x
   var signed_distance=distance[i]*GRAIN*(1.0 if inside[i] else -1.0)
   if signed_distance< -feather:continue
   var world=bounds.position+Vector2(x+.5,y+.5)*GRAIN+origin
   var n=broad.get_noise_2dv(world);var clump=clumps.get_noise_2dv(world);var grit=fine.get_noise_2dv(world)
   # Irregular fingers, surviving grass islands and tiny earth flecks. The
   # narrow coverage threshold keeps individual clumps crisp through the blend.
   var edge=signed_distance/(feather*.90)+n*.95+clump*1.25+grit*.18
   var alpha=smoothstep(-.35,.35,edge)
   if kind=="sand" and not coast.is_empty():
    var local=world-origin
    # Crossfade the sand itself, not only a thin line painted over a hard cut.
    if Geometry2D.is_point_in_polygon(local,coast) or local.x<1600 or local.y>1050+(local.x-1600)*.57:
     alpha=smoothstep(-45.0,70.0,signed_distance+n*8+clump*3)
   if alpha<=0.0:continue
   var tone=clampf(.52+n*.42+clump*.24+grit*.58,0,1)
   var color=dark.lerp(light,tone)
   if kind!="field":
    var shoulder=(1.0-smoothstep(0,feather,signed_distance))*.22
    color=color.lerp(Color("b0ad70") if kind=="dirt" else Color("c1bc84"),shoulder)
   if painted!=null:
    var tx=posmod(int(floor(world.x/500.0*painted.get_width())),painted.get_width())
    var ty=posmod(int(floor(world.y/500.0*painted.get_height())),painted.get_height())
    color=painted.get_pixel(tx,ty)
    if kind=="field":color=color.darkened(.34)
    else:color=color.darkened(maxf(0,(.5-tone)*.10))
   color.a=alpha;image.set_pixel(x,y,color)
 return {"bounds":bounds,"texture":ImageTexture.create_from_image(image)}



# Low ground cover is painted before paths, water, and cultivated beds. It never
# creates collision or covers crops. Broad clusters leave deliberate quiet areas.
static func meadow(canvas:CanvasItem,bounds:Rect2,origin:Vector2=Vector2.ZERO):
 var rng=RandomNumberGenerator.new();rng.seed=4187
 for i in range(int(bounds.get_area()/5000)):
  var p=bounds.position+Vector2(rng.randf()*bounds.size.x,rng.randf()*bounds.size.y)
  var world=p+origin
  var patch=sin(world.x*.008+sin(world.y*.005))*cos(world.y*.009)
  if patch<.35:continue
  var radius=rng.randf_range(9,24)
  canvas.draw_circle(p,radius,Color(.31,.43,.17,.065))
  for blade in range(3):
   var root=p+Vector2(rng.randf_range(-12,12),rng.randf_range(-8,8))
   canvas.draw_line(root,root+Vector2(-3,-6),Color(.32,.46,.20,.48),1.5,true)
   canvas.draw_line(root,root+Vector2(2,-9),Color(.66,.74,.36,.58),1.5,true)
  if patch>.58:
   for bloom in range(3):
    var flower=p+Vector2(rng.randf_range(-15,15),rng.randf_range(-9,9))
    canvas.draw_circle(flower,2.6,Color("eee1b0") if i%3 else Color("d4b2c1"))
    canvas.draw_circle(flower,1,Color("bba05c"))
  elif i%9==0:
   canvas.draw_line(p,p+Vector2(9,3),Color(.43,.40,.27,.40),3,true)
   canvas.draw_line(p+Vector2(1,-1),p+Vector2(7,1),Color(.77,.74,.52,.65),1,true)

# Uneven timber ends, exposed supports and sand in the joints make a real landing.
static func timber(canvas:CanvasItem,a:Vector2,b:Vector2,width:float,origin:Vector2=Vector2.ZERO):
 var direction=(b-a).normalized();var side=direction.orthogonal();var length=a.distance_to(b)
 var count=maxi(1,int(round(length/18.0)))
 var step=length/count
 for i in range(count):
  var p=a+direction*(i*step)
  var wear=.5+.5*sin((p.x+origin.x)*.19+(p.y+origin.y)*.37)
  var edge_distance=minf(i,count-1-i)
  var half=width*.5+wear*7-maxf(0,2-edge_distance)*4
  if length<100:half=width*.5-i*3+wear*2
  var span=maxf(2.0,step-1.2)
  var shape=PackedVector2Array([p-side*(half-2-wear*3),p+side*half,p+direction*span+side*(half-1-wear*2),p+direction*(span-wear)-side*(half-1)])
  canvas.draw_colored_polygon(PackedVector2Array([p-side*half,p+side*half,p+direction*span+side*half+Vector2(0,5),p+direction*span-side*half+Vector2(0,5)]),Color(.28,.25,.18,.18))
  preload("res://world/painted/PaintedArt.gd").fill(canvas,shape,"material-wood-floor",320.0,Color(.91,.84,.72),origin)
  canvas.draw_line(p-side*(half-2),p+side*(half-2),Color(.89,.78,.57,.6),1.2,true)
  canvas.draw_line(p-direction*1+side*(half-4),p-direction*1-side*(half-4),Color(.32,.25,.17,.35),1.4,true)
  for edge in [-1,1]:
   var end=p+side*edge*(half-3)
   canvas.draw_circle(end,1.5,Color("645947"))
   if i%3==0:canvas.draw_line(end-direction*2,end+direction*3,Color("cfbc8b"),2,true)
  # Windblown sand covers irregular short sections of the edges, leaving the
  # central timber lane crisp. It is a surface detail, never a new collider.
  for edge_side in [-1,1]:
   var end=p+side*edge_side*half
   # Staggered flecks avoid the repeating translucent triangles of a solid overlay.
   for grain in range(9):
    var scatter=sin((i*79+grain*41+edge_side*17)*.713)
    var across=(grain+.5)*span/9.0
    var depth=(scatter+wear-.5)*7.0
    var spot=end+direction*across-side*edge_side*depth
    var tone=Color(.95,.78,.48,.45) if grain%2 else Color(.71,.49,.28,.38)
    canvas.draw_circle(spot,1.0+wear*.8+scatter*.55,tone)
  if i==0 or i==count-1:
   var end_direction=-direction if i==0 else direction
   var end=p if i==0 else p+direction*span
   for n in range(9):
    var offset=-half+float(n)/8*half*2
    var reach=5+8*(.5+.5*sin(offset*.23+p.x))
    var at=end+side*offset
    canvas.draw_line(at-end_direction*(reach*.6),at+end_direction*reach,Color(.84,.76,.55,.32),4,true)
