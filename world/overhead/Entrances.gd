extends Node2D
const ART=preload("res://world/painted/PaintedArt.gd")
const DOORS=preload("res://DoorEntry.gd")
var farm
var greenhouse_visible=false
func _ready():
 z_as_relative=false
 z_index=-400
 texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
func _process(_delta):
 visible=not farm.inside_house and farm.location in preload("res://OutdoorContinuity.gd").AREAS
 var purchased=bool(farm.interior_progress.get("greenhouse",false))
 if purchased!=greenhouse_visible:
  greenhouse_visible=purchased
  queue_redraw()
func _draw():
 for door in DOORS.doors(farm):
  var forward:Vector2=door.out
  var side=forward.orthogonal()
  var foot:Vector2=door.point
  var half=DOORS.HALF_WIDTH+12
  for row in range(3):
   var edge=half-row*2.0
   var joints=[-edge,-edge*.32,edge*.40,edge] if row!=1 else [-edge,2.0,edge]
   for col in range(joints.size()-1):
    var l=joints[col]+1.0
    var r=joints[col+1]-1.0
    var back=-22+row*21.0
    var front=back+19.5-(3 if row==2 and col%2==0 else 0)
    var shape=PackedVector2Array()
    for offset in [Vector2(l+3,back),Vector2(r-3,back),Vector2(r,back+3),Vector2(r,front-2),Vector2(r-3,front),Vector2(l+2,front),Vector2(l,front-3),Vector2(l,back+2)]:
     shape.append(foot+side*offset.x+forward*offset.y)
    var tone=.9+.035*posmod(row+col,3)
    ART.fill(self,shape,"material-stone-floor",250,Color(tone,tone*.96,tone*.88))
    draw_line(shape[0],shape[1],Color(.98,.87,.7,.65),1.2,true)
    draw_line(shape[4],shape[5],Color(.34,.27,.19,.62),1.7,true)
