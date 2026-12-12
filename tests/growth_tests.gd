extends Node
const Memory=preload("res://scripts/memory.gd")
const Events=preload("res://scripts/events.gd")
const Growth=preload("res://scripts/growth.gd")
var total=0
var failures=0
func check(value: bool,message: String):
 total+=1
 if value:print("PASS "+message)
 else:failures+=1;push_error("FAIL "+message)
func _ready():call_deferred("run")
func run():
 var full=[]
 for i in range(1000):full.append({"id":str(i),"content":str(i),"type":"fact","importance":80,"pinned":false})
 full[1].importance=0;full[1].pinned=true
 full[2].importance=5
 Memory.remember(full,"new")
 check(full.size()==1000 and full[0].id=="0" and full[1].id=="1" and full[2].id=="3","capacity protects pinned and important memories")
 for item in full:item.pinned=true
 check(Memory.remember(full,"blocked")=="" and full.size()==1000 and full.back().content=="new","full pinned list rejects insertion")
 var state=Save.fresh()
 var utility=preload("res://scripts/utility.gd").new()
 var random=RandomNumberGenerator.new()
 state.life.thirst=45;utility.plan_recovery()
 check(utility.choose(state,{"focus":true},random)=="sit" and utility.queue.size()==2,"专注时暂停恢复计划")
 check(utility.choose(state,{},random)=="drink" and utility.choose(state,{},random)=="sit","先补水再休息")
 var private_entries=[]
 Memory.propose_fact(private_entries,"我的密码是测试占位")
 check(Memory.retrieve(private_entries,"密码").is_empty(),"敏感事实不进入模型上下文")
 check(not Memory.candidate_allowed("我今天可能想看书") and Memory.candidate_allowed("我喜欢薄荷绿"),"过滤临时和不确定候选")
 var permanent=[]
 for i in range(1000):permanent.append({"type":"fact","content":str(i),"id":str(i),"source":"user"})
 check(Memory.remember(permanent,"新摘要","reflection","local")=="" and permanent[0].id=="0","摘要不能覆盖明确保存的事实")
 var today=Time.get_date_string_from_system()
 Events.record(state,"chat",{});Events.record(state,"outfit",{"name":"薄荷茶裙"})
 Events.record(state,"activity",{"action":"exercise:run","name":"跑步","seconds":15,"result":"中途结束"})
 var summary=Events.summary(state.events,today)
 check(summary.contains("薄荷茶裙") and summary.contains("中途结束") and summary.contains("聊了 1 轮"),"日记区分运动中断、服装与聊天轮数")
 var memories=[]
 var first=Memory.propose_fact(memories,"我叫小圆")
 var second=Memory.propose_fact(memories,"我叫阿圆")
 check(first.status=="added" and second.status=="conflict","新旧身份事实产生可见冲突")
 check(Memory.retrieve(memories,"我叫阿圆").filter(func(entry):return entry.content=="我叫阿圆").is_empty(),"未确认冲突不进入事实上下文")
 Memory.resolve(memories,second.id,"new")
 check(memories[0].status=="superseded" and memories[1].confirmed,"采用新事实保留旧来源并更新状态")
 var original=Save.data.duplicate(true);Save.data=Save.fresh();var stats=Save.data
 for i in range(3):Events.record(stats,"food",{"food":"fruit","name":"水果"})
 Events.record(stats,"activity",{"action":"walk","seconds":720})
 var day=stats.events[0].day
 var result=Growth.reflect(stats,day)
 check(result.changed and not stats.memories.is_empty(),"真实事件生成自传与习惯")
 var habit=stats.memories.filter(func(entry):return entry.type=="procedure")
 check(habit.size()==1 and habit[0].evidence_events.size()==3,"习惯有三条实际事件依据")
 check(absf(stats.growth.traits.curiosity-.655)<.0001,"人格每天缓慢变化")
 Growth.reflect(stats,day)
 check(stats.growth.food_counts.fruit==3,"重复整理不会重复累积偏好")
 Events.record(stats,"food",{"food":"fruit","name":"水果"});Growth.reflect(stats,day)
 check(stats.growth.food_counts.fruit==4 and absf(stats.growth.traits.curiosity-.655)<.0001,"同日新增事件只处理增量且人格不重复增长")
 check(stats.memories.filter(func(entry):return entry.type=="autobiography").size()==1,"当天日记更新而不是反复复制")
 check(Events.summary(stats.events,day).contains("水果") and not Events.summary(stats.events,day).contains("蛋糕"),"日记列出实际食物而不补写经历")
 var habit_id=habit[0].id
 check(Save.forget_memory(habit_id),"可删除衍生习惯")
 Events.record(stats,"food",{"food":"fruit","name":"水果"});Growth.reflect(stats,day,Save.deleted_memory_ids)
 check(stats.memories.filter(func(entry):return entry.type=="procedure" and entry.get("logical_key")=="habit:food:fruit").is_empty(),"删除的习惯不会被自动整理重新生成")
 var episode=Memory.remember(stats.memories,"一起玩球","episode")
 var derived=Memory.remember(stats.memories,"那次一起玩球很开心","reflection")
 for entry in stats.memories:
  if entry.id==derived:entry.evidence_ids=[episode];entry.derived=true
 check(Memory.deletion_set(stats.memories,episode).has(derived),"删除来源时级联清理可识别反思")
 var fake={"version":5,"growth":{"traits":{"curiosity":99},"trace":[]},"events":[]}
 check(Save.sanitize(fake).growth.traits.curiosity<=.8,"导入无法越过稳定人格边界")
 var event={"id":"test-archive","kind":"drink","at":Time.get_unix_time_from_system(),"day":day,"data":{}}
 check(Events.append_archive(event) and Events.read_archive(day).filter(func(entry):return entry.id=="test-archive").size()==1,"事件日志可可靠持久化回读")
 var milestone_stats=Save.fresh()
 var game_event={"id":"synthetic-real-game-result","kind":"game","data":{"score":3},"day":day,"at":Time.get_unix_time_from_system()}
 check(Growth.milestones(milestone_stats,game_event).size()==1 and milestone_stats.memories[0].evidence_ids==[game_event.id],"共同经历里程碑有实际游戏结果依据")
 check(Growth.milestones(milestone_stats,game_event).is_empty(),"同一里程碑不会重复生成")
 var suppressed_stats=Save.fresh()
 check(Growth.milestones(suppressed_stats,game_event,["key:milestone:first-game"]).is_empty() and suppressed_stats.memories.is_empty(),"删除的里程碑不会由旧事件重新生成")
 Save.data=original;Save.write_save()
 print("GROWTH_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
