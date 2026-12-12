class_name PetGrowth
extends RefCounted
const Events=preload("res://scripts/events.gd")
const Memory=preload("res://scripts/memory.gd")
static func fresh() -> Dictionary:
 return {"last_day":"","processed_counts":{},"food_counts":{},"toy_counts":{},"rest_places":{},"traits":{"curiosity":.65,"playful":.65,"lazy":.25,"friendly":.6},"trace":[],"milestones":[]}
static func clean(raw: Dictionary) -> Dictionary:
 var result=fresh()
 if raw.get("last_day") is String:result.last_day=raw.last_day.substr(0,10)
 for key in ["food_counts","toy_counts","rest_places","processed_counts"]:
  if not raw.get(key) is Dictionary:continue
  for name in raw[key].keys().slice(0,100):
   var value=raw[key][name]
   if name is String and (value is int or value is float) and is_finite(float(value)):result[key][name.substr(0,60)]=clampf(float(value),0,1000000)
 if raw.get("traits") is Dictionary:
  for key in result.traits:
   var value=raw.traits.get(key,result.traits[key])
   if (value is float or value is int) and is_finite(float(value)):result.traits[key]=clampf(float(value),fresh().traits[key]-.15,fresh().traits[key]+.15)
 if raw.get("trace") is Array:result.trace=raw.trace.filter(func(item):return item is Dictionary and item.get("day") is String and item.get("evidence_ids") is Array).slice(-180)
 if raw.get("milestones") is Array:result.milestones=raw.milestones.filter(func(item):return item is String).slice(-100)
 return result
static func reflect(stats: Dictionary,day: String,suppressed: Array=[]) -> Dictionary:
 var growth=stats.growth
 var entries=Events.on_day(stats.events,day)
 var processed=int(growth.processed_counts.get(day,0))
 if processed==entries.size():return {"changed":false,"memories":[]}
 var new_entries=entries.slice(mini(processed,entries.size()));var evidence=[];var foods={};var toys={};var places={};var seconds={}
 for entry in entries:evidence.append(entry.id)
 for entry in new_entries:
  match entry.kind:
   "food":foods[str(entry.data.get("food","meal"))]=int(foods.get(str(entry.data.get("food","meal")),0))+1
   "toy":toys[str(entry.data.get("toy","ball"))]=int(toys.get(str(entry.data.get("toy","ball")),0))+1
   "rest_spot":
    var point="%d,%d"%[roundi(float(entry.data.get("x",0))/80),roundi(float(entry.data.get("y",0))/80)];places[point]=int(places.get(point,0))+1
   "activity":
    var action=str(entry.data.get("action","idle"));seconds[action]=float(seconds.get(action,0))+float(entry.data.get("seconds",0))
 for pair in [[foods,"food_counts"],[toys,"toy_counts"],[places,"rest_places"]]:
  for key in pair[0]:growth[pair[1]][key]=float(growth[pair[1]].get(key,0))+float(pair[0][key])
 var created=[]
 if not evidence.is_empty():
  var key="daily:"+day
  if "key:"+key not in suppressed:
   var id=""
   for memory in stats.memories:
    if memory.get("logical_key","")==key:id=memory.id;memory.content=Events.summary(stats.events,day);memory.updated=Time.get_unix_time_from_system();break
   if id=="":id=Memory.remember(stats.memories,Events.summary(stats.events,day),"autobiography","local_event_summary")
   for memory in stats.memories:
    if memory.id==id:memory.evidence_ids=evidence.slice(-128);memory.logical_key=key;memory.derived=true;memory.evidence_events=entries.slice(-128).duplicate(true)
   created.append(id)
 # Rebuild candidates from bounded evidence across days, not just today's counters.
 var groups={}
 var observed={}
 var sources_today=entries.duplicate()
 for trace in growth.trace.slice(-30):
  if trace.day!=day and "key:daily:"+trace.day not in suppressed:
   sources_today.append_array(Events.clean(trace.get("evidence_events",[]),128))
 for event in sources_today:
  if observed.has(event.id) or event.id in suppressed:continue
  observed[event.id]=true
  var kind=event.kind
  var value=""
  match kind:
   "food","toy":value=str(event.data.get(kind,""))
   "rest_spot":
    kind="rest";value="%d,%d"%[roundi(float(event.data.get("x",0))/80),roundi(float(event.data.get("y",0))/80)]
   "outfit":value=str(event.data.get("name",""))
   "activity":
    if not str(event.data.get("action","")).begins_with("exercise:") or event.data.get("result")!="完成":continue
    kind="sport";value=str(event.data.get("name",""))
  if value.is_empty():continue
  if not groups.has(kind):groups[kind]={}
  if not groups[kind].has(value):groups[kind][value]=[]
  groups[kind][value].append(event)
 for kind in groups:
  var best=""
  for value in groups[kind]:
   if best=="" or groups[kind][value].size()>groups[kind][best].size():best=value
  var supporting=groups[kind][best]
  if supporting.size()<3 or not supporting.any(func(event):return event.day==day):continue
  var key="habit:"+kind+":"+best
  if "key:"+key in suppressed:continue
  var existing={}
  for memory in stats.memories:
   if memory.get("logical_key","")==key:existing=memory;break
  var snapshots=existing.get("evidence_events",[]).duplicate(true);var known={}
  for event in snapshots:known[event.id]=true
  for event in supporting:
   if not known.has(event.id):snapshots.append(event);known[event.id]=true
  snapshots=snapshots.slice(-128)
  if snapshots.size()<3:continue
  var label=best
  if kind=="food":label=str(preload("res://scripts/life.gd").settings().foods.get(best,{}).get("name",best))
  if kind=="toy":label={"ball":"球","feather":"羽毛","mouse":"小老鼠"}.get(best,best)
  var content={"food":"实际记录中常选择的食物：","toy":"实际记录中常玩的玩具：","rest":"多次休息的位置网格：","sport":"我多次完成的运动：","outfit":"我常穿的衣服："}[kind]+label+"（可追溯 %d 次）"%snapshots.size()
  var id=str(existing.get("id",""))
  if id=="":id=Memory.remember(stats.memories,content,"procedure","local_event_rules")
  var sources=[]
  for event in snapshots:sources.append(event.id)
  for memory in stats.memories:
   if memory.id==id:memory.content=content;memory.updated=Time.get_unix_time_from_system();memory.evidence_ids=sources;memory.evidence_events=snapshots;memory.logical_key=key;memory.derived=true;memory.inferred=true
 seconds={}
 for entry in entries:
  if entry.kind=="activity":
   var action=str(entry.data.get("action","idle"));seconds[action]=float(seconds.get(action,0))+float(entry.data.get("seconds",0))
 var delta=.005 if float(seconds.get("walk",0))+float(seconds.get("toy_chase",0))>300 else -.002 if float(seconds.get("slack",0))>300 else 0.0
 var old_delta=0.0
 for trace in growth.trace:
  if trace.day==day:old_delta=float(trace.get("change",{}).get("curiosity",0))
 growth.traits.curiosity=clampf(float(growth.traits.curiosity)+delta-old_delta,.5,.8)
 growth.trace=growth.trace.filter(func(trace):return trace.day!=day)
 growth.trace.append({"day":day,"evidence_ids":evidence.slice(-128),"change":{"curiosity":delta},"reason":"依据实际探索和休息记录，缓慢调整活动倾向","evidence_events":entries.slice(-128).duplicate(true)});growth.trace=growth.trace.slice(-180)
 growth.last_day=day;growth.processed_counts[day]=entries.size()
 if growth.processed_counts.size()>180:growth.processed_counts.erase(growth.processed_counts.keys()[0])
 return {"changed":true,"memories":created}
