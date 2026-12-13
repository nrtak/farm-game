extends RefCounted

static func heading(label:Label,title:String):
 if title=="Field journal" or preload("res://CharacterArt.gd").PORTRAITS.has(title):return
 var art=preload("res://ActionArt.gd").icon_for(title)
 var lower=title.to_lower()
 if "tea" in lower or "tasting" in lower or "brew" in lower or "serve" in lower:
  art=item_texture("Tea leaves")
 elif "fish" in lower or "catch" in lower:art=item_texture("Sea Bream")
 elif "cook" in lower or "recipe" in lower or "meal" in lower:art=item_texture("Cake")
 elif "journal" in lower or "notebook" in lower:art=preload("res://PlayerComfort.gd").menu_icon(2)
 elif "backpack" in lower:art=preload("res://assets/ui-bag.svg")
 var paper=StyleBoxFlat.new()
 paper.bg_color=Color("e3eddc")
 paper.set_corner_radius_all(10)
 paper.content_margin_left=54
 paper.content_margin_right=10
 paper.content_margin_top=4
 paper.content_margin_bottom=4
 label.add_theme_stylebox_override("normal",paper)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var badge=TextureRect.new()
 badge.texture=art
 badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 badge.size=Vector2(36,36)
 badge.position=Vector2(9,3)
 label.add_child(badge)

static func item_texture(item:String)->AtlasTexture:
 var art=preload("res://ItemMoment.gd")
 var texture=AtlasTexture.new()
 texture.atlas=art.PAINTED
 texture.region=art.REGIONS[item]
 texture.filter_clip=true
 return texture

static func portrait_card(person:String,detail:String,tint:Color)->PanelContainer:
 var card=PanelContainer.new()
 card.name=person
 card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 card.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var paper=preload("res://ButtonArt.gd").panel()
 paper.bg_color=tint
 paper.border_color=tint.darkened(.16)
 paper.shadow_size=0
 for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:paper.set_content_margin(side,6)
 card.add_theme_stylebox_override("panel",paper)
 var row=HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 card.add_child(row)
 var image=TextureRect.new()
 image.texture=preload("res://CharacterArt.gd").portrait(person)
 image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 image.custom_minimum_size=Vector2(92,84)
 image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 row.add_child(image)
 var fields=VBoxContainer.new()
 fields.alignment=BoxContainer.ALIGNMENT_CENTER
 fields.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(fields)
 for text in [person,detail]:
  var label=Label.new()
  label.text=text
  label.add_theme_color_override("font_color",Color("214e3a") if text==person else Color("5b5641"))
  label.add_theme_font_size_override("font_size",23 if text==person else 18)
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  fields.add_child(label)
 return card

static func fit_columns(g:GridContainer,scroll:ScrollContainer,min_width:float):
 var fit=func():
  var usable=scroll.size.x-scroll.get_v_scroll_bar().get_combined_minimum_size().x
  g.columns=maxi(1,floori((usable+8)/(min_width+8)))
 scroll.resized.connect(fit)
 fit.call()

static func grid(f,column,min_width:float=128.0) -> GridContainer:
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size.y=130
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 column.add_child(scroll)
 var g:=GridContainer.new()
 g.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 g.add_theme_constant_override("h_separation",8)
 g.add_theme_constant_override("v_separation",8)
 scroll.add_child(g)
 fit_columns(g,scroll,min_width)
 f.dialogue_text.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
 return g

static func seed_card(f,crop:String)->Button:
 var data:Dictionary=f.CROPS[crop]
 var card=f.make_button("",preload("res://EverydayLife.gd").seed_order.bind(f,crop))
 card.text=crop
 card.accessibility_name="%s, five seeds, %d nights, ¥%d per pack" % [crop,data.days,data.pack]
 card.tooltip_text=card.accessibility_name
 card.custom_minimum_size=Vector2(224,82)
 card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 card.alignment=HORIZONTAL_ALIGNMENT_LEFT
 for state in ["normal","hover","pressed","hover_pressed","disabled"]:
  var style=card.get_theme_stylebox(state).duplicate()
  style.content_margin_left=68
  style.content_margin_bottom=31
  card.add_theme_stylebox_override(state,style)
 var art=preload("res://ItemMoment.gd").new()
 art.show_caption=false
 art.position=Vector2(36,40)
 art.scale=Vector2.ONE*.74
 art.show_item(crop)
 card.add_child(art)
 var detail=Label.new()
 detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
 detail.text="%d nights   ·   ¥%d" % [data.days,data.pack]
 detail.position=Vector2(68,43)
 detail.add_theme_font_size_override("font_size",16)
 detail.add_theme_color_override("font_color",Color("486251"))
 card.add_child(detail)
 return card

static func tile(button:Button) -> void:
 button.tooltip_text=button.text
 if button.text.contains("nights") and button.text.contains("seeds") and button.text.contains("¥"):
  button.text=str(button.get_meta("item_art","Seeds"))+"\n5 seeds · ¥"+button.text.get_slice("¥",1)
 elif button.text.contains(" · ¥"): button.text=button.text.replace(" · ¥", "\n¥")
 button.custom_minimum_size=Vector2(122,112)
 button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 button.add_theme_font_size_override("font_size",16)
 for state in ["normal","hover","pressed","disabled","focus"]:
  var style=button.get_theme_stylebox(state).duplicate()
  style.content_margin_left=8;style.content_margin_right=8;style.content_margin_top=61
  button.add_theme_stylebox_override(state,style)
 var icon=button.get_node_or_null("ItemArtwork")
 if icon!=null:
  for connection in button.resized.get_connections(): button.resized.disconnect(connection.callable)
  icon.scale=Vector2.ONE
  button.resized.connect(func(): icon.position=Vector2(button.size.x/2,31))
  icon.position=Vector2(61,31)
