extends Node
const Dialogue=preload("res://scripts/dialogue.gd")
const Backup=preload("res://scripts/backup.gd")
const Growth=preload("res://scripts/growth.gd")
const Events=preload("res://scripts/events.gd")
const Memory=preload("res://scripts/memory.gd")
const Life=preload("res://scripts/life.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Emotion=preload("res://scripts/emotion.gd")
const PATH="user://save.json"
var data: Dictionary
var deleted_memory_ids: Array=[]
var notice=""
var timer=0.0
var rng=RandomNumberGenerator.new()
func fresh() -> Dictionary:
 return {"version":5,"deletion_epoch":"","instance_id":Crypto.new().generate_random_bytes(16).hex_encode(),"events":[],"growth":Growth.fresh(),"short_term":[],"usage":{"requests":0,"tokens":0,"missing":0,"failures":0,"cancelled":0},"chat_settings":{"economy":false,"keep_turns":false,"local_only":false,"global_hotkey":true,"auto_hide":90.0,"proactive_cooldown":900.0,"explore_interval":120.0,"exercise_interval":600.0,"quiet_start":23,"quiet_end":8},"props":{},"memories":[],"life_schema":1,"life":Life.fresh(),"gold":80,"food":8,"bond":0,"mood":85.0,"hunger":85.0,"energy":90.0,"personality":[0,0,0],"quiet":false,"last":Time.get_unix_time_from_system(),"playtime":0.0,"collections":{},"pet_diary":[],"owned":[],"wear":{"outfit":"","head":"","neck":"","brooch":""},"emotion":Emotion.fresh(),"pet":{"roam":true,"office":true,"edges":true,"whole_screen":true,"icons":false,"scale":1.0,"position":[],"sleep":false,"discoveries":0,"last_discovery":0.0,"snack_day":"","last_pet":0.0,"last_touch":0.0,"focus_end":0.0,"favorite_spot":[],"snack_choice":0,"tastes":[0,0,0],"interactions":0,"first_day":Time.get_date_string_from_system(),"last_day":"","days":0,"dizziness":0.0,"fatigue":0.0,"body_weight":50.0,"last_outfit_change":0.0,"outfit_recent":[],"new_outfit":""},"legacy":{}}
func _ready():
 rng.randomize(); data=fresh()
 if FileAccess.file_exists("user://memory-deleted.json"):
  var parser=JSON.new()
  if parser.parse(FileAccess.get_file_as_string("user://memory-deleted.json"))==OK and parser.data is Array:deleted_memory_ids=parser.data.filter(func(id):return id is String).slice(-10000)
 var loaded=read_file(PATH)
 if loaded.is_empty():
  loaded=read_file(PATH+".bak")
  if not loaded.is_empty(): notice="已恢复上次有效备份"
 if not loaded.is_empty(): data=sanitize(loaded)
 var hours=clampf((Time.get_unix_time_from_system()-float(data.last))/3600,0,168)
 # Offline absence is rest, never a relationship penalty.
 data.energy=minf(100,data.energy+hours*8)
 data.life.stress=maxf(0,float(data.life.stress)-hours*4)
 data.pet.dizziness=maxf(0,float(data.pet.dizziness)-hours*10800)
 data.pet.fatigue=maxf(0,float(data.pet.fatigue)-hours*7200)
 data.emotion.anger=maxf(0,data.emotion.anger-hours*30)
 restock(); var today=Time.get_date_string_from_system()
 if data.pet.last_day!=today: data.pet.last_day=today; data.pet.days+=1
 roll_day()
func numeric(value,default_value: float=0) -> float:
 if (value is float or value is int) and is_finite(float(value)): return float(value)
 return default_value
func sanitize(old: Dictionary) -> Dictionary:
 var d=fresh()
 for k in d:
  if old.has(k) and typeof(old[k])==typeof(d[k]): d[k]=old[k]
  elif old.has(k) and typeof(d[k]) in [TYPE_INT,TYPE_FLOAT]: d[k]=maxf(0,numeric(old[k],d[k]))
 if d.instance_id.length()!=32 or not d.instance_id.is_valid_hex_number(false):d.instance_id=Crypto.new().generate_random_bytes(16).hex_encode()
 var p=fresh().pet
 if d.pet is Dictionary:
  for k in p:
   if not d.pet.has(k): continue
   if typeof(d.pet[k])==typeof(p[k]): p[k]=d.pet[k]
   elif typeof(p[k]) in [TYPE_INT,TYPE_FLOAT]: p[k]=maxf(0,numeric(d.pet[k],p[k]))
 p.outfit_recent=p.outfit_recent.filter(func(id):return id is String and (id=="" or Catalog.slot(id)=="outfit")).slice(-3)
 if p.new_outfit not in d.owned: p.new_outfit=""
 p.dizziness=clampf(numeric(p.dizziness),0,100);p.fatigue=clampf(numeric(p.fatigue),0,100);p.body_weight=clampf(numeric(p.body_weight,50),0,100)
 var props={}
 for key in d.props:
  var point=d.props[key]
  if key not in ["nest","bed","sofa","water","food","desk","book","computer","scale","mat","treadmill"] or not point is Array or point.size()!=2:continue
  if not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float):continue
  if is_finite(float(point[0])) and is_finite(float(point[1])):props[key]=[clampf(float(point[0]),-100000,100000),clampf(float(point[1]),-100000,100000)]
 d.props=props
 d.events=Events.clean(d.events).filter(func(entry):return entry.id not in deleted_memory_ids and "key:daily:"+str(entry.day) not in deleted_memory_ids)
 d.growth=Growth.clean(d.growth)
 Growth.filter_deleted(d.growth,deleted_memory_ids)
 for deleted in deleted_memory_ids:
  if str(deleted).begins_with("key:habit:"):
   var parts=str(deleted).split(":")
   if parts.size()>=4:
    var bucket={"food":"food_counts","toy":"toy_counts","rest":"rest_places"}.get(parts[2],"")
    if bucket!="":d.growth[bucket].erase(":".join(parts.slice(3)))
 d.memories=Memory.filter_deleted(Memory.clean(d.memories),deleted_memory_ids)
 d.short_term=d.short_term.filter(func(entry):return entry is Dictionary and entry.get("role") in ["user","assistant"] and entry.get("content") is String and str(entry.content).length()<=4000).slice(-12)
 var usage=fresh().usage
 for key in usage:usage[key]=int(clampf(numeric(d.usage.get(key),0),0,1e12))
 d.usage=usage
 var chat_defaults=fresh().chat_settings
 for key in chat_defaults:
  if key in ["economy","local_only","keep_turns"]:chat_defaults[key]=d.chat_settings.get(key,false)==true;continue
  if key=="global_hotkey":chat_defaults[key]=bool(d.chat_settings.get(key,true));continue
  chat_defaults[key]=clampf(numeric(d.chat_settings.get(key),chat_defaults[key]),0,23 if key in ["quiet_start","quiet_end"] else 86400)
 if not d.chat_settings.has("keep_turns") and not d.short_term.is_empty():chat_defaults.keep_turns=true
 d.chat_settings=chat_defaults
 if not chat_defaults.keep_turns or (not deleted_memory_ids.is_empty() and d.deletion_epoch!=JSON.stringify(deleted_memory_ids).sha256_text()):
  d.short_term=[]
 d.life=Life.clean(d.life)
 # Existing body weight becomes the baseline of the new energy ledger.
 if not old.has("life"): d.life.energy_balance=(float(p.body_weight)-50)/float(Life.settings().weight_per_energy)
 d.pet=p; d.pet.scale=clampf(numeric(p.scale,1),.75,1.5)
 for key in ["position","favorite_spot"]:
  if p[key].size()!=2 or not (p[key][0] is float or p[key][0] is int) or not (p[key][1] is float or p[key][1] is int): p[key]=[]
 if p.tastes.size()!=3: p.tastes=[0,0,0]
 for i in range(3): p.tastes[i]=clampf(numeric(p.tastes[i]),0,100000)
 p.snack_choice=clampi(int(p.snack_choice),0,2)
 if d.personality.size()!=3: d.personality=[0,0,0]
 for i in range(3): d.personality[i]=clampf(numeric(d.personality[i]),0,1000000)
 for key in ["hunger","energy","mood"]: d[key]=clampf(numeric(d[key]),0,100)
 d.food=clampi(int(d.food),0,100000); d.gold=clampf(numeric(d.gold),0,10000000)
 d.pet_diary=d.pet_diary.filter(func(v):return v is String).slice(-80)
 for key in deleted_memory_ids:
  if str(key).begins_with("key:daily:"):
   var stamp=str(key).substr(10)+"："
   d.pet_diary=d.pet_diary.filter(func(line):return not line.contains(stamp))
 var owned=[]
 for id in d.owned:
  if id is String and not Catalog.item(id).is_empty() and id not in owned: owned.append(id)
 d.owned=owned
 var wear=fresh().wear
 for k in wear:
  var id=str(d.wear.get(k,""))
  if id in owned and Catalog.slot(id)==k: wear[k]=id
 var removed=[]
 for id in old.get("owned",[]):
  if id is String and Catalog.item(id).is_empty():removed.append(id)
 if not removed.is_empty():d.legacy.removed_accessories=removed.slice(-100)
 var old_wear=old.get("wear",{})
 if old_wear is Dictionary:
  var retired={}
  for key in ["head","neck","brooch"]:
   if str(old_wear.get(key,""))!="":retired[key]=old_wear[key]
  if not retired.is_empty():d.legacy.retired_wear=retired
 wear.head="";wear.neck="";wear.brooch=""
 d.wear=wear; d.emotion=Emotion.clean(d.emotion)
 var collections={}
 for key in d.collections:
  if key is String and numeric(d.collections[key])>0: collections[key.substr(0,48)]=int(numeric(d.collections[key]))
 d.collections=collections
 if int(old.get("version",0))==4:
  for k in ["xp","materials","gear","gems","skills","partners","quest","arcade","expedition"]:
   if old.has(k): d.legacy[k]=old[k]
 d.version=5
 return d
