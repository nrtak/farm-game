extends HBoxContainer

static func enabled()->bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "--thumb-controls" in OS.get_cmdline_user_args()

var panel:Control
var conversation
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
	choose=f.make_button("Choose",activate)
	preload("res://ButtonArt.gd").apply(choose,true)
	choose.custom_minimum_size=Vector2(128,64)
	add_child(choose)
	if box.get_parent()==overlay:
		box.resized.connect(fit_panel.bind(overlay,insets.y),CONNECT_DEFERRED)
		call_deferred("fit_panel",overlay,insets.y)
	conversation=panel.get_node_or_null("ConversationPages")
	if conversation:conversation.primary_changed.connect(select_control)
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
	choose.text="Adjust" if selected is Range else "Choose"
	if conversation:
		if selected==conversation.next:choose.text="Next"
		elif selected==conversation.previous:choose.text="Previous"
		elif selected==conversation.close:choose.text="Done"
		elif selected is Button and selected.text.begins_with("Continue"):choose.text="Continue"

func activate():
	if not is_instance_valid(selected) or not selected.is_visible_in_tree():step(0);return
	if selected is Range:
		adjusting=not adjusting
		get_child(0).text="−" if adjusting else "‹"
		get_child(1).text="+" if adjusting else "›"
		get_child(0).tooltip_text="Decrease" if adjusting else "Previous choice"
		get_child(1).tooltip_text="Increase" if adjusting else "Next choice"
		choose.text="Done" if adjusting else "Adjust"
		if not adjusting and selected is HSlider:selected.drag_ended.emit(true)
	elif selected is LineEdit:
		selected.grab_focus()
		selected.edit()
	elif selected is BaseButton and not selected.disabled:
		if selected.toggle_mode:selected.button_pressed=not selected.button_pressed
		selected.pressed.emit()