static func arrange(f,column) -> void:
 if not is_instance_valid(column) or not is_instance_valid(f) or not is_instance_valid(f.dialogue_panel): return
 if not f.dialogue_panel.is_ancestor_of(column): return
 for child in column.get_children():
  if child is ScrollContainer:
   for inner in child.get_children():
    if inner is VBoxContainer: arrange(f,inner)
 var goods:Array=[]
 for child in column.get_children():
  if child is Button and child.has_meta("item_art"): goods.append(child)
 if goods.size()<2: return
 var index:int=goods[0].get_index()
 var g:GridContainer
 if column.get_parent() is ScrollContainer:
  g=GridContainer.new();g.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(g)
  fit_columns(g,column.get_parent(),128)
 else: g=grid(f,column)
 column.move_child(g if g.get_parent()==column else g.get_parent(),index)
 for button in goods:
  button.reparent(g);tile(button)

static func quantity(button:Button,count:int,kept:bool=false) -> void:
 var badge:=Label.new()
 badge.text=("Keep · " if kept else "")+"×"+str(count)
 badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 badge.add_theme_font_size_override("font_size",15)
 badge.add_theme_color_override("font_color",Color("405b48"))
 button.add_child(badge)
 badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 badge.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 badge.offset_right=-8;badge.offset_top=5

# The camera can settle after a service opens, or reframe the room on resize.
class ServiceDock extends Node:
 var farm
 var last_bounds:Rect2
 var last_view:Vector2

 func _process(_delta):
  var view:Vector2=farm.get_viewport_rect().size
  var screen:Transform2D=farm.hud.get_global_transform_with_canvas().affine_inverse()*farm.farmer.get_global_transform_with_canvas()
  var actor:Rect2=screen*farm.farmer.get_rect()
  if actor==last_bounds and view==last_view:return
  last_bounds=actor
  last_view=view
  place_service(get_parent(),view,farm.hud_insets(view),actor.grow(20))

 func place_service(panel:Control,view:Vector2,insets:Vector4,actor:Rect2):
  var right=view.x-insets.z
  var space_right=right-actor.end.x
  var space_left=actor.position.x-insets.x
  # Keep purchases within right-thumb reach unless the farmer is standing there.
  var dock_right=space_right>=400 or space_right>=space_left
  var width=floorf(minf(440,space_right if dock_right else space_left))
  var left=roundf(right-width if dock_right else insets.x)
  panel.offset_left=left
  panel.offset_right=left+width-view.x
  panel.offset_bottom=-insets.w
  panel.offset_top=-insets.w-274

# A compact service counter uses the same shop art as the street. The existing
# buttons keep their actual callbacks, shortcuts and enabled state.
static func service(f,column,building:String,healing:int):
 var panel=f.dialogue_panel.get_child(0)
 var dock=ServiceDock.new()
 dock.farm=f
 dock.process_priority=f.perspective.process_priority+1
 panel.add_child(dock)
 dock._process(0)
 var buttons=[]
 for child in column.get_children():
  if child is Button:buttons.append(child)
 var row=HBoxContainer.new()
 row.add_theme_constant_override("separation",18)
 row.size_flags_vertical=Control.SIZE_EXPAND_FILL
 column.add_child(row)
 var picture=TextureRect.new()
 var facade=preload("res://world/overhead/BuildingArt.gd").create(building,Vector2.ZERO,Transform2D.IDENTITY,Vector2.ZERO,130,130)
 picture.texture=facade.texture
 facade.free()
 picture.custom_minimum_size=Vector2(112,96)
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 row.add_child(picture)
 var details=VBoxContainer.new()
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 details.add_theme_constant_override("separation",9)
 row.add_child(details)
 f.dialogue_text.reparent(details)
 f.dialogue_text.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
 var stat=Label.new()
 stat.add_theme_font_size_override("font_size",19)
 stat.add_theme_color_override("font_color",Color("286344"))
 column.add_child(stat)
 var bar=ProgressBar.new()
 bar.show_percentage=false
 bar.custom_minimum_size.y=13
 for key in ["background","fill"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("e2d8bd" if key=="background" else "78a46c")
  style.set_corner_radius_all(6)
  bar.add_theme_stylebox_override(key,style)
 column.add_child(bar)
 var update=func():
  if not is_instance_valid(stat):return
  bar.value=f.health
  stat.text="HP %d / 100    +%d      ¥%d" % [f.health,mini(healing,ceili(100-f.health)),f.coins]
 update.call()
 var actions=HBoxContainer.new()
 actions.add_theme_constant_override("separation",10)
 column.add_child(actions)
 for button in buttons:
  if buttons.size()==3 and button==buttons[1]:
   actions=HBoxContainer.new()
   actions.add_theme_constant_override("separation",10)
   column.add_child(actions)
  button.reparent(actions)
  button.custom_minimum_size.y=58
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  button.pressed.connect(update,CONNECT_DEFERRED)
 buttons[-2].size_flags_stretch_ratio=1.65
 preload("res://ButtonArt.gd").apply(buttons[0],true)
