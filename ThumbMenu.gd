extends HBoxContainer

static func enabled()->bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "--thumb-controls" in OS.get_cmdline_user_args()

var panel:Control
var selected:Control
var outline:Panel
var adjusting=false
var choose:Button
var choices:Array[Control]=[]

func install(f,overlay:Control,box:Control):
	panel=box
	var insets=f.hud_insets(f.get_viewport_rect().size)
	overlay.offset_bottom=-(70+insets.w)
	overlay.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left=insets.x
	offset_right=-insets.z
	offset_top=6
	offset_bottom=70
	add_theme_constant_override("separation",8)
	for item in [["‹",step.bind(-1)],["›",step.bind(1)]]:
		var button=f.make_button(item[0],item[1])
		button.custom_minimum_size=Vector2(76,64)
		button.add_theme_font_size_override("font_size",36)
		button.tooltip_text="Previous choice" if item[0]=="‹" else "Next choice"
		add_child(button)
	add_spacer(false).mouse_filter=Control.MOUSE_FILTER_IGNORE
	choose=f.make_button("Open",activate)
	preload("res://ButtonArt.gd").apply(choose,true)
	choose.custom_minimum_size=Vector2(128,64)
	add_child(choose)
	if box.get_parent()==overlay:
		box.resized.connect(fit_panel.bind(overlay,insets.y),CONNECT_DEFERRED)
		call_deferred("fit_panel",overlay,insets.y)
	call_deferred("step",0)

func fit_panel(overlay:Control,top:float):
	if is_instance_valid(panel) and panel.anchor_top==1.0:
		panel.offset_top=maxf(panel.offset_top,top-overlay.size.y)


func collect(parent:Node):
	for child in parent.get_children():
		if child is Control and not child.is_visible_in_tree():continue
		if child is BaseButton and not child.disabled:
			choices.append(child)
		elif (child is HSlider or child is SpinBox or child is LineEdit) and child.editable:
			choices.append(child)
		else:collect(child)

func step(amount:int):
	if not is_visible_in_tree() or not is_instance_valid(panel):return
	if adjusting and is_instance_valid(selected) and selected is Range:
		selected.value+=amount*selected.step
		return
	choices.clear()
	collect(panel)
	choose.disabled=choices.is_empty()
	if choices.is_empty():return
	# A lone dismissal already spans the bottom of the panel.
	if choices.size()==1 and choices[0] is Button and choices[0].text.get_slice(" ",0) in ["Close","Back","Done","Return"]:
		get_parent().offset_bottom+=70
		hide()
		return
	var index=choices.find(selected) if is_instance_valid(selected) else -1
	if index<0:index=0 if amount>=0 else choices.size()-1
	else:index=posmod(index+amount,choices.size())
	select_control(choices[index])

func select_control(control:Control):
	selected=control
	if not is_instance_valid(outline):
		outline=Panel.new()
		outline.mouse_filter=Control.MOUSE_FILTER_IGNORE
		outline.add_theme_stylebox_override("panel",preload("res://ButtonArt.gd").selection())
	if outline.get_parent()!=selected:
		if outline.get_parent():outline.get_parent().remove_child(outline)
		selected.add_child(outline)
	outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var parent=selected.get_parent()
	while parent!=panel and is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(selected)
		parent=parent.get_parent()
	var caption="Edit"
	if selected is Range:caption="Adjust"
	elif selected is Button:
		caption=selected.text.get_slice("\n",0).strip_edges()
		if caption=="Controls & readability":caption="Controls"
		elif caption=="Music & sound":caption="Sound"
		elif selected.toggle_mode:caption="Turn off" if selected.button_pressed else "Turn on"
		elif caption.begins_with("Close"):caption="Close"
		elif caption.begins_with("Back to"):caption="Back"
		elif caption.length()>26:
			var verb=caption.get_slice(" ",0)
			caption=verb if verb in ["Buy","Sell","Open","Save","Visit","Give","Return","Show","Read","Accept","Start","Take","Make","Send","Plant","Use","Move","Collect","Donate","Order","Upgrade","Ship","Cancel","Confirm"] else caption.left(23).strip_edges()+"…"
	choose.text=caption if not caption.is_empty() else "Open"
	choose.icon=preload("res://ActionArt.gd").icon_for(choose.text)
	if selected is Button and selected.icon and not selected.expand_icon and not selected.has_meta("item_art"):
		choose.icon=selected.icon
	if choose.icon==preload("res://ActionArt.gd").symbol(5):choose.icon=preload("res://ActionArt.gd").symbol(7)
	choose.accessibility_name=choose.text
	for i in 2:get_child(i).visible=choices.size()>1 or selected is Range

func activate():
	if not is_instance_valid(selected) or not selected.is_visible_in_tree():step(0);return
	if selected is Range:
		adjusting=not adjusting
		get_child(0).text="−" if adjusting else "‹"
		get_child(1).text="+" if adjusting else "›"
		get_child(0).tooltip_text="Decrease" if adjusting else "Previous choice"
		get_child(1).tooltip_text="Increase" if adjusting else "Next choice"
		choose.text="Done" if adjusting else "Adjust"
		choose.accessibility_name=choose.text
		if not adjusting and selected is HSlider:selected.drag_ended.emit(true)
	elif selected is LineEdit:
		selected.grab_focus()
		selected.edit()
	elif selected is BaseButton and not selected.disabled:
		if selected.toggle_mode:selected.button_pressed=not selected.button_pressed
		selected.pressed.emit()
		if is_instance_valid(selected) and selected.toggle_mode and is_visible_in_tree():select_control(selected)
