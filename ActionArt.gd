extends RefCounted
const SHEET=preload("res://assets/action-symbols.svg")
static var icons:Dictionary={}
static func symbol(index:int)->AtlasTexture:
	if not icons.has(index):
		var icon=AtlasTexture.new()
		icon.atlas=SHEET
		icon.region=Rect2(index*40,0,40,40)
		icon.filter_clip=true
		icons[index]=icon
	return icons[index]

static func service(index:int)->AtlasTexture:
	var key=100+index
	if not icons.has(key):
		var icon=AtlasTexture.new()
		icon.atlas=preload("res://assets/service-actions.svg")
		icon.region=Rect2(index*40,0,40,40)
		icon.filter_clip=true
		icons[key]=icon
	return icons[key]

static func icon_for(caption:String)->Texture2D:
	var label=caption.to_lower()
	if "onsen" in label or "soak" in label or label.begins_with("bath") or "hot spring" in label:return service(0)
	if "meal" in label or "lunch" in label or label.begins_with("café") or label.begins_with("restaurant") or label=="order food":return service(1)
	if label.begins_with("rest ") or label in ["rest","inn","mountain lodge"] or label.begins_with("inn ·") or label.begins_with("sleep"):return service(2)
	if label.begins_with("clinic") or label.begins_with("treatment"):return service(3)
	if label in ["catch!","cast","fish","fishing","cast line","reel in"]:return service(4)
	if label.begins_with("calendar"):return service(5)
	if caption in ["Town Notices","Read notices"]:return preload("res://assets/ui-town-info.svg")
	var word=caption.strip_edges().to_lower().get_slice(" ",0).get_slice("\n",0)
	match word:
		"talk","speak","discuss","chat","spend","ask","listen":return symbol(0)
		"enter","door","visit":return symbol(1)
		"give","gift","express","offer":return symbol(2)
		"pet","dog","feed","animals":return symbol(3)
		"ship","store","take","collect","shipping":return symbol(4)
		"plant","seed","seeds":return preload("res://assets/tool-seed.svg")
		"water","refill","watering":return preload("res://assets/tool-water.svg")
		"harvest","pick":return preload("res://assets/tool-harvest.svg")
		"back","return","close","cancel","leave":return symbol(6)
		"yes","choose","continue","done","accept":return symbol(7)
		"map","routes","explore","travel","trail":return preload("res://assets/ui-routes.svg")
		"bag","shop","buy","purchase","order","backpacks","tools","storage":return preload("res://assets/ui-bag.svg")
		"save":return preload("res://assets/ui-save.svg")
		"journal","records","library","guide","recipe","cook","read","lessons","notebook":return preload("res://assets/ui-guide.svg")
		"festival","requests","projects","calendar","town","notices":return preload("res://assets/ui-town-info.svg")
		"weather","forecast":return preload("res://assets/ui-sun.svg")
		"menu","settings":return preload("res://assets/ui-settings.svg")
	return symbol(5)

static func decorate(button:Button,caption:String):
	if caption.is_empty() or caption in ["‹","›","−","+"] or button.has_meta("item_art"):return
	var art=icon_for(caption)
	if button.icon!=art:
		button.icon=art
		button.add_theme_constant_override("icon_max_width",27)
