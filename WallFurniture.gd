extends RefCounted
# One perimeter layout drives both visible furniture and physics footprints.
static func arrange(kind:String,source:Array)->Array[Rect2]:
 var result:Array[Rect2]=[];result.assign(source)
 # Dining tables and student desks face into the room, beside a clear center aisle.
 if kind in ["Café","Restaurant"]:
  return [Rect2(380,185,340,100),Rect2(125,185,190,120),Rect2(795,185,180,120),
   Rect2(288,460,154,128),Rect2(658,500,154,128)]
 if kind=="School":
  return [Rect2(125,185,165,100),Rect2(810,185,165,100),
   Rect2(292,355,130,85),Rect2(680,355,130,85),Rect2(292,535,130,85),Rect2(680,535,130,85)]
 if kind=="Fishing Shop":
  return [Rect2(380,185,340,100),Rect2(125,185,200,140),Rect2(800,185,175,145),
   Rect2(230,468,195,130)]
 if kind in ["Blacksmith","Carpentry","Mountain Carpentry","Tea Farmhouse"]:
  return [Rect2(395,185,310,100),Rect2(125,185,250,190),Rect2(740,185,235,170)]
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
