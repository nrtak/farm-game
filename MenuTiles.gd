extends RefCounted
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
