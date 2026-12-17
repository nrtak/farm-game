extends RefCounted

static var portrait_cache: Dictionary = {}
static var walk_cache: Dictionary = {}
const PORTRAITS := {
	"Aya": ["romance", 0, 6], "Hana": ["romance", 1, 6], "Mika": ["romance", 2, 6], "Yuta": ["romance", 3, 6], "Hiro": ["romance", 5, 6],
	"Shohei": ["town", 1, 4], "Akira": ["town", 2, 4], "Taro": ["town", 3, 4],
	"Kenji": ["shops", 1, 6], "Gen": ["shops", 2, 6], "Yumi": ["shops", 3, 6], "Jiro": ["shops", 4, 6], "Naomi": ["shops", 5, 6],
	"Sachiko": ["regions", 0, 6], "Kenta": ["regions", 1, 6], "Rei": ["regions", 3, 6], "Masao": ["regions", 4, 6],
	"Ren": ["onsen", 0, 5], "Renji": ["onsen", 3, 5], "Midori": ["onsen", 4, 5],
	"Ken": ["wardrobe", 0, 6], "Seira": ["wardrobe", 1, 6], "Keiko": ["wardrobe", 2, 6], "Emi": ["wardrobe", 3, 6], "Chanel": ["wardrobe", 4, 6], "David": ["wardrobe", 5, 6],
	"Haruka": ["haruka", 0, 1]
}

static func canonical_name(person: String) -> String:
	return "Haruka" if person == "Yoshi" else person

static func walk(person: String) -> Texture2D:
	person = canonical_name(person)
	if walk_cache.has(person): return walk_cache[person]
	var path := "res://assets/characters/walk-%s-v2.png" % person.to_lower()
	if not ResourceLoader.exists(path):
		var old := "yoshi" if person == "Haruka" else person.to_lower()
		path = "res://assets/npc-%s-walk.png" % old
		if not ResourceLoader.exists(path): path = "res://assets/npc-%s-walk-v1.png" % old
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if texture and texture.resource_path.contains("/characters/") and PORTRAITS.has(person):
		texture=pack_walk(person,texture)
	# Picker previews and the active farmer own their original sheets directly.
	if person not in ["boy","girl"]:walk_cache[person] = texture
	return texture

# Resident sheets are mostly empty. Cache just their animation rectangles,
# with one pixel on every side for linear sampling. The farmer picker uses
# the entire original sheet, and GPU-only textures retain their normal path.
static func pack_walk(person:String,texture:Texture2D)->Texture2D:
	var entry=preload("res://Npc.gd").walk_entry(person)
	if entry.is_empty():return texture
	var image=preload("res://RuntimeArt.gd").readable_image(texture)
	if image==null:return texture
	var ratio=texture.get_size()/Vector2(entry.width,entry.height)
	var frames:Array[Rect2]=[]
	var pieces:Array[Rect2i]=[]
	var width=0
	var packed_width=0
	var stride=0
	for i in entry.regions.size():
		if i%4==0:width=0
		var v=entry.regions[i]
		var frame=Rect2(Vector2(v[0],v[1])*ratio,Vector2(v[2],v[3])*ratio)
		var origin=Vector2i(frame.position.floor())-Vector2i.ONE
		var extent=Vector2i(frame.end.ceil())+Vector2i.ONE
		pieces.append(Rect2i(origin,extent-origin))
		frames.append(Rect2(frame.position-Vector2(origin)+Vector2(width,0),frame.size))
		width+=extent.x-origin.x
		packed_width=maxi(packed_width,width)
		stride=maxi(stride,extent.y-origin.y)
	var atlas=Image.create(packed_width,stride*4,false,image.get_format())
	for i in frames.size():
		frames[i].position.y+=stride*(i/4)
		var point=Vector2i(frames[i].position.floor())-Vector2i.ONE
		atlas.blit_rect(image,pieces[i],point)
	var result=ImageTexture.create_from_image(atlas)
	result.set_meta("walk_frames",frames)
	result.set_meta("walk_ratio",ratio)
	return result

