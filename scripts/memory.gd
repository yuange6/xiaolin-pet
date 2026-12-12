class_name PetMemory
extends RefCounted
const TERMS={"接球":["打球","扔球","球赛"],"读书":["看书","阅读"],"运动":["跑步","慢跑","跳绳","锻炼"],"衣服":["穿搭","换装","裙子","服装"],"茶":["喝什么茶","茶饮","乌龙","茉莉茶","红茶","绿茶"],"名字":["称呼","叫什么","怎么叫"]}
static func terms(text: String) -> Dictionary:
 var result={}
 for token in TERMS:
  if text.contains(token):result[token]=true
  for synonym in TERMS[token]:
   if text.contains(synonym):result[token]=true;break
 return result
const TYPES=["fact","episode","relationship","autobiography","procedure","reflection"]
static func clean(raw: Array) -> Array:
 var result: Array=[];var ids={}
 for entry in raw.slice(-1000):
  if not entry is Dictionary: continue
  var text=entry.get("content","")
  if not text is String or text.strip_edges().is_empty(): continue
  var id=str(entry.get("id",""))
  if id.is_empty() or ids.has(id) or str(entry.get("type","")) not in TYPES: continue
  var d={"id":id.substr(0,80),"type":entry.type,"content":text.substr(0,2000),"source":str(entry.get("source","user")).substr(0,100),"tags":[],"created":0.0,"updated":0.0,"last_used":0.0,"uses":0,"importance":50.0,"confidence":1.0,"auto_update":false,"confirmed":bool(entry.get("confirmed",false)),"inferred":bool(entry.get("inferred",false)),"sensitive":bool(entry.get("sensitive",false)),"pinned":bool(entry.get("pinned",false)),"derived":bool(entry.get("derived",false)),"logical_key":str(entry.get("logical_key","")).substr(0,160),"status":str(entry.get("status","active")),"evidence_ids":[],"evidence_events":[],"conflicts":[]}
  for key in ["created","updated","last_used","importance","confidence","uses"]:
   var value=entry.get(key,d[key])
   if (value is float or value is int) and is_finite(float(value)): d[key]=maxf(0,float(value))
  if entry.get("tags") is Array:
   for tag in entry.tags.slice(0,12):
    if tag is String: d.tags.append(tag.substr(0,40))
  for field in ["evidence_ids","conflicts"]:
   if entry.get(field) is Array:d[field]=entry[field].filter(func(item):return item is String).slice(-4000)
  if entry.get("evidence_events") is Array:d.evidence_events=entry.evidence_events.filter(func(item):return item is Dictionary and item.get("id") is String and item.get("kind") is String).slice(-128)
  if d.status not in ["active","pending","superseded"]:d.status="active"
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
  # Keep pinned entries and preserve older high-value memories.
  var victim=-1
  var lowest=INF
  for i in range(entries.size()-1):
   var item=entries[i]
   if item.get("pinned",false) or item.get("status","active")=="pending":continue
   if item.get("status","active")=="active" and (item.get("source","") in ["user","user_confirmed_ai_suggestion"] or float(item.get("importance",0))>=80):continue
   var score=-1.0 if item.get("status","active")=="superseded" else float(item.get("importance",50))
   if score<lowest:
    lowest=score
    victim=i
  if victim<0:
   entries.pop_back()
   return ""
  entries.remove_at(victim)
 return id
static func retrieve(entries: Array,query: String,limit=5) -> Array:
 var scored=[];var text=query.strip_edges().to_lower().left(160);var concepts=terms(text);var now=Time.get_unix_time_from_system()
 for entry in entries:
  if entry.get("sensitive",false) or not entry.get("confirmed",false) or entry.get("status","active")!="active": continue
  var hay=str(entry.content).to_lower()+" "+" ".join(entry.get("tags",[]))
  if str(entry.get("logical_key","")).begins_with("habit:rest:"):continue
  var hits=0
  if text.length()==1 and not "的我你吗啊？?".contains(text) and hay.contains(text):hits=2
  if not concepts.is_empty():
   var tags=terms(hay.left(512))
   for concept in concepts:
    if tags.has(concept):hits+=2
  var matched={}
  if text.contains("颜色") and fact_key(entry.content)=="user:我最喜欢的颜色是":hits+=4
  if text.contains("名字") and fact_key(entry.content)=="user:name":hits+=4
  for i in range(maxi(0,text.length()-1)):
   var token=text.substr(i,2)
   if token not in ["什么","的是","我想","我们","你还","还记","记得","的吗","一下"] and token.strip_edges().length()==2 and not matched.has(token) and hay.contains(token):
    matched[token]=true;hits+=1
  if hits==0: continue
  var age=maxf(0,now-float(entry.get("updated",0)))/86400.0
  var relevance=hits*10*clampf(float(entry.get("confidence",1)),.1,1)+6.0/(1+age/30.0)
  relevance+=minf(2.0,log(1+float(entry.get("uses",0))))/(1+age/90)
  scored.append({"entry":entry,"score":relevance+float(entry.importance)*.05+(10 if entry.get("pinned",false) else 0)})
 scored.sort_custom(func(a,b):return a.score>b.score)
 var result=[];var budget=0
 for item in scored.slice(0,clampi(limit,0,8)):
  if budget+str(item.entry.content).length()>2400: continue
  result.append(item.entry.duplicate(true));budget+=str(item.entry.content).length()
  item.entry.last_used=now;item.entry.uses+=1
 return result
