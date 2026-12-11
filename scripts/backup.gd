class_name PetBackup
extends RefCounted
const Events=preload("res://scripts/events.gd")
const MAX_BYTES=64*1024*1024
static func write(path: String,state: Dictionary,deleted: Array) -> bool:
 var files={"save.json":JSON.stringify(state).to_utf8_buffer(),"memory-deleted.json":JSON.stringify(deleted).to_utf8_buffer()}
 if DirAccess.dir_exists_absolute("user://events"):
  for name in DirAccess.get_files_at("user://events"):
   if name.ends_with(".jsonl") and Events.valid_day(name.get_basename()):
    files["events/"+name]=FileAccess.get_file_as_bytes("user://events/"+name)
 var hashes={};var total=0
 for name in files:
  total+=files[name].size()
  if total>MAX_BYTES:return false
  hashes[name]=digest(files[name])
 files["manifest.json"]=JSON.stringify({"format":"xiaolin-backup","version":1,"sha256":hashes}).to_utf8_buffer()
 var pack=ZIPPacker.new()
 if pack.open(path+".tmp")!=OK:return false
 for name in files:
  if pack.start_file(name)!=OK or pack.write_file(files[name])!=OK or pack.close_file()!=OK:
   pack.close();DirAccess.remove_absolute(path+".tmp");return false
 if pack.close()!=OK:return false
 return DirAccess.rename_absolute(path+".tmp",path)==OK
static func digest(bytes: PackedByteArray) -> String:
 var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(bytes);return hash.finish().hex_encode()
static func read(path: String) -> Dictionary:
 if not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path).size()>MAX_BYTES:return {}
 var reader=ZIPReader.new()
 if reader.open(path)!=OK:return {}
 var names=reader.get_files();var total=0;var files={}
 if names.size()>4000 or "manifest.json" not in names:reader.close();return {}
 for name in names:
  if name=="events/":continue
  if files.has(name) or not allowed(name):reader.close();return {}
  var bytes=reader.read_file(name);total+=bytes.size()
  if total>MAX_BYTES:reader.close();return {}
  files[name]=bytes
 reader.close()
 var manifest=JSON.parse_string(files["manifest.json"].get_string_from_utf8())
 if not manifest is Dictionary or manifest.get("format")!="xiaolin-backup" or manifest.get("version")!=1 or not manifest.get("sha256") is Dictionary:return {}
 if manifest.sha256.size()!=files.size()-1:return {}
 for name in files:
  if name!="manifest.json" and manifest.sha256.get(name,"")!=digest(files[name]):return {}
 if not files.has("save.json") or not files.has("memory-deleted.json"):return {}
 var state=JSON.parse_string(files["save.json"].get_string_from_utf8());var deleted=JSON.parse_string(files["memory-deleted.json"].get_string_from_utf8())
 if not state is Dictionary or int(state.get("version",0)) not in [4,5] or not deleted is Array:return {}
 var archives={}
 for name in files:
  if name.begins_with("events/"):archives[name.get_file()]=files[name]
 return {"state":state,"deleted":deleted.filter(func(value):return value is String).slice(-10000),"archives":archives}
static func allowed(name: String) -> bool:
 return name in ["manifest.json","save.json","memory-deleted.json"] or (name.begins_with("events/") and name.count("/")==1 and name.ends_with(".jsonl") and Events.valid_day(name.get_file().get_basename()))