static func portrait(person: String, standing:bool=false) -> Texture2D:
	if person in ["Nao","Sota","Rin","Jun"]:return preload("res://SchoolLife.gd").portrait(person)
	person = canonical_name(person)
	var key=person+"/standing" if standing else person
	if portrait_cache.has(key): return portrait_cache[key]
	if not standing and person in ["Mika","Seira"]:
		var single:Texture2D=load("res://assets/characters/portrait-"+person.to_lower()+"-v3.png")
		portrait_cache[person]=single
		return single
	if not PORTRAITS.has(person): return null
	var info: Array = PORTRAITS[person]
	var source := Image.new()
	var bytes := FileAccess.get_file_as_bytes("res://data/portraits/"+str(info[0])+".bin")
	if source.load_png_from_buffer(bytes)!=OK: return null
	if source==null: return null
	var cuts: Array = {
		"wardrobe":[0.0,0.219,0.35,0.495,0.659,0.787,1.0],
		"town":[0.0,0.238,0.515,0.716,1.0],
		"romance":[0.0,0.165,0.319,0.466,0.65,0.824,1.0],
		"shops":[0.0,0.159,0.317,0.5,0.637,0.839,1.0],
		"regions":[0.0,0.1775,0.35,0.489,0.637,0.826,1.0],
		"onsen":[0.018,0.23,0.39,0.593,0.805,0.98],
		"haruka":[0.0,1.0]
	}[info[0]]
	var left:=int(cuts[int(info[1])]*source.get_width())
	var right:=int(cuts[int(info[1])+1]*source.get_width())
	# Figures on some rows overlap in X. Include their widest point before
	# removing disconnected pieces of neighbouring artwork.
	match person:
		"Midori": left=1339
		"Yuta": left=775
		"Kenji": right=544
		"Gen": left=526
		"Yumi": left=830
		"Naomi": left=1389
		"Keiko": left=578
	# The journal uses close portraits. Dialogue shows the complete standing
	# figure, including footwear. The connected-component pass drops captions.
	if standing:
		match person:
			"Mika":right=792
			"Seira":left=344;right=631
			"Keiko":right=836
			"Kenta":right=581
			"Gen":right=838
	var height=source.get_height() if standing else int(source.get_height()*.61)
	var image:=source.get_region(Rect2i(left,0,right-left,height))
	image.convert(Image.FORMAT_RGBA8)
	clear_connected_background(image)
	# Follow the edges of sleeves where adjacent figures actually touch.
	# Coordinates are measured on the original sheets, before framing.
	match person:
		"Kenji","Gen":
			separate(image,left,[Vector2i(527,308),Vector2i(530,353),Vector2i(536,389),Vector2i(544,414)],person=="Gen")
		"Keiko","Seira":
			separate(image,left,[Vector2i(578,330),Vector2i(593,371),Vector2i(606,402),Vector2i(612,425)],person=="Keiko")
		"Mika":
			separate(image,left,[Vector2i(775,397),Vector2i(788,425),Vector2i(790,444),Vector2i(780,460)],false)
		"Yuta":
			separate(image,left,[Vector2i(775,397),Vector2i(788,425),Vector2i(790,444),Vector2i(780,460)],true)
	if person=="Naomi":clear_naomi_backdrop(image)
	keep_main_figure(image)
	var bounds := image.get_used_rect()
	if bounds.has_area():
		var framed := Image.create(bounds.size.x+24,bounds.size.y+24,false,Image.FORMAT_RGBA8)
		framed.fill(Color.TRANSPARENT)
		framed.blit_rect(image,bounds,Vector2i(12,12))
		image = framed
	# Preserve fine outlines as portraits scale down to dialogue and journal sizes.
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	portrait_cache[key] = result
	return result

