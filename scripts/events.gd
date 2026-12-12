class_name PetEvents
extends RefCounted
const KINDS=["outfit","activity","food","drink","touch","toy","game","focus","discovery","return","rest_spot","chat","milestone"]
static func clean(raw: Array,limit=4000) -> Array:
 var result=[];var ids={}
 for entry in raw.slice(-limit):
  if not entry is Dictionary or str(entry.get("kind","")) not in KINDS:continue
  var id=str(entry.get("id",""));var at=entry.get("at",0)
  if id.is_empty() or ids.has(id) or not (at is int or at is float) or not is_finite(float(at)):continue
  var payload={}
  if entry.get("data") is Dictionary:
   for key in ["action","food","toy","game","name","result","seconds","score","x","y"]:
    var value=entry.data.get(key)
    if value is String:payload[key]=value.substr(0,160)
    elif (value is float or value is int) and is_finite(float(value)):payload[key]=clampf(float(value),-100000,100000000)
  result.append({"id":id.substr(0,80),"kind":entry.kind,"at":float(at),"day":str(entry.get("day",Time.get_date_string_from_unix_time(int(at)+int(Time.get_time_zone_from_system().bias)*60))).substr(0,10),"data":payload});ids[id]=true
 return result
static func record(stats: Dictionary,kind: String,payload: Dictionary,at=-1.0) -> String:
 if kind not in KINDS:return ""
 if not stats.has("events"):stats.events=[]
 if at<0:at=Time.get_unix_time_from_system()
 var id="event-%d-%s"%[Time.get_ticks_usec(),str(randi())]
 var entry=clean([{"id":id,"kind":kind,"at":at,"day":Time.get_date_string_from_unix_time(int(at)+int(Time.get_time_zone_from_system().bias)*60),"data":payload}])
 if entry.is_empty():return ""
 stats.events.append(entry[0]);stats.events=stats.events.slice(-4000);return id
static func on_day(entries: Array,day: String) -> Array:
 var result=[]
 for entry in entries:
  if str(entry.get("day",Time.get_date_string_from_unix_time(int(entry.at))))==day:result.append(entry)
 return result
static func summary(entries: Array,day: String) -> String:
 var chats=0;var clothes={};var sports=[]
 var activities={};var foods={};var games={};var touches=0;var drinks=0
 for entry in on_day(entries,day):
  var data=entry.data
  match entry.kind:
   "chat":chats+=1
   "outfit":clothes[str(data.get("name","原装"))]=true
   "activity":
    if str(data.get("action","")).begins_with("exercise:"):
     sports.append("%s %d 秒（%s）"%[data.get("name","运动"),int(data.get("seconds",0)),data.get("result","已记录")]);continue
    activities[str(data.get("action","idle"))]=float(activities.get(str(data.get("action","idle")),0))+float(data.get("seconds",0))
   "food":foods[str(data.get("name",data.get("food","食物")))]=int(foods.get(str(data.get("name",data.get("food","食物"))),0))+1
   "game":games[str(data.get("game","小游戏"))]=true
   "touch":touches+=1
   "drink":drinks+=1
 var labels={"read":"看书","write":"写字","computer":"用小电脑","idle":"发呆","sit":"坐着休息","look":"观察周围","walk":"散步","jog":"慢跑","sprint":"短跑","sleep":"睡觉","work":"陪伴工作","slack":"摸鱼","groom":"整理毛发","toy_chase":"追玩具","rope":"跳绳","aerobic":"健身操"}
 var parts: Array[String]=[]
 for action in activities:
  if float(activities[action])>=60:parts.append(str(labels.get(action,action))+" %d 分钟"%int(float(activities[action])/60))
 if not foods.is_empty():parts.append("吃过"+"、".join(foods.keys()))
 if not games.is_empty():parts.append("玩了"+"、".join(games.keys()))
 if chats:parts.append("聊了 %d 轮"%chats)
 if clothes:parts.append("换上过"+"、".join(clothes.keys()))
 if sports:parts.append("、".join(sports.slice(-4)))
 if touches>0:parts.append("有 %d 次温柔互动"%touches)
 if drinks>0:parts.append("喝了 %d 次水"%drinks)
 return day+"："+("；".join(parts)+"。" if not parts.is_empty() else "没有足够的活动记录。")

static func valid_day(day: String) -> bool:
 var expression=RegEx.new();expression.compile("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
 return expression.search(day)!=null
static func append_archive(entry: Dictionary) -> bool:
 var day=str(entry.get("day",""))
 if not valid_day(day):return false
 DirAccess.make_dir_recursive_absolute("user://events")
 var path="user://events/"+day+".jsonl"
 var file=FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
 if not file:return false
 file.seek_end();file.store_line(JSON.stringify(entry));file.flush();file.close();return true
static func read_archive(day: String,deleted: Array=[]) -> Array:
 if not valid_day(day) or "key:daily:"+day in deleted:return []
 var path="user://events/"+day+".jsonl"
 if not FileAccess.file_exists(path):return []
 var file=FileAccess.open(path,FileAccess.READ)
 if not file or file.get_length()>32*1024*1024:return []
 var entries=[];var parser=JSON.new()
 while not file.eof_reached() and entries.size()<100000:
  var line=file.get_line()
  if parser.parse(line)==OK and parser.data is Dictionary and str(parser.data.get("id","")) not in deleted:entries.append(parser.data)
 file.close();return clean(entries,100000)
static func erase_archive(day: String) -> bool:
 if not valid_day(day):return false
 var path="user://events/"+day+".jsonl"
 return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path)==OK
