extends RefCounted
# One perimeter layout drives both visible furniture and physics footprints.
static func arrange(kind:String,source:Array)->Array[Rect2]:
 var result:Array[Rect2]=[];result.assign(source)
 if kind in ["Blacksmith","Carpentry","Mountain Carpentry","Tea Farmhouse"]:
  return [Rect2(395,185,310,100),Rect2(125,227,250,190),Rect2(740,260,235,170)]
 if kind=="Fire Station":
  return [Rect2(380,185,340,100),Rect2(125,180,215,83),Rect2(825,185,150,145),Rect2(825,575,150,145),Rect2(125,340,235,330)]
 if kind in ["Mine","Greenhouse","Barn","Onsen Resort"]:return result
 var left=[];var right=[];var counter=-1
 for i in range(source.size()):
  var r:Rect2=source[i]
  if counter<0 and r.get_center().x>360 and r.get_center().x<740 and r.position.y<300:
   counter=i;result[i]=Rect2(380,185,340,100)
  elif r.get_center().x<550:left.append(i)
  else:right.append(i)
 for group in [left,right]:
  var spacing=430.0/maxi(1,group.size()-1)
  for row in range(group.size()):
   var i:int=group[row];var old:Rect2=source[i]
   var depth=minf(175.0,old.size.x)
   var length=minf(140.0,maxf(90,old.size.y))
   if group==right:
    var swap=depth;depth=length;length=swap
   result[i]=Rect2(125 if group==left else 975-depth,maxf(185,230+row*spacing-length*.5),depth,length)
 return result