# The shop sheet has pale green paper inside closed locks of hair and
# between Naomi's sleeve and apron. The outer flood fill can't reach it.
static func clear_naomi_backdrop(image:Image)->void:
	for y in range(110,mini(463,image.get_height())):
		for x in range(image.get_width()):
			if y<302 and x>52 and x<175:continue # eyes and face
			if y>=302 and x>44 and x<176:continue
			var c:=image.get_pixel(x,y)
			if c.a>0 and c.g>=c.r-0.05 and c.g>c.b and c.r-c.b<0.19 and c.g>0.37:
				image.set_pixel(x,y,Color.TRANSPARENT)
	# Drop the light matte left at antialiased edges, retaining the ink.
	var mask:=image.duplicate() as Image
	for y in range(1,image.get_height()-1):
		for x in range(1,image.get_width()-1):
			var c:=mask.get_pixel(x,y)
			if c.a==0 or c.g<0.27:continue
			if mask.get_pixel(x-1,y).a==0 or mask.get_pixel(x+1,y).a==0 or mask.get_pixel(x,y-1).a==0 or mask.get_pixel(x,y+1).a==0:
				image.set_pixel(x,y,Color.TRANSPARENT)

static func separate(image:Image,left:int,points:Array[Vector2i],keep_right:bool)->void:
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		for y in range(a.y,b.y):
			var cut=roundi(lerpf(a.x,b.x,float(y-a.y)/(b.y-a.y)))-left
			if cut<=0 or cut>=image.get_width():continue
			var start=0 if keep_right else cut
			var end=cut if keep_right else image.get_width()
			image.fill_rect(Rect2i(start,y,end-start,1),Color.TRANSPARENT)

static func is_paper(color: Color) -> bool:
	return minf(color.r, minf(color.g, color.b)) > 0.57 and color.g >= color.r - 0.025 and color.g >= color.b - 0.025 and maxf(color.r, maxf(color.g, color.b)) - minf(color.r, minf(color.g, color.b)) < 0.25

static func clear_connected_background(image: Image) -> void:
	if image==null or image.is_empty(): return
	var width := image.get_width()
	var height := image.get_height()
	var seen := PackedByteArray()
	seen.resize(width * height)
	var pending := PackedInt32Array()
	for x in range(width): pending.append(x); pending.append((height - 1) * width + x)
	for y in range(height): pending.append(y * width); pending.append(y * width + width - 1)
	var cursor := 0
	while cursor < pending.size():
		var index := pending[cursor]
		cursor += 1
		if seen[index]: continue
		seen[index] = 1
		var x := index % width
		var y := int(index / width)
		var color := image.get_pixel(x, y)
		if not is_paper(color): continue
		color.a = 0
		image.set_pixel(x, y, color)
		if x > 0 and not seen[index - 1]: pending.append(index - 1)
		if x < width - 1 and not seen[index + 1]: pending.append(index + 1)
		if y > 0 and not seen[index - width]: pending.append(index - width)
		if y < height - 1 and not seen[index + width]: pending.append(index + width)

static func keep_main_figure(image: Image) -> void:
	# Remove disconnected pieces of neighbouring figures at atlas boundaries.
	var width:=image.get_width()
	var height:=image.get_height()
	var seen:=PackedByteArray()
	seen.resize(width*height)
	var largest:=PackedInt32Array()
	for seed in range(width*height):
		if seen[seed] or image.get_pixel(seed%width,int(seed/width)).a<0.1: continue
		var component:=PackedInt32Array([seed])
		seen[seed]=1
		var cursor:=0
		while cursor<component.size():
			var index:=component[cursor]
			cursor+=1
			var x:=index%width
			var y:=int(index/width)
			for next in [index-1 if x>0 else -1,index+1 if x<width-1 else -1,index-width if y>0 else -1,index+width if y<height-1 else -1]:
				if next<0 or seen[next]: continue
				seen[next]=1
				if image.get_pixel(next%width,int(next/width)).a>=0.1: component.append(next)
		if component.size()>largest.size(): largest=component
	var keep:=PackedByteArray()
	keep.resize(width*height)
	for index in largest: keep[index]=1
	for index in range(width*height):
		if not keep[index]: image.set_pixel(index%width,int(index/width),Color.TRANSPARENT)
