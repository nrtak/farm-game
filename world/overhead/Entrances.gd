extends Node2D
var farm
func _ready():z_as_relative=false;z_index=-400
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
 if visible:queue_redraw()
func _draw():
 for door in preload("res://DoorEntry.gd").doors(farm):
  var forward:Vector2=door.out;var side=forward.orthogonal();var foot:Vector2=door.point
  var half=preload("res://DoorEntry.gd").HALF_WIDTH+12.0
  for row in range(3):
   for col in range(3):
    var left=-half+col*(half*2/3.0)+1.5
    var right=-half+(col+1)*(half*2/3.0)-1.5
    var top=-23+row*23.0;var bottom=top+20.0
    var quad=PackedVector2Array([foot+side*left+forward*top,foot+side*right+forward*top,foot+side*right+forward*bottom,foot+side*left+forward*bottom])
    draw_colored_polygon(quad,Color("d6bf98").lightened(float((row+col)%3)*.035))
    draw_line(quad[0],quad[1],Color("ead7b3"),1.2,true)