func read_file(path: String) -> Dictionary:
 if not FileAccess.file_exists(path): return {}
 var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
 if parsed is Dictionary and int(numeric(parsed.get("version",0))) in [1,2,3,4,5]: return parsed
 return {}
func write_save() -> bool:
 data.deletion_epoch=JSON.stringify(deleted_memory_ids).sha256_text()
 data.last=Time.get_unix_time_from_system()
 var f=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
 if not f: notice="保存失败，请检查磁盘空间"; return false
 f.store_string(JSON.stringify(data)); f.flush(); f.close()
 if not read_file(PATH).is_empty() and DirAccess.copy_absolute(PATH,PATH+".bak")!=OK: return false
 return DirAccess.rename_absolute(PATH+".tmp",PATH)==OK
func restore() -> bool:
 var restored=read_file(PATH+".bak")
 if restored.is_empty(): return false
 data=sanitize(restored); return write_save()
func diary(text: String):
 data.pet_diary.append(Time.get_datetime_string_from_system().replace("T"," ")+"  "+text); data.pet_diary=data.pet_diary.slice(-80)
func restock():
 var today=Time.get_date_string_from_system()
 if data.pet.snack_day!=today: data.pet.snack_day=today; data.food=maxi(int(data.food),8)
func pet_care(kind: String) -> Dictionary:
 var now=Time.get_unix_time_from_system()
 var is_feed=kind=="feed"
 var local_line=Dialogue.touch(kind,data)
 if is_feed:
  if data.hunger>95: return {"ok":false,"text":"吃饱啦，点心留着下次。"}
  if data.food<1: return {"ok":false,"text":"先歇一歇，明天还有点心。"}
  Life.feed(data,["biscuit","fruit","milk"][int(data.pet.snack_choice)]); data.personality[0]+=1
  var chosen=int(data.pet.snack_choice); data.pet.tastes[chosen]+=1
  Emotion.react(data.emotion,kind,chosen==data.pet.tastes.find(data.pet.tastes.max()))
 else:
  # Every touch animates; bonding and mood gains are rate-limited.
  if now-float(data.pet.last_touch)<5:
   return {"ok":true,"reward":false,"text":local_line if local_line!="" else Emotion.response(kind,data.emotion)}
  data.pet.last_touch=now
  if kind=="play" and data.energy<8: return {"ok":false,"text":"玩累了，先休息一下。"}
  if kind in ["play","double","paw"]: data.energy=maxf(0,data.energy-1); data.personality[2]+=1
  else: data.personality[1]+=1
  Emotion.react(data.emotion,kind)
 record_event("food" if is_feed else "touch",{"food":["biscuit","fruit","milk"][int(data.pet.snack_choice)],"name":Life.settings().foods[["biscuit","fruit","milk"][int(data.pet.snack_choice)]].name,"action":kind})
 Life.touch(data,kind)
 data.bond+=1; data.pet.interactions+=1; data.mood=clampf(data.emotion.comfort*.5+data.emotion.joy*.5+40-data.emotion.anger*.3,0,100)
 if is_feed or int(data.pet.interactions)%5==1: diary("吃到了点心" if is_feed else "和你轻轻互动，安心地蹭了蹭")
 write_save(); return {"ok":true,"reward":true,"text":local_line if local_line!="" else Emotion.response(kind,data.emotion)}
