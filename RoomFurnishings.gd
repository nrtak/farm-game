extends RefCounted
# Keep supplemental displays against a wall and leave the working aisle open.
const PALETTES = {
 "Police Box":["case_files","notice"],
 "Town Hall":["records","books"],
 "Fire Station":["equipment","turnout"],
 "Archive":["books","records"],
 "Clinic":["supplies","medicine"],
 "Veterinarian":["supplies","medicine"],
 "General Store":["produce","storage"],
 "Ranch":["crate","tack"],
 "Barn":["tack","storage"],
 "Greenhouse":["produce","tools"],
 "Shrine Residence":["books","tea"],
 "Hiro Cabin":["storage","tackle"],
 "Harbor Homes":["linen","books"],
 "Inn":["linen","books"],
 "Mountain Lodge":["storage","books"],
 "Upper Floor":["books","linen"]
}
const WALL_DISPLAYS = {"Police Box":["case_files","notice","bench"],
 "Town Hall":["records","notice","bench"],
 "Fire Station":["turnout","equipment"],
 "Clinic":["medicine","supplies","bench"],
 "Veterinarian":["supplies","tack","medicine"],
 "Archive":["books","reading","records"],
 "General Store":["produce","display","storage"],
 "Restaurant":["table","pantry","display"],
 "Café":["table","display","tea"],
 "Fishing Shop":["reading","tackle","storage","bench"],
 "Inn":["linen","reading","table"],
 "Mountain Lodge":["storage","reading","books"],
 "Shrine Residence":["tea","books","reading"],
 "Harbor Homes":["linen","tackle","table"],
 "Hiro Cabin":["tackle","books","storage"],
 "Upper Floor":["linen","books","reading"]}
const NORTH = "interior-north"
const SPECIAL = "interior-special"
# These rooms have a domestic or working focal point at the end of the aisle.
const CENTERPIECES = {
 "Upper Floor":[SPECIAL,0], "Hiro Cabin":[SPECIAL,3], "Harbor Homes":[SPECIAL,1],
 "Fishing Shop":[NORTH,2], "Shrine Residence":[NORTH,13], "Tea Farmhouse":[NORTH,11],
 "Veterinarian":[SPECIAL,7], "Ranch":[NORTH,12]
}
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
 var result={}
 var items:Array=PALETTES.get(room,[])
 var spaces=[Rect2(125,407,135,95),Rect2(840,407,135,95)]
 for i in range(mini(spaces.size(),items.size())):
  var footprint:Rect2=spaces[i]
  var clear=true
  for other:Rect2 in existing:
   if other.grow(40).intersects(footprint):clear=false;break
  if clear:result[footprint]=ITEMS[items[i]]
 return result
