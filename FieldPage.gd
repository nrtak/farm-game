extends Control
# Shared safe-area layout for the illustrated pages. Controls are real buttons,
# so focus navigation, touch and pointer selection all use the same bounds.
var farm
const INK="33463c"
const PINE="205b48"
const QUIET="6d654e"
const PAPER="fff9ec"
const GOLD="995324"
var surface:Panel
func open(f,title:String,detail:String=""):
	farm=f
	f.make_modal(title,false,false,false)
	f.dialogue_panel.get_child(0).hide()
	f.dialogue_panel.add_child(self)
	name="FieldPage"
	size=Vector2(960,440)
	f.dialogue_panel.color=Color("14271d4d")
	get_viewport().size_changed.connect(fit_page)
	fit_page()
	surface=Panel.new()
	surface.size=size
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	var paper=style(PAPER,22)
	paper.shadow_color=Color("1c201f48")
	paper.shadow_size=12
	paper.shadow_offset=Vector2(0,5)
	surface.add_theme_stylebox_override("panel",paper)
	add_child(surface)
	label(title,34,13,565,54,31,PINE,true)
	label(detail,600,15,326,52,21,QUIET,true,HORIZONTAL_ALIGNMENT_RIGHT)
	rule(35,76,890,2)
func fit_page():
	var view=get_viewport_rect().size
	var safe=farm.hud_insets(view)
	var room=view-Vector2(safe.x+safe.z,safe.y+safe.w)
	scale=Vector2.ONE*minf(room.x/size.x,room.y/size.y)
	position=Vector2(safe.x,safe.y)+(room-size*scale)*.5
func style(tint:String,r:int):
	var paper=StyleBoxFlat.new()
	paper.bg_color=Color(tint)
	paper.set_corner_radius_all(r)
	return paper
func rule(x,y,w,h):
	var line=ColorRect.new()
	line.mouse_filter=MOUSE_FILTER_IGNORE
	line.color=Color("decfb2")
	line.position=Vector2(x,y)
	line.size=Vector2(w,h)
	add_child(line)
func label(words,x,y,w,h,px=21,tint=INK,bold=false,align=HORIZONTAL_ALIGNMENT_LEFT):
	var l=Label.new()
	l.text=words
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",Color(tint))
	if bold:
		var weight=FontVariation.new()
		weight.base_font=ThemeDB.fallback_font
		weight.variation_embolden=.54
		l.add_theme_font_override("font",weight)
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	add_child(l)
	return l
func button(words,x,y,w,h,fn:Callable,primary=false,px=21):
	var b=Button.new()
	b.text=words
	b.accessibility_name=words
	b.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var tint=PINE if primary else "f1ecd9"
		if state in ["hover","pressed"]:tint="32765a" if primary else "e4eacf"
		if state=="disabled":tint="e9e6dc"
		var bg=style(tint,14)
		if state=="focus":
			bg.bg_color=Color.TRANSPARENT
			bg.border_color=Color("ce8e40")
			bg.set_border_width_all(3)
		b.add_theme_stylebox_override(state,bg)
		b.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color(QUIET if state=="disabled" else PAPER if primary else PINE))
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	add_child(b)
	b.pressed.connect(func():
		if is_visible_in_tree() and not b.disabled:fn.call())
	return b
func portrait(who,x,y,w,h):
	var pic=TextureRect.new()
	pic.texture=preload("res://CharacterArt.gd").portrait(who,true)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter=MOUSE_FILTER_IGNORE
	pic.position=Vector2(x,y)
	pic.size=Vector2(w,h)
	add_child(pic)
	return pic
func item(key,x,y,diameter):
	var pic=preload("res://ItemMoment.gd").new()
	pic.show_caption=false
	pic.position=Vector2(x,y)
	pic.scale=Vector2.ONE*diameter/65.0
	add_child(pic)
	pic.show_item(key)
func back(fn:Callable):
	button("‹  Back",33,359,146,59,fn)
