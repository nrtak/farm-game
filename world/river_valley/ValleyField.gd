extends Node2D

const ART=preload("res://world/angled/seasonal-crops.png")
const CATALOG=preload("res://CropCatalog.gd")
var feet:Array[Vector2]=[]
var beds:Array=[]
var bounds:Rect2

func sync(valley,data:Array,level:int):
	beds=data
	feet.clear()
	for point in preload("res://FarmPlots.gd").positions_for(level,true):
		var foot=valley.from_plan(Vector2(78+(point.x-1120)*.06,611+(point.y-900)*.05))
		feet.append(foot)
		bounds=Rect2(foot,Vector2.ZERO) if feet.size()==1 else bounds.expand(foot)
	queue_redraw()

func closest(foot:Vector2,reach:float,ripe_only:bool)->int:
	var best=-1
	for i in range(feet.size()):
		if ripe_only and (i>=beds.size() or beds[i].stage!=3):continue
		var distance=foot.distance_to(feet[i])
		if distance<reach:
			reach=distance
			best=i
	return best

func _draw():
	var cell=ART.get_size()/Vector2(4,5)
	var order=range(mini(beds.size(),feet.size()))
	order.sort_custom(func(a,b):return feet[a].y<feet[b].y)
	for i in order:
		var bed:Dictionary=beds[i]
		if bed.stage<=0:continue
		var tile=CATALOG.CROPS.keys().find(bed.crop) if bed.stage==3 else 19
		if tile<0:continue
		var size=Vector2(5.2,5.2*cell.y/cell.x) if bed.stage==3 else Vector2(2.8,2.8*cell.y/cell.x)
		draw_texture_rect_region(ART,Rect2(feet[i]-size*Vector2(.5,.94),size),Rect2(Vector2(tile%4,floori(tile/4.0))*cell,cell))
