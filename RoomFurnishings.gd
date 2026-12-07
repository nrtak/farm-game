extends RefCounted
# Each room has a wall display, a second side fixture and a smaller furnishing
# for the working or waiting area beside the central aisle.
const PALETTES = {
 "Police Box":["case_files","notice","bench"], "Town Hall":["records","books","table"],
 "Fire Station":["equipment","turnout","bench"], "Archive":["books","records","reading"],
 "School":["books","storage","desk"], "Clinic":["supplies","medicine","bench"],
 "Veterinarian":["supplies","medicine","bench"], "General Store":["produce","storage","produce"],
 "Ranch":["crate","tack","storage"], "Barn":["tack","storage","crate"],
 "Greenhouse":["produce","tools","display"], "Mine":["tools","storage","crate"],
 "Blacksmith":["tools","storage","workbench"], "Carpentry":["storage","tools","workbench"],
 "Mountain Carpentry":["storage","tools","workbench"], "Tea Processing Shed":["storage","tea","display"],
 "Tea Farmhouse":["tea","books","table"], "Shrine Residence":["books","tea","reading"],
 "Onsen Resort":["linen","supplies","bench"], "Fishing Shop":["tackle","storage","workbench"],
 "Restaurant":["pantry","display","table"], "Café":["display","pantry","table"],
 "Hiro Cabin":["storage","tackle","reading"], "Harbor Homes":["linen","books","reading"],
 "Inn":["linen","books","reading"], "Mountain Lodge":["storage","books","reading"],
 "Upper Floor":["books","linen","reading"]
}
const NORTH = "interior-north"
const SPECIAL = "interior-special"
const ITEMS = {
 "bookstand":["interior-landmarks",2],
 "records":[NORTH,1], "case_files":[SPECIAL,8], "notice":[SPECIAL,12], "bench":[NORTH,4],
 "table":[NORTH,3], "books":[NORTH,1], "reading":[SPECIAL,3],
 "turnout":[SPECIAL,9], "equipment":[NORTH,10], "storage":[SPECIAL,5], "desk":[SPECIAL,11],
 "supplies":[SPECIAL,7], "medicine":[SPECIAL,10], "produce":[NORTH,5],
 "display":[NORTH,2], "tack":[NORTH,12], "crate":[SPECIAL,4],
 "tools":[NORTH,6], "workbench":[NORTH,6], "tea":[SPECIAL,15],
 "linen":[SPECIAL,5], "tackle":[SPECIAL,14], "pantry":[SPECIAL,2]
}
static func plan(room:String,existing:Array)->Dictionary:
 var items:Array=PALETTES.get(room,[])
 var result={}
 if items.is_empty():return result
 var spaces=[Rect2(125,407,135,95),Rect2(840,407,135,95),Rect2(343,558,112,93)]
 if room=="Greenhouse":spaces=[Rect2(125,470,100,80),Rect2(865,340,105,95),Rect2(326,635,115,80)]
 if room=="Mine":spaces=[Rect2(125,389,110,75),Rect2(865,394,110,80),Rect2(325,625,110,75)]
 var companion={"Police Box":"crate","Archive":"bookstand","School":"desk","Café":"table","Restaurant":"table","Clinic":"reading","Barn":"storage","Tea Farmhouse":"tea"}.get(room,items[0])
 spaces.append(Rect2(650,465,128,92) if room!="Greenhouse" else Rect2(650,628,128,80))
 var choices=items+[companion]
 if room=="Onsen Resort":spaces[2]=Rect2(365,552,90,95)
 for i in range(spaces.size()):
  # Preserve the standing space behind the general store counter.
  if room=="General Store" and i==1:continue
  var footprint:Rect2=spaces[i]
  var clear=true
  for other:Rect2 in existing:
   if other.grow(40).intersects(footprint):clear=false;break
  if clear:result[footprint]=ITEMS[choices[i]]
 return result
