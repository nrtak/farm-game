extends Node2D
# Upright crop art shares the ground anchor and actor depth ordering.
var farm
var index:int
var greenhouse:=false
func beds()->Array:
	return preload("res://FarmBuildings.gd").greenhouse(farm) if greenhouse else farm.plots
var B=preload("res://world/angled/WorldPerspective.gd").BASIS
var art=preload("res://world/angled/seasonal-crops.png")
func _process(_delta):
	visible=(farm.location=="shop" and farm.shop_name=="Greenhouse" if greenhouse else (not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS)) and index<beds().size()
	if not visible:return
	var plot=beds()[index]
	var foot=Vector2(plot.position[0],plot.position[1]) if greenhouse else plot.position
	B=farm.perspective.presentation_basis() if greenhouse else preload("res://world/angled/WorldPerspective.gd").BASIS
	transform=B.affine_inverse()*Transform2D(0,B*foot)
	z_as_relative=false;z_index=1000+int((B*foot).y*.1)
	queue_redraw()
func _draw():
	if index>=beds().size():return
	var p=beds()[index]
	if p.stage<=0:return
	var cell=art.get_size()/Vector2(4,5)
	var ripe=p.stage==3
	var crop_index=farm.CROPS.keys().find(p.crop) if ripe else 19
	var width=47.0 if ripe else (25.0 if p.growth>0 else 17.0)
	if ripe and farm.CROPS[p.crop].days==24:width=57.0
	var height=width*cell.y/cell.x
	draw_set_transform(Vector2(0,2),0,Vector2(1,.3));draw_circle(Vector2.ZERO,width*.31,Color(0.12,.18,.06,.28));draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(art,Rect2(-width*.5,-height*.94,width,height),Rect2(Vector2(crop_index%4,int(crop_index/4))*cell,cell))
