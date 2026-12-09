class_name PetMemory
extends RefCounted
const TYPES=["fact","episode","relationship","autobiography","procedure","reflection"]
static func clean(raw: Array) -> Array:
 var result: Array=[];var ids={}
 for entry in raw.slice(-1000):
  if not entry is Dictionary: continue
  var text=entry.get("content","")
  if not text is String or text.strip_edges().is_empty(): continue
  var id=str(entry.get("id",""))
  if id.is_empty() or ids.has(id) or str(entry.get("type","")) not in TYPES: continue
  var d={"id":id.substr(0,80),"type":entry.type,"content":text.substr(0,2000),"source":str(entry.get("source","user")).substr(0,100),"tags":[],"created":0.0,"updated":0.0,"last_used":0.0,"uses":0,"importance":50.0,"confidence":1.0,"auto_update":false,"confirmed":bool(entry.get("confirmed",false)),"inferred":bool(entry.get("inferred",false)),"sensitive":bool(entry.get("sensitive",false)),"pinned":bool(entry.get("pinned",false))}
  for key in ["created","updated","last_used","importance","confidence","uses"]:
   var value=entry.get(key,d[key])
   if (value is float or value is int) and is_finite(float(value)): d[key]=maxf(0,float(value))
  if entry.get("tags") is Array:
   for tag in entry.tags.slice(0,12):
    if tag is String: d.tags.append(tag.substr(0,40))
  ids[id]=true;result.append(d)
 return result
static func remember(entries: Array,text: String,kind="fact",source="user",confirmed=true) -> String:
 text=text.strip_edges().substr(0,2000)
 if text.is_empty() or kind not in TYPES: return ""
 for entry in entries:
  if entry.content==text and entry.type==kind: return entry.id
 var now=Time.get_unix_time_from_system()
 var id="%d-%s"%[Time.get_ticks_usec(),str(randi())]
 entries.append({"id":id,"type":kind,"content":text,"source":source,"tags":[],"created":now,"updated":now,"last_used":0.0,"uses":0,"importance":50.0,"confidence":1.0,"auto_update":false,"confirmed":confirmed,"inferred":not confirmed,"sensitive":false,"pinned":false})
 if entries.size()>1000:
  for i in range(entries.size()):
   if not entries[i].get("pinned",false): entries.remove_at(i);break
 return id
static func retrieve(entries: Array,query: String,limit=5) -> Array:
 var scored=[];var text=query.to_lower();var now=Time.get_unix_time_from_system()
 for entry in entries:
  if entry.get("sensitive",false) or not entry.get("confirmed",false): continue
  var hay=str(entry.content).to_lower()+" "+" ".join(entry.get("tags",[]))
  var hits=0
  for i in range(maxi(0,text.length()-1)):
   var token=text.substr(i,2)
   if token.strip_edges().length()==2 and hay.contains(token): hits+=1
  if hits==0: continue
  scored.append({"entry":entry,"score":hits*10+float(entry.importance)*.05+(10 if entry.get("pinned",false) else 0)})
 scored.sort_custom(func(a,b):return a.score>b.score)
 var result=[];var budget=0
 for item in scored.slice(0,clampi(limit,0,8)):
  if budget+str(item.entry.content).length()>2400: break
  result.append(item.entry.duplicate(true));budget+=str(item.entry.content).length()
  item.entry.last_used=now;item.entry.uses+=1
 return result
static func forget(entries: Array,id: String):
 for i in range(entries.size()-1,-1,-1):
  if entries[i].id==id: entries.remove_at(i)