func rough():
 Emotion.react(data.emotion,"rough"); write_save()
func pet_discovery(roll: float=-1) -> Dictionary:
 var now=Time.get_unix_time_from_system()
 if now-float(data.pet.last_discovery)<60: return {"ok":false,"text":""}
 data.pet.last_discovery=now; data.pet.discoveries+=1
 if roll<0: roll=rng.randf()
 var pool: Array=[]
 if roll<.025:
  pool=Catalog.HIDDEN_OUTFITS.filter(func(item):return item.id not in data.owned)
 if pool.is_empty() and roll<.25:pool=Catalog.OUTFITS.duplicate()

 var result={"ok":true,"cosmetic":false,"id":"","text":""}
 if not pool.is_empty():
  var unseen=pool.filter(func(item): return item.id not in data.owned)
  if not unseen.is_empty(): pool=unseen
  var item=pool[rng.randi_range(0,pool.size()-1)]
  if item.id not in data.owned:
   data.owned.append(item.id); result.id=item.id; result.cosmetic=true; result.text=item.name
   if item.get("kind","")=="outfit": data.pet.new_outfit=item.id
  else: data.gold+=3; result.text="雪花币 ×3"
 else:
  var names=["窗边的雪花","星光纸片","冰晶羽毛","蓝色丝带","圆圆小石子","干净的落叶"]
  var name=names[rng.randi_range(0,names.size()-1)]; data.collections[name]=int(data.collections.get(name,0))+1; result.text=name
 Emotion.react(data.emotion,"discovery"); diary("在桌面活动时捡到了「"+result.text+"」"); write_save(); return result
