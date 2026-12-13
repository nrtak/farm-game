extends Node2D
# Upright crop art shares the ground anchor and actor depth ordering.
var farm
var index:int
var greenhouse:=false
func beds()->Array:
	return preload("res://FarmBuildings.gd").greenhouse(farm) if greenhouse else farm.plots
var B=preload("res://world/angled/WorldPerspective.gd").BASIS
var art:Texture2D
func _ready():
	visibility_changed.connect(sync_sheet)
func sync_sheet():
	if not is_visible_in_tree():
		art=null
		RenderingServer.canvas_item_clear(get_canvas_item())
	else:queue_redraw()

var last_stage:=-1
var last_crop:=""
var last_growth:=-1
var last_breeze:=-1.0
func _process(_delta):
	var active=farm.location=="shop" and farm.shop_name=="Greenhouse" if greenhouse else (not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS)
	if not active:
		visible=false
		return
	var plots=beds()
	visible=index<plots.size() and plots[index].stage>0
	if not visible:return
	var plot=plots[index]
	var breeze=0.0 if greenhouse or farm.get_meta("calm_scenery",false) else farm.get_meta("breeze",0.0)
	if last_stage!=plot.stage or last_crop!=plot.crop or last_growth!=plot.growth or last_breeze!=breeze:
		last_stage=plot.stage
		last_crop=plot.crop
		last_growth=plot.growth
		last_breeze=breeze
		queue_redraw()
	var foot=Vector2(plot.position[0],plot.position[1]) if greenhouse else plot.position
	B=farm.perspective.presentation_basis() if greenhouse else preload("res://world/angled/WorldPerspective.gd").BASIS
	transform=B.affine_inverse()*Transform2D(0,B*foot)
	z_as_relative=false;z_index=1000+int((B*foot).y*.1)
func _draw():
	if index>=beds().size():return
	var p=beds()[index]
	if p.stage<=0:return
	if art==null:art=load("res://world/angled/seasonal-crops.png")
	var cell=art.get_size()/Vector2(4,5)
	var ripe=p.stage==3
	var crop_index=farm.CROPS.keys().find(p.crop) if ripe else 19
	var width=47.0 if ripe else (25.0 if p.growth>0 else 17.0)
	if ripe and farm.CROPS[p.crop].days==24:width=57.0
	var height=width*cell.y/cell.x
	draw_set_transform(Vector2(0,2),0,Vector2(1,.3));draw_circle(Vector2.ZERO,width*.31,Color(0.12,.18,.06,.28));draw_set_transform(Vector2.ZERO)
	if not greenhouse and not farm.get_meta("calm_scenery",false):
		var wind=sin(farm.get_meta("breeze",0.0)*1.7+p.position.x*.009+p.position.y*.004)
		draw_set_transform(Vector2.ZERO,wind*.034,Vector2.ONE)
	draw_texture_rect_region(art,Rect2(-width*.5,-height*.94,width,height),Rect2(Vector2(crop_index%4,int(crop_index/4))*cell,cell))
