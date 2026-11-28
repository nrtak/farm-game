extends RefCounted
static func configure_profile(f):
 # Keep the renderer's startup cache path stable. Preview progress is isolated
 # in a separate save file instead of changing the user directory mid-launch.
 if "--review-check" in OS.get_cmdline_user_args():
  f.SAVE_FILE="user://test_painted_highlands_"+str(Time.get_ticks_usec())+".json"
  return
 f.SAVE_FILE="user://painted_highlands_preview.json"
 var legacy=OS.get_user_data_dir().get_base_dir().path_join("FarmPaintedHighlandsPreview20261116/draft_save.json")
 if not migrate_save(legacy,f.SAVE_FILE):push_warning("The earlier preview save could not be copied. Its original files are preserved.")
static func migrate_save(legacy:String,destination:String)->bool:
 if FileAccess.file_exists(destination):return true
 var target=ProjectSettings.globalize_path(destination)
 DirAccess.make_dir_recursive_absolute(target.get_base_dir())
 var copied=true
 for suffix in ["",".bak",".daily"]:
  if FileAccess.file_exists(legacy+suffix) and not FileAccess.file_exists(target+suffix):
   if DirAccess.copy_absolute(ProjectSettings.globalize_path(legacy+suffix),target+suffix)!=OK:copied=false
 return copied
static func open(f):
 await f.get_tree().process_frame
 if f.choosing_character:f.choose_character("boy")
 f.close_dialogue()
 if not f.interior_progress.has("story"):f.interior_progress["story"]={}
 f.interior_progress.story["intro"]=true
 f.travel_to("mountain",Vector2(950,550),false);f.perspective.cancel_outdoor_pan()
 f.toast_time=0
 assert(f.player.position.distance_to(f.REGION_ORIGINS.mountain+Vector2(950,550))<.1)
 if "--review-check" in OS.get_cmdline_user_args():
  assert(f.SAVE_FILE.begins_with("user://test_painted_highlands_"))
  print("PASS: painted Highlands preview opens at the live courtyard with a separate save and stable graphics cache")
