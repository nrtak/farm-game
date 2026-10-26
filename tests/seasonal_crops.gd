extends SceneTree
func _initialize():call_deferred("run")
func run():
	var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
	f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true}
	var catalog=preload("res://CropCatalog.gd")
	assert(f.CROPS.size()==19)
	for crop in f.CROPS:
		var spec=f.CROPS[crop];var first_day=spec.season*28+1
		assert(catalog.in_season(crop,first_day))
		assert(not catalog.in_season(crop,first_day+28))
		f.day=first_day
		var plot=f.plots[0];plot.crop=crop;plot.stage=2;plot.growth=0;plot.last_growth_day=f.day
		for n in range(spec.days):
			plot.stage=2;f.day+=1;f.settle_farm_day()
		assert(plot.stage==3 and plot.growth==spec.days,"Watered maturity: "+crop)
		if spec.days==24:
			assert((f.day-1)%28+1==25,"Four-day harvest window")
			f.day=first_day+28;f.settle_farm_day();assert(plot.stage==0,"Outdoor season deadline")
	f.interior_progress.greenhouse=true
	var beds=f.FarmBuildings.greenhouse(f);var bed=beds[0]
	f.day=27;bed.crop="Golden Melon";bed.stage=2;bed.growth=0;bed.settled=27
	for n in range(24):
		bed.stage=2;f.day+=1;f.FarmBuildings.new_day(f)
	assert(bed.stage==3,"Greenhouse crosses seasonal boundaries")
	f.extra_seeds["Snow Cauliflower"]=7;f.produce["Giant Pumpkin"]=2;f.stored_items["Kale"]=3
	f.save_game(false);f.extra_seeds["Snow Cauliflower"]=0;f.load_game()
	assert(f.extra_seeds["Snow Cauliflower"]==7 and f.produce["Giant Pumpkin"]==2 and f.stored_items["Kale"]==3,"New crop save round trip")
	print("PASS: 19 seasonal crops, all maturity timings, four-day premium window, season deadline, greenhouse and saved inventories")
	quit()
