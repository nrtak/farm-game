extends RefCounted
const ITEMS := ["Goat milk","Sea Bream","Tea packets","Tea leaves","Strawberry","Mackerel","Sardine","Turnip","Potato","Copper","Iron","Milk","Wool","Egg","Lumber","Cake","Cow","Sheep","Goat","Chicken","Feed","Backpack","Watering can","Pickaxe","Harvest tools","Meal"]
static func identify(text: String) -> String:
	var lower := text.to_lower()
	if "copper pick" in lower: return "Pickaxe"
	if "watering can" in lower: return "Watering can"
	for item in ITEMS:
		if item.to_lower() in lower: return item
	if "meal" in lower or "lunch" in lower: return "Meal"
	return ""
static func attach(button: Button, item: String) -> void:
	if item.is_empty() or item=="Meal": return
	button.set_meta("item_art",item)
	button.custom_minimum_size.y=maxf(button.custom_minimum_size.y,44)
	var icon=preload("res://ItemMoment.gd").new()
	icon.name="ItemArtwork"
	icon.show_caption=false
	icon.scale=Vector2.ONE*0.6
	button.add_child(icon)
	icon.show_item(item)
	button.resized.connect(func(): icon.position=Vector2(25,button.size.y/2))
	var style=button.get_theme_stylebox("normal").duplicate()
	style.content_margin_left=50
	button.add_theme_stylebox_override("normal",style)
# A manifest is read-only. Only the two actions belong in thumb navigation.
static func list_goods(f,column)->int:
	var daily=preload("res://EverydayLife.gd")
	var carried=daily.carried(f)
	carried.erase("Tea leaves") # Loose leaves must be packed before shipping.
	var kept=daily.state(f).protected
	var queued={"Tea packets":f.tea_shipping}
	for source in [f.shipping_queue,f.fish_shipping,f.ore_shipping,f.BarnLife.state(f).shipping]:
		queued.merge(source)
	var goods=carried.keys()
	for item in queued:
		if queued[item]>0 and not carried.has(item):goods.append(item)
	var ready=0
	var expected=0
	var pending=0
	f.limit_modal_width(874)
	f.dialogue_panel.get_child(0).offset_top=-380
	var grid=preload("res://MenuTiles.gd").grid(f,column,233)
	grid.get_parent().custom_minimum_size.y=83
	for item in goods:
		var count=int(carried.get(item,0))
		var sent=int(queued.get(item,0))
		var protected_goods=count>0 and kept.get(item,false)
		var price=daily.price(f,item)
		pending+=price*sent
		if not protected_goods:
			expected+=price*count
			ready+=count
		var card=PanelContainer.new()
		var paper=StyleBoxFlat.new()
		paper.bg_color=Color("f6e8cc" if protected_goods else "e7edda")
		paper.set_corner_radius_all(10)
		paper.set_content_margin_all(9)
		card.add_theme_stylebox_override("panel",paper)
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var row=HBoxContainer.new()
		card.add_child(row)
		var image=Control.new()
		image.custom_minimum_size=Vector2(51,56)
		row.add_child(image)
		var icon=preload("res://ItemMoment.gd").new()
		image.add_child(icon)
		icon.show_caption=false
		icon.scale=Vector2.ONE*.73
		icon.position=Vector2(25,28)
		icon.show_item(item)
		var label=Label.new()
		label.add_theme_color_override("font_color",Color("284c3f"))
		label.add_theme_font_size_override("font_size",17)
		label.text="%s  ·  ¥%d\n%s %d   Sent %d" % [item,price,"Keep" if protected_goods else "Bag",count,sent]
		row.add_child(label)
	if goods.is_empty():
		grid.get_parent().hide()
		f.dialogue_text.text="Harvest crops or catch fish to send your first shipment."
	else:
		f.dialogue_text.text="Ready to ship  %d  ·  ¥%d      Already sent  ¥%d" % [ready,expected,pending]
	return ready