func equip(id: String) -> bool:
 if id not in data.owned: return false
 var slot=Catalog.slot(id)
 if slot=="" or slot=="outfit": return false
 data.wear[slot]=id; write_save(); return true
func unequip(slot: String):
 if slot=="outfit": return
 if data.wear.has(slot): data.wear[slot]=""; write_save()
func _process(dt: float):
 timer+=dt; data.playtime+=dt
 if timer>=30:
  roll_day()
  timer=0; restock(); write_save()

func outfit_weights(month: int,hour: int) -> Dictionary:
 var season=Catalog.season_for_month(month);var mood=Emotion.tag(data.emotion);var weights={"":.45}
 for id in data.owned:
  var entry=Catalog.item(id)
  if entry.get("kind","")!="outfit": continue
  var weight=1.0
  if entry.get("season","")==season: weight+=3
  var fashion=str(entry.get("style","sweet"))
  if mood=="joy" and fashion in ["sweet","fresh"]: weight+=2
  elif mood=="sadness" and fashion=="cozy": weight+=3
  elif mood=="anger" and fashion=="cool": weight+=2
  elif mood=="comfort" and fashion in ["cozy","elegant"]: weight+=1.2
  if hour>=18 and fashion=="elegant": weight+=2
  weight+=1.5*Growth.affinity(data.memories,"outfit",Catalog.name_of(id))
  if id==data.pet.new_outfit: weight+=5
  if id==data.wear.outfit: weight*=.5
  if id in data.pet.outfit_recent: weight*=.6
  weights[id]=weight
 return weights