static func affinity(entries: Array,kind: String,value: String) -> float:
 var key="habit:"+kind+":"+value
 for entry in entries:
  if entry.get("source")=="local_event_rules" and entry.get("logical_key")==key and entry.get("status","active")=="active" and entry.get("confirmed",false) and not entry.get("sensitive",false):
   var age=maxf(0,Time.get_unix_time_from_system()-float(entry.updated))/86400
   return minf(1,entry.get("evidence_ids",[]).size()/8.0)/(1+age/30)
 return 0
static func preferred_place(growth: Dictionary) -> Array:
 var best="";var count=2.0
 for key in growth.rest_places:
  if float(growth.rest_places[key])>count:best=key;count=float(growth.rest_places[key])
 if best=="":return []
 var parts=best.split(",")
 return [int(parts[0])*80,int(parts[1])*80] if parts.size()==2 else []
static func filter_deleted(growth: Dictionary,deleted: Array):
 var retained=[]
 for trace in growth.trace:
  if "key:daily:"+str(trace.day) in deleted:continue
  trace.evidence_ids=trace.evidence_ids.filter(func(id):return id not in deleted)
  trace.evidence_events=trace.get("evidence_events",[]).filter(func(event):return str(event.get("id","")) not in deleted)
  if not trace.evidence_ids.is_empty():retained.append(trace)
 growth.trace=retained
static func milestones(stats: Dictionary,event: Dictionary,suppressed: Array=[]) -> Array:
 var candidates={}
 if event.kind=="game" and float(event.data.get("score",0))>0:candidates["first-game"]="第一次一起完成小游戏"
 if int(stats.pet.interactions)>=50:candidates["fifty-interactions"]="已经积累了五十次桌边互动"
 if int(stats.pet.days)>=7:candidates["seven-days"]="迎来了第七个相伴的日子"
 if float(stats.life.trust)>=60:candidates["familiar"]="在长期相处中逐渐变得熟悉"
 var created=[]
 for key in candidates:
  if key in stats.growth.milestones:continue
  if "key:milestone:"+key in suppressed:
   stats.growth.milestones.append(key)
   continue
  var id=Memory.remember(stats.memories,candidates[key],"relationship","local_milestone")
  if id.is_empty():continue
  stats.growth.milestones.append(key)
  for memory in stats.memories:
   if memory.id==id:memory.derived=true;memory.logical_key="milestone:"+key;memory.evidence_ids=[event.id];memory.evidence_events=[event.duplicate(true)];memory.importance=80
  created.append(candidates[key])
 return created
