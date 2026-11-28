extends SceneTree
func _initialize():call_deferred("run")
func run():
 var preview=preload("res://world/overhead/HighlandsPreview.gd")
 var base="user://preview-migration-"+str(Time.get_ticks_usec())
 DirAccess.make_dir_recursive_absolute(base+"/legacy")
 var old=base+"/legacy/draft_save.json";var target=base+"/current/preview.json"
 for suffix in ["",".bak",".daily"]:
  var file=FileAccess.open(old+suffix,FileAccess.WRITE);file.store_string('{"coins":413,"day":9}');file.close()
 assert(preview.migrate_save(old,target))
 for suffix in ["",".bak",".daily"]:
  assert(FileAccess.get_file_as_string(old+suffix)==FileAccess.get_file_as_string(target+suffix),"Preview migration copies progress and backups without changing originals")
 var current=FileAccess.open(target,FileAccess.WRITE);current.store_string('{"coins":777,"day":14}');current.close()
 assert(preview.migrate_save(old,target))
 assert(FileAccess.get_file_as_string(target).contains("777"),"Existing current preview progress is never overwritten")
 print("PASS: preview migration preserves original saves and backups, and never overwrites newer preview progress")
 quit()
