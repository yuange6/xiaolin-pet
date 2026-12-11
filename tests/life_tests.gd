extends Node
const Life=preload("res://scripts/life.gd")
const Body=preload("res://scripts/body.gd")
const Brain=preload("res://scripts/pet_brain.gd")
const Memory=preload("res://scripts/memory.gd")
var total=0
var failures=0
func check(value: bool,text: String):
 total+=1
 if value:print("PASS "+text)
 else:failures+=1;push_error("FAIL "+text)
func _ready():call_deferred("run")
func run():
 var save=get_node("/root/Save");var original=save.data.duplicate(true)
 var s=save.fresh();var body=Body.new();var brain=Brain.new();var areas=[Rect2(0,0,1280,720)]
 brain.seed_rng(42);brain.reset_position(areas)
 for i in range(1200):
  body.tick(s,.1,brain.state);brain.tick(.1,areas,[],Vector2(-1000,-1000),s,{"whole_screen":false,"icons":false})
 check(s.life.activity_seconds.size()>1,"自主需求选择多种实际动作")
 s=save.fresh();brain=Brain.new();brain.reset_position(areas);brain.change("jog",120)
 for i in range(1200):
  body.tick(s,.1,brain.state);brain.tick(.1,areas,[],Vector2(-1000,-1000),s,{"whole_screen":false})
 check(s.life.activity_seconds.has("winded"),"慢跑疲劳触发实际休息")
 var energy=s.energy;s.pet.fatigue=70
 for i in range(40):body.tick(s,1,"sit")
 check(s.energy>energy and s.pet.fatigue<30,"休息恢复体力并降低疲劳")
 s=save.fresh();s.hunger=40;var weight=s.pet.body_weight
 check(Life.feed(s,"cake").ok and s.pet.body_weight==weight,"一次进食不立即变胖")
 for i in range(3600):
  if i%300==0:s.hunger=40;Life.feed(s,"cake")
  Life.tick(s,1,"sit")
 check(s.pet.body_weight>weight and s.pet.body_weight<weight+5,"持续过量进食平滑改变体型")
 var after=s.pet.body_weight
 for i in range(18000):Life.tick(s,1,"jog" if i%90<30 else "sit")
 check(s.pet.body_weight<after,"长期适量运动逐步消耗能量")
 var old=save.fresh();old.erase("life");old.pet.body_weight=75
 var migrated=save.sanitize(old);Life.tick(migrated,1,"sit")
 check(absf(migrated.pet.body_weight-75)<.01,"旧存档体型迁移没有跳变")
 var raw=Life.fresh();raw.thirst="bad";raw.daily={"walk":"bad"};raw.mode="unknown"
 var clean=Life.clean(raw)
 check(clean.thirst==85 and clean.daily.is_empty() and clean.mode=="free","损坏生命扩展回退且过滤事件数值")
 var utility=load("res://scripts/utility.gd").new();var rng=RandomNumberGenerator.new();rng.seed=1
 s=save.fresh();s.life.thirst=0
 check(utility.choose(s,{},rng)=="drink","口渴决定饮水行为")
 s.life.mode="quiet";check(utility.choose(s,{},rng)=="sit","安静模式抑制自主活动")
 s.life.mode="sleep";check(utility.choose(s,{},rng)=="sleep","睡眠模式明确进入睡眠")
 s.life.mode="free";s.energy=10;check(utility.choose(s,{},rng)=="sleep","低体力优先睡眠")
 var memories=[];var id=Memory.remember(memories,"我喜欢草莓蛋糕")
 check(Memory.remember(memories,"我喜欢草莓蛋糕")==id and memories.size()==1,"明确记忆去重")
 Memory.remember(memories,"可能喜欢奶茶","fact","AI",false)
 check(Memory.retrieve(memories,"喜欢奶茶").filter(func(e):return e.content.contains("奶茶")).is_empty(),"AI推断不会作为事实检索")
 check(Memory.retrieve(memories,"草莓蛋糕").size()==1,"本地关键词检索相关记忆")
 memories[0].sensitive=true;check(Memory.retrieve(memories,"草莓蛋糕").is_empty(),"敏感记忆不发给模型")
 memories[0].sensitive=false;Memory.forget(memories,id)
 check(Memory.retrieve(memories,"草莓蛋糕").is_empty(),"删除后检索不再引用")
 check(Memory.clean([{"id":"x","type":"fact","content":"ok","created":"bad"},null]).size()==1,"导入过滤损坏条目")
 check(not Life.day_summary("today",{"walk":125,"sleep":0}).contains("睡眠"),"日记不编造未发生的活动")
 save.data=save.fresh()
 var app=load("res://main.tscn").instantiate();add_child(app);await get_tree().process_frame
 app.open_bubble();await get_tree().process_frame
 check(app.mode=="desktop" and app.bubble.visible,"聊天发生在桌宠旁且不离开桌面")
 app.bubble.input.text="你好";app.bubble.send()
 check(not app.bubble.full_reply.is_empty() and not app.bubble.busy,"气泡离线回复和连续对话")
 app.bubble.input.text="记住：我喜欢蓝色";app.bubble.send()
 check(save.data.memories.size()==1,"气泡明确记忆指令持久化")
 app.clear_memory_context();check(app.bubble.history.is_empty() and app.bubble.full_reply.is_empty(),"记忆更新清理缓存及可见旧答复")
 app.pet.change("sleep",100);app.apply_chat_action("jog");check(app.pet.state=="sleep","AI动作受到睡眠状态拦截")
 app.pet.change("idle",10);app.apply_chat_action("arbitrary_command");check(app.pet.state=="idle","未知AI动作无副作用")
 app.apply_chat_action("jog");check(app.pet.state=="stretch" and app.exercise_pending,"运动先准备拉伸")
 app.bubble.cancel();app.bubble.dismiss();check(not app.bubble.visible and not app.bubble.busy,"气泡关闭取消请求")
 app.memories();app.settings();app.diary_page();await get_tree().process_frame
 check(app.mode=="desktop" and app.view.visible and app.interactions.panel.page=="diary","记忆、日记及设置围绕桌宠本体展开")
 check(save.sanitize({"version":5,"life":{"mode":"work"}}).life.mode=="quiet","旧工作模式迁移为安静陪伴")
 var forgotten_id=Memory.remember(save.data.memories,"这条记忆应被删除")
 var old_snapshot=save.data.duplicate(true)
 check(save.forget_memory(forgotten_id),"删除记录可靠保存")
 check(save.sanitize(old_snapshot).memories.filter(func(entry):return entry.id==forgotten_id).is_empty(),"旧备份恢复仍遵守删除记录")
 app.stop_helper();app.queue_free();save.data=original;save.write_save()
 print("LIFE_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
