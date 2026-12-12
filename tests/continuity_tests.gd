extends Node
const C=preload("res://scripts/continuity.gd")
const M=preload("res://scripts/memory.gd")
var count=0
var fails=0
func check(ok,label):
 count+=1
 if not ok:fails+=1;push_error(label)
func _ready():
 Save.data=Save.fresh()
 Save.deleted_memory_ids=[]
 var state=Save.data
 var id=state.instance_id
 check(id.length()==32 and Save.fresh().instance_id!=id,"fresh identity")
 check(Save.sanitize(JSON.parse_string(JSON.stringify(state))).instance_id==id,"persist instance")
 check(not state.chat_settings.keep_turns,"private by default")
 var plan="周六一起看星星"
 var entries=state.memories
 C.plan_reply(entries,"约定："+plan)
 C.plan_reply(entries,"约定："+plan)
 check(entries.size()==1 and entries[0].pinned,"protected unique plan")
 check(C.open_plans(Save.sanitize(state).memories).size()==1,"reopen")
 check(Save.export_backup("user://migration.zip"),"export")
 Save.data=Save.fresh()
 check(Save.import_backup("user://migration.zip") and Save.data.instance_id==id and C.open_plans(Save.data.memories).size()==1,"migrate")
 state=Save.data;entries=state.memories
 C.plan_reply(entries,"完成约定："+plan)
 check(C.open_plans(entries).is_empty() and M.retrieve(entries,"星星").is_empty(),"closed plan excluded")
 C.plan_reply(entries,"约定："+plan)
 C.plan_reply(entries,"取消约定："+plan)
 check(C.open_plans(entries).is_empty(),"cancel")
 C.plan_reply(entries,"约定：密码是123")
 check(C.open_plans(entries).is_empty(),"sensitive refused")
 check(C.target_day("昨天干啥","2024-03-01")=="2024-02-29" and C.target_day("前天","2026-01-01")=="2025-12-30","calendar")
 var cases=JSON.parse_string(FileAccess.get_file_as_string("res://tests/recall_cases.json"))
 var sample=[]
 for doc in cases.docs:M.remember(sample,doc)
 for i in range(cases.queries.size()):
  var hits=M.retrieve(sample,cases.queries[i],1)
  check(hits.is_empty() if i==cases.docs.size() else not hits.is_empty() and hits[0].content==cases.docs[i],"recall "+cases.queries[i])
 for n in range(3):
  var day="2026-09-0"+str(n+1)
  state.events=[]
  for kind in ["outfit","activity","food"]:
   var payload={"action":"exercise:jog","name":"薄荷" if kind=="outfit" else "慢跑","result":"完成","food":"fruit"}
   state.events.append({"day":day,"at":1,"kind":kind,"data":payload,"id":day+kind})
  Save.Growth.reflect(state,day)
  check(not Save.Growth.reflect(state,day).changed,"idempotent")
  if n<2:check(C.interests(entries).is_empty(),"no early habit")
 check(C.interests(entries).size()==3,"cross-day habits")
 check(Save.Growth.affinity(entries,"outfit","薄荷")>0 and Save.Growth.affinity(entries,"sport","慢跑")>0,"behavior link")
 var app=load("res://main.tscn").instantiate()
 add_child(app);app.set_process(false)
 app.save_chat_turn("普通交流","收到")
 check(state.short_term.is_empty(),"no raw text")
 state.chat_settings.keep_turns=true
 app.save_chat_turn("普通交流","收到")
 check(state.short_term.size()==2,"opt-in")
 app.bubble_local("约定：周四画画")
 var ctx=app.chat_context("接着聊约定")
 check(ctx.open_plans==["周四画画"] and not ctx.has("instance_id"),"context isolation")
 check(app.chat_context("你好").open_plans.is_empty(),"topic gate")
 check(app.chat_context("周四说好的事做完了吗").open_plans==["周四画画"] and app.chat_context("周日说好的呢").open_plans.is_empty(),"weekday relevance")
 var yesterday=C.relative_day(Time.get_date_string_from_system(),1)
 state.events.append({"id":"game-a","day":yesterday,"at":1,"kind":"game","data":{"game":"接球"}})
 app.bubble_local("约定：周六一起看星星")
 app.bubble_local("记住：我最喜欢的颜色是湖蓝色")
 state.pet.fatigue=62
 var trial=app.chat_context("小凛，今天我有点泄气。昨天咱俩玩了什么？周六说好做的事做完没？你累不累？顺便告诉我我最喜欢的颜色。两三句话就好。")
 check("接球" in trial.past and trial.open_plans==["周六一起看星星"] and trial.memories.any(func(e):return "湖蓝" in e.content),"compound context")
 app.bubble_local("取消约定：周六一起看星星")
 check(app.bubble_local("昨天玩了什么").contains("接球"),"grounded yesterday")
 Save.deleted_memory_ids.append("key:daily:"+yesterday)
 check(not app.bubble_local("昨天玩了什么").contains("接球"),"deletion")
 var reply=app.bubble_local("学习笔记：梨花在春季开放")
 check("未核验" in reply and M.retrieve(entries,"梨花")[0].source=="user_excerpt","quarantined note")
 check(not "密码" in app.bubble_local("学习笔记：密码是123"),"sensitive note")
 state.pet.fatigue=63
 check("休息" in app.bubble_local("累不累") or "坐一会儿" in app.bubble_local("累不累"),"fatigue reply")
 check(not Save.fresh().pet.icons,"opt-in icon geometry")
 for message in ["你是谁","你穿了什么","累不累","你最近有什么习惯","我的约定","昨天做了什么","取消约定：周四画画","我的约定"]:
  print("DIALOG ",message," → ",app.bubble_local(message))
 for i in range(520):Save.record_event("touch",{"action":"head"})
 check(Save.data.events.size()<=512 and Save.events_for_day(Time.get_date_string_from_system()).size()>=520,"hot trim with archive")
 state.short_term=[{"role":"user","content":"迁移清除专用样本"}]
 var forget=M.remember(state.memories,"迁移清除专用样本")
 Save.write_save()
 var prior=state.duplicate(true)
 check(Save.forget_memory(forget) and Save.sanitize(prior).short_term.is_empty(),"stale history suppressed")
 check(not FileAccess.get_file_as_string("user://save.json.bak").contains("迁移清除专用样本"),"scrubbed fallback")
 app.stop_helper()
 print("CONTINUITY ",count-fails,"/",count)
 get_tree().quit(int(fails>0))