func maybe_change_outfit(now: float,month: int,hour: int) -> Dictionary:
 var fresh_found=str(data.pet.new_outfit)!=""
 if not fresh_found and now-float(data.pet.last_outfit_change)<900: return {"changed":false}
 var weights=outfit_weights(month,hour)
 if weights.size()<2: return {"changed":false}
 var total=0.0
 for weight in weights.values(): total+=float(weight)
 var value=rng.randf()*total;var chosen=""
 for id in weights:
  value-=float(weights[id])
  if value<=0:chosen=id;break
 data.pet.last_outfit_change=now;data.pet.new_outfit=""
 if chosen==data.wear.outfit:write_save();return {"changed":false}
 data.wear.outfit=chosen;data.pet.outfit_recent.append(chosen);data.pet.outfit_recent=data.pet.outfit_recent.slice(-3)
 diary("自己挑了一套「"+Catalog.name_of(chosen)+"」");write_save()
 return {"changed":true,"id":chosen,"name":Catalog.name_of(chosen)}

func forget_memory(id: String) -> bool:
 var ids=deleted_memory_ids.duplicate();var cascade=Memory.deletion_set(data.memories,id);var removed_content=[]
 for memory in data.memories:
  if memory.id not in cascade:continue
  removed_content.append(memory.content)
  var key=str(memory.get("logical_key",""))
  if memory.get("derived",false) and key!="":ids.append("key:"+key)
  if key.begins_with("daily:"):
   if not Events.erase_archive(key.substr(6)):return false
  if key.begins_with("habit:"):
   var parts=key.split(":");var bucket={"food":"food_counts","toy":"toy_counts","rest":"rest_places"}.get(parts[1],"")
   if bucket!="":data.growth[bucket].erase(":".join(parts.slice(2)))
  if memory.type=="autobiography":
   if key.begins_with("daily:"):
    for event in data.events:
     if event.day==key.substr(6) and event.id not in cascade:cascade.append(event.id)
   for source_id in memory.get("evidence_ids",[]):
    if source_id not in cascade:cascade.append(source_id)
 for removed_id in cascade:
  if removed_id not in ids:ids.append(removed_id)
 var file=FileAccess.open("user://memory-deleted.json.tmp",FileAccess.WRITE)
 if not file:return false
 file.store_string(JSON.stringify(ids.slice(-10000)));file.flush();file.close()
 if DirAccess.rename_absolute("user://memory-deleted.json.tmp","user://memory-deleted.json")!=OK:return false
 deleted_memory_ids=ids.slice(-10000);data.memories=Memory.filter_deleted(data.memories,deleted_memory_ids)
 Growth.filter_deleted(data.growth,deleted_memory_ids)
 data.events=data.events.filter(func(entry):return entry.id not in deleted_memory_ids)
 data.pet_diary=data.pet_diary.filter(func(entry):
  for content in removed_content:
   if str(entry).contains(content):return false
  return true
 )
 data.short_term=[]
 if not write_save():return false
 # A fallback snapshot must not retain the erased plaintext.
 return DirAccess.copy_absolute(PATH,PATH+".bak")==OK

func roll_day():
 var today=Time.get_date_string_from_system()
 if data.life.day!="" and data.life.day!=today:
  var day=str(data.life.day)
  var evidence=events_for_day(day)
  var summary=Events.summary(evidence,day)
  if not evidence.is_empty() and "key:daily:"+day not in deleted_memory_ids:diary(summary)
  var state=data.duplicate(false);state.events=evidence
  Growth.reflect(state,day,deleted_memory_ids)
  data.life.daily={}
 data.life.day=today
