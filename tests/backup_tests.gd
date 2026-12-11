extends Node
const Backup=preload("res://scripts/backup.gd")
var failures=0
var total=0
func check(ok: bool,message: String):
 total+=1
 if not ok:failures+=1;push_error(message)
func _ready():
 Save.data=Save.fresh();Save.data.gold=217
 var event=Save.record_event("food",{"food":"biscuit","name":"饼干"})
 check(Save.export_backup("user://roundtrip.zip"),"Export complete backup")
 var contents=Backup.read("user://roundtrip.zip")
 check(not contents.is_empty() and contents.state.gold==217 and not contents.archives.is_empty(),"Save and daily archive included")
 Save.data.gold=1;Save.deleted_memory_ids.append(event)
 check(Save.import_backup("user://roundtrip.zip"),"Restore backup")
 check(Save.data.gold==217 and Save.deleted_memory_ids.has(event),"Restore progress while preserving deletion tombstones")
 check(Save.events_for_day(Time.get_date_string_from_system()).all(func(entry):return entry.id!=event),"Deleted event not resurrected through archive")
 var zip=ZIPPacker.new();zip.open("user://tampered.zip")
 zip.start_file("save.json");zip.write_file("{\"version\":5}".to_utf8_buffer());zip.close_file()
 zip.start_file("manifest.json");zip.write_file(JSON.stringify({"format":"xiaolin-backup","version":1,"sha256":{"save.json":"wrong"}}).to_utf8_buffer());zip.close_file();zip.close()
 var before=Save.data.duplicate(true)
 check(not Save.import_backup("user://tampered.zip") and Save.data==before,"Integrity failure leaves current save intact")
 check(not Backup.allowed("events/../../save.json") and not Backup.allowed("events/not-a-date.jsonl") and Backup.allowed("events/2026-12-10.jsonl"),"Archive paths constrained")
 var file=FileAccess.open("user://broken.zip",FileAccess.WRITE);file.store_string("broken");file.close()
 check(Backup.read("user://broken.zip").is_empty(),"Invalid archive rejected")
 print("BACKUP: %d/%d passed"%[total-failures,total]);get_tree().quit(1 if failures else 0)
