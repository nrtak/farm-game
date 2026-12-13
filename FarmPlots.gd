extends RefCounted
const YARD=preload("res://FarmYard.gd")

static func positions_for(level:int,original_layout:=false)->Array[Vector2]:
	# Save slots 0–23 are the original starter patch. Preserve the order of
	# every bed while folding the two eastern columns into a new bottom row.
	var slots:Array[Vector2i]=[]
	for row in range(2,5):
		for col in range(1,6):slots.append(Vector2i(col,row))
	for col in range(6,9):
		for row in range(2,5):slots.append(Vector2i(col,row))
	for row in range(7):
		for col in range(16):
			var cell=Vector2i(col,row)
			if not slots.has(cell):slots.append(cell)
	for n in range(clampi(level,0,3)*3):slots.append(Vector2i(n+1,YARD.FIELD_ROWS))
	var positions:Array[Vector2]=[]
	for cell in slots:
		# The optional River Valley map and older tractor replays use this layout.
		if original_layout:
			positions.append(Vector2(1120+cell.x*100,1500 if cell.y==YARD.FIELD_ROWS else 900+cell.y*80))
			continue
		if cell.x>=YARD.FIELD_COLUMNS:
			cell=Vector2i(2*cell.y+cell.x-YARD.FIELD_COLUMNS,YARD.FIELD_ROWS-1)
		positions.append(YARD.FIELD_FIRST+Vector2(cell.x*100,cell.y*80))
	return positions

static func fill(farm,level:int)->void:
	var positions=positions_for(level)
	if farm.plots.size()>positions.size():farm.plots.resize(positions.size())
	for i in range(mini(farm.plots.size(),positions.size())):farm.plots[i].position=positions[i]
	while farm.plots.size()<positions.size():
		farm.plots.append({"position":positions[farm.plots.size()],"stage":0,"growth":0.0,"crop":"Turnip","last_growth_day":farm.day})
