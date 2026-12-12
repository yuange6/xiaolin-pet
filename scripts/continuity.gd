extends RefCounted
const Events=preload("res://scripts/events.gd")
const Memory=preload("res://scripts/memory.gd")
static func relative_day(today: String,days: int) -> String:
 return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today+"T00:00:00")-86400*days)
static func target_day(text: String,today: String) -> String:
 for pair in [["昨天",1],["昨日",1],["前天",2],["今天",0]]:
  if text.contains(pair[0]):return relative_day(today,pair[1])
 var re=RegEx.new();re.compile("[0-9]{4}-[0-9]{2}-[0-9]{2}")
 var m=re.search(text)
 return m.get_string() if m else ""
static func open_plans(entries: Array) -> Array:
 var result=[]
 for i in range(entries.size()-1,-1,-1):
  var e=entries[i]
  if e.get("source")=="user_plan" and e.get("confirmed") and e.get("status","active")=="active" and not e.get("sensitive",false):
   result.append(e)
 return result
static func plan_reply(entries: Array,message: String) -> String:
 var plans=open_plans(entries)
 if message in ["还有什么约定","还有什么约定？","我的约定"]:
  if plans.is_empty():return "我这里还没有待办的约定。"
  return "我们还约好了这些事。\n"+"\n".join(plans.map(func(e):return e.content))
 for verb in ["约定","完成约定","取消约定"]:
  if not message.begins_with(verb+"：") and not message.begins_with(verb+":"):continue
  var body=message.substr(verb.length()+1).strip_edges()
  if body.is_empty() or body.length()>100 or Memory.sensitive_text(body):return "写一句不含敏感信息的短约定吧，最多 100 个字。"
  for item in plans:
   if item.content!=body:continue
   if verb=="约定":return "这件事已经记下了。"
   item.status="superseded";item.pinned=false
   item.updated=Time.get_unix_time_from_system()
   item.tags=["已完成" if verb=="完成约定" else "已取消"]
   return "好，这件事已经划掉了。"
  if verb!="约定":return "没有找到这条约定。说「我的约定」可以查看原文。"
  if plans.size()>=8:return "先处理一件旧约定吧，我最多同时记八件。"
  var id=Memory.remember(entries,body,"relationship","user_plan")
  for item in entries:
   if item.id==id and item.source=="user_plan":
    item.pinned=true;item.status="active";item.tags=["待办"];item.importance=90
    return "记下了。下次问我「我的约定」就能接着聊，我不会自动执行。"
  return "没能添加，请检查回忆面板里是否已有相同记录。"
 return ""
static func diary(entries: Array,day: String) -> String:
 if entries.is_empty():return "那天没有留下活动记录。"
 var summary=Events.summary(entries,day).trim_prefix(day+"：")
 if summary=="没有足够的活动记录。":return summary
 return day+"，我"+summary
static func interests(entries: Array) -> Array:
 var habits=[]
 for e in entries:
  if e.type=="procedure" and e.get("status","active")=="active" and e.get("confirmed",false) and not e.get("sensitive",false) and e.get("source","")=="local_event_rules" and not str(e.get("logical_key","")).begins_with("habit:rest:"):
   habits.append(str(e.content).substr(0,80))
 return habits.slice(-3)