func record_event(kind: String,payload: Dictionary) -> String:
 var id=Events.record(data,kind,payload)
 if id!="" and not data.events.is_empty():
  if not Events.append_archive(data.events[-1]):notice="活动记录写入失败，请检查磁盘空间"
  elif data.events.size()>512 and data.events.size()%128==1:
   # Legacy rows may precede archived rows. Never assume a contiguous prefix.
   var archived={}
   var days={}
   var retained=[]
   var removed=0
   for e in data.events:
    if days.size()<8 and not days.has(e.day):
     days[e.day]=true
     for stored in Events.read_archive(e.day,deleted_memory_ids):archived[stored.id]=true
    if removed<256 and e.id!=id and (archived.has(e.id) or e.id in deleted_memory_ids or "key:daily:"+e.day in deleted_memory_ids):
     removed+=1
    else:retained.append(e)
   data.events=retained
  for milestone in Growth.milestones(data,data.events[-1],deleted_memory_ids):diary(milestone)
 return id
func reflect_now():
 var day=Time.get_date_string_from_system();var state=data.duplicate(false);state.events=events_for_day(day)
 return Growth.reflect(state,day,deleted_memory_ids)
func events_for_day(day: String) -> Array:
 var entries=Events.read_archive(day,deleted_memory_ids);var known={}
 for entry in entries:known[entry.id]=true
 for entry in Events.on_day(data.events,day):
  if not known.has(entry.id) and entry.id not in deleted_memory_ids:entries.append(entry)
 return entries

func export_backup(path: String) -> bool:
 return Backup.write(path,data,deleted_memory_ids)
func import_backup(path: String) -> bool:
 var restored=Backup.read(path)
 if restored.is_empty():return false
 var next_deleted=deleted_memory_ids.duplicate()
 for id in restored.deleted:
  if id not in next_deleted:next_deleted.append(id)
 var previous_deleted=deleted_memory_ids;deleted_memory_ids=next_deleted
 var next_state=sanitize(restored.state);deleted_memory_ids=previous_deleted
 var stage="user://events-import-"+str(Time.get_ticks_usec())
 if DirAccess.make_dir_recursive_absolute(stage)!=OK:return false
 for name in restored.archives:
  if "key:daily:"+name.get_basename() in next_deleted:continue
  var file=FileAccess.open(stage+"/"+name,FileAccess.WRITE)
  if not file:return false
  file.store_buffer(restored.archives[name]);file.close()
 var old_dir="user://events-before-import-"+str(Time.get_ticks_usec())
 var had_events=DirAccess.dir_exists_absolute("user://events")
 if had_events and DirAccess.rename_absolute("user://events",old_dir)!=OK:return false
 if DirAccess.rename_absolute(stage,"user://events")!=OK:
  if had_events:DirAccess.rename_absolute(old_dir,"user://events")
  return false
 var old_state=data;data=next_state;deleted_memory_ids=next_deleted
 var marker=FileAccess.open("user://memory-deleted.json.tmp",FileAccess.WRITE)
 if marker:marker.store_string(JSON.stringify(next_deleted));marker.close()
 if not marker or DirAccess.rename_absolute("user://memory-deleted.json.tmp","user://memory-deleted.json")!=OK or not write_save():
  data=old_state;deleted_memory_ids=previous_deleted
  DirAccess.rename_absolute("user://events",stage)
  if had_events:DirAccess.rename_absolute(old_dir,"user://events")
  var rollback=FileAccess.open("user://memory-deleted.json",FileAccess.WRITE)
  if rollback:rollback.store_string(JSON.stringify(previous_deleted));rollback.close()
  return false
 if had_events:
  for name in DirAccess.get_files_at(old_dir):DirAccess.remove_absolute(old_dir+"/"+name)
  DirAccess.remove_absolute(old_dir)
 return true