static func forget(entries: Array,id: String):
 for i in range(entries.size()-1,-1,-1):
  if entries[i].id==id: entries.remove_at(i)

static func fact_key(text: String) -> String:
 for prefix in ["我的名字是","我叫","以后叫我","请叫我"]:
  if text.begins_with(prefix):return "user:name"
 for prefix in ["我最喜欢的颜色是","我最喜欢的食物是","我的生日是","我的职业是","我住在"]:
  if text.begins_with(prefix):return "user:"+prefix
 for prefix in ["我不再喜欢","我不喜欢","我喜欢"]:
  if text.begins_with(prefix):return "preference:"+text.substr(prefix.length()).strip_edges().trim_suffix("。")
 return ""
static func sensitive_text(text: String) -> bool:
 for marker in ["密码","验证码","密钥","身份证","银行卡","手机号","api key","sk-"]:
  if text.to_lower().contains(marker):return true
 return false
static func candidate_allowed(text: String) -> bool:
 if text.strip_edges().is_empty() or sensitive_text(text):return false
 for marker in ["今天","刚才","现在","暂时","也许","可能","不确定","好像","？","?"]:
  if text.contains(marker):return false
 return true
static func propose_fact(entries: Array,text: String,source="user") -> Dictionary:
 text=text.strip_edges().substr(0,2000)
 if text.is_empty():return {"status":"empty","id":""}
 for entry in entries:
  if entry.type=="fact" and entry.content==text and entry.get("status","active")=="active":return {"status":"duplicate","id":entry.id}
 var key=fact_key(text);var conflicts=[]
 if key!="":
  for entry in entries:
   if entry.type=="fact" and entry.get("status","active")=="active" and fact_key(entry.content)==key:conflicts.append(entry.id)
 var id=remember(entries,text,"fact",source,conflicts.is_empty())
 if id.is_empty():return {"status":"full","id":""}
 for entry in entries:
  if entry.id==id:entry.sensitive=sensitive_text(text);entry.logical_key=key;entry.conflicts=conflicts;entry.status="active" if conflicts.is_empty() else "pending";entry.inferred=false
 return {"status":"added" if conflicts.is_empty() else "conflict","id":id}
static func resolve(entries: Array,id: String,choice: String):
 var candidate={}
 for entry in entries:
  if entry.id==id:candidate=entry;break
 if candidate.is_empty():return
 if choice=="old":forget(entries,id);return
 if choice=="new":
  for entry in entries:
   if entry.id in candidate.get("conflicts",[]):entry.status="superseded";entry.updated=Time.get_unix_time_from_system()
 candidate.status="active";candidate.confirmed=true;candidate.inferred=false;candidate.updated=Time.get_unix_time_from_system()
static func deletion_set(entries: Array,id: String) -> Array:
 var removed=[id];var changed=true
 while changed:
  changed=false
  for entry in entries:
   if entry.id in removed:continue
   for source_id in entry.get("evidence_ids",[]):
    if source_id in removed:removed.append(entry.id);changed=true;break
 return removed
static func filter_deleted(entries: Array,deleted: Array) -> Array:
 var blocked=deleted.duplicate();var changed=true
 while changed:
  changed=false
  for entry in entries:
   if entry.id in blocked:continue
   if "key:"+str(entry.get("logical_key","")) in blocked:blocked.append(entry.id);changed=true;continue
   for source_id in entry.get("evidence_ids",[]):
    if source_id in blocked:blocked.append(entry.id);changed=true;break
 return entries.filter(func(entry):return entry.id not in blocked)
