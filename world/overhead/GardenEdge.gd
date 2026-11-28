extends Node2D
var start:Vector2
var finish:Vector2
func _draw():
 var delta=finish-start
 var count=maxi(1,int(ceil(delta.length()/10.0)))
 draw_line(start,finish,Color("998566"),11,true)
 draw_line(start,finish,Color("789152"),8,true)
 for i in range(count+1):
  var point=start.lerp(finish,float(i)/count)
  var variation=sin(point.x*.71+point.y*.39)
  point+=Vector2(variation*1.5,cos(point.y)*1.2)
  draw_circle(point+Vector2(1,1),4.3,Color("506d38"))
  draw_circle(point,3.8,Color("76934c"))
  draw_circle(point+Vector2(-1,-1),2.6,Color("93aa61"))
  if i%2==0:
   var flower=point+Vector2(variation*2,-2)
   var color=Color("efe4b8") if i%4==0 else Color("d9b5bf")
   for petal in range(5):draw_circle(flower+Vector2.from_angle(petal*TAU/5)*1.9,1.6,color)
   draw_circle(flower,1.1,Color("d3ae54"))
