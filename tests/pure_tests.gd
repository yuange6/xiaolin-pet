extends Node
const Brain=preload("res://scripts/pet_brain.gd")
const Emotion=preload("res://scripts/emotion.gd")
const Catalog=preload("res://scripts/catalog.gd")
var total=0
var failures=0
var areas=[Rect2(0,0,1280,720)]
func check(ok: bool,message: String):
 total+=1
 if ok:print("PASS "+message)
 else:failures+=1;push_error("FAIL "+message)
func stats():return {"energy":80.0,"hunger":80.0,"mood":80.0,"bond":30,"personality":[0,0,0]}
func pet():
 var p=Brain.new();p.seed_rng(12);p.reset_position(areas);return p
func simulate(p,seconds: float,s,options={},windows=[],mouse=Vector2(-1000,-1000),fps=60):
 for i in range(roundi(seconds*fps)):p.tick(1.0/fps,areas,windows,mouse,s,options)
func _ready():call_deferred("run")
func run():
 var p=pet();var s=stats()
 p.pos=Vector2(400,0);p.grounded=false;simulate(p,2,s,{"roam":false})
 check(p.grounded and p.pos.y==472,"自由落地")
 var windows=[{"id":"window","x":300,"y":360,"w":600,"h":300}]
 p=pet();p.pos=Vector2(400,0);p.grounded=false;simulate(p,1,s,{"roam":false},windows)
 check(p.support_id=="window" and p.pos.y==112,"窗口碰撞")
 simulate(p,2,s,{"roam":false},[]);check(p.grounded and p.pos.y==472,"窗口消失后落地")
 p=pet();p.change("drag",100);p.grounded=false;p.drag_motion(Vector2(20,0),.1)
 check(p.frame_info().x==1,"向右拖动跑步")
 p.drag_motion(Vector2(-20,0),.1);check(p.frame_info().x==2,"向左拖动跑步")
 var frame=p.frame_info().y;p.drag_motion(Vector2.ZERO,.1);check(p.frame_info().y!=frame,"拖动循环持续")
 p=pet();p.sleep_now(true);simulate(p,20,s);check(p.state=="sleep" and p.frame_info().y==3,"手动睡眠保持闭眼")
 p.wake();check(p.state=="greet","唤醒反馈")
 p=pet();s=stats();s.energy=8;simulate(p,.1,s);check(p.state=="sleep","低精力主动睡眠")
 p=pet();p.start_float(Vector2(200,60));simulate(p,12,stats(),{"whole_screen":true})
 check(p.pos.y<200,"整屏活动可达到上半屏")
 check(p.state in ["hover","float","idle"],"巡游自然停靠")
 p=pet();p.start_float(Vector2(200,60));simulate(p,2,stats(),{"quiet":true})
 check(p.state=="sit" and p.grounded,"勿扰取消自主巡游并停靠")
 p=pet();p.change("walk",100);var before=p.pos;simulate(p,2,stats(),{"paused":true});check(p.pos==before,"菜单打开不漂移")
 p=pet();p.change("walk",100);before=p.pos;simulate(p,2,stats(),{"roam":false});check(p.pos.distance_to(before)<1,"关闭走动生效")
 var icons=[{"id":"icon:A","x":450,"y":400,"w":80,"h":80,"name":"桌面图标"}]
 p=pet();check(p.icon_visit(icons),"识别桌面图标目标")
 simulate(p,12,stats(),{"icons":true,"icon_items":icons})
 check(p.pos.distance_to(Vector2(382,152))<3 or p.discovered_icons.has("icon:A"),"实际移动到图标附近")
 p=pet();p.change("look",10);simulate(p,.1,stats(),{},[],p.pos+Vector2(400,100));var right=p.frame_info().y
 simulate(p,.1,stats(),{},[],p.pos+Vector2(-400,100));check(p.frame_info().y!=right,"转头随鼠标方向变化")
 p=pet();p.change("walk",100);simulate(p,20,stats());check(p.events.filter(func(e):return e.type=="discovery").size()==0,"短暂活动不会反复刷奖励")
 simulate(p,50,stats());check(p.events.filter(func(e):return e.type=="discovery").size()==1,"自主桌面活动触发随机发现")
 p=pet();p.change("sit",200);simulate(p,70,stats());check(p.events.filter(func(e):return e.type=="discovery").size()==0,"静止休息不伪造探索")
 var emotions=Emotion.fresh();Emotion.react(emotions,"discovery");check(Emotion.tag(emotions)=="joy","发现礼物产生喜悦")
 Emotion.react(emotions,"rough");check(Emotion.tag(emotions)=="anger","粗暴摇晃产生短暂生气")
 var anger=emotions.anger;Emotion.react(emotions,"soothe");check(emotions.anger<anger,"温柔安抚缓解生气")
 emotions=Emotion.fresh();var hungry=stats();hungry.hunger=0
 for i in range(120):Emotion.tick(emotions,1,hungry,false,false)
 check(Emotion.tag(emotions)=="sadness","饥饿产生低落原因")
 var sad=emotions.sadness;hungry.hunger=100
 for i in range(120):Emotion.tick(emotions,1,hungry,true,false)
 check(emotions.sadness<sad,"需求满足后情绪恢复")
 emotions=Emotion.fresh();check(Emotion.tag(emotions)=="comfort","平稳相处是安心快乐")
 check(Catalog.OUTFITS.size()==11 and Catalog.ACCESSORIES.size()==3,"11套服装与3个融入原画的配饰造型")
 var save=get_node("/root/Save");var original=save.data.duplicate(true);save.data=save.fresh()
 var first=save.pet_discovery(.1);check(first.ok and first.cosmetic and Catalog.slot(first.id)=="outfit","服装随机拾获")
 check(not save.pet_discovery(.1).ok,"发现奖励冷却")
 save.data.pet.last_discovery=0;var second=save.pet_discovery(.5);check(not second.cosmetic and second.id=="","不再掉落已下架的浮动饰品")
 check(not save.equip(first.id) and save.data.wear.outfit=="","服装不能由用户指定")
 save.data.owned.append("winter");save.data.owned.append("summer")
 save.data.pet.new_outfit=""
 var choices=save.outfit_weights(12,21);check(choices.winter>choices.summer,"按季节选择衣物权重")
 save.data.pet.last_outfit_change=0;var automatic=save.maybe_change_outfit(Time.get_unix_time_from_system(),12,21)
 check(save.data.wear.outfit=="" or save.data.wear.outfit in save.data.owned,"自主换装只穿已有衣服")
 var outfit=save.data.wear.outfit;save.unequip("outfit");check(save.data.wear.outfit==outfit,"用户不能脱下或指定服装")
 check(not save.maybe_change_outfit(Time.get_unix_time_from_system(),12,21).changed,"不会连续频繁换装")
 check(Catalog.season_for_month(4)=="spring" and Catalog.season_for_month(7)=="summer" and Catalog.season_for_month(10)=="autumn" and Catalog.season_for_month(1)=="winter","四季月份映射")
 check(Catalog.hair_of("spring")!=Catalog.hair_of("summer") and Catalog.hair_of("autumn")!=Catalog.hair_of("winter"),"四季发型有区别")
 check(not save.equip("missing"),"未获得物品不可穿戴")
 check(not save.equip("blue_scarf"),"旧悬浮饰品不再独立佩戴")
 save.data.pet.last_discovery=0;save.pet_discovery(.99);check(not save.data.collections.is_empty(),"桌面小收藏持久保存")
 save.data.hunger=50;save.data.food=2;check(save.pet_care("feed").ok and save.data.food==1,"日常投喂")
 save.data.hunger=100;var food=save.data.food;check(not save.pet_care("feed").ok and save.data.food==food,"吃饱不扣粮")
 save.data.pet.last_touch=0;var bond=save.data.bond;save.pet_care("head");save.pet_care("head");check(save.data.bond==bond+1,"重复点击不刷亲密")
 check(save.write_save() and not save.read_file(save.PATH).is_empty(),"自动存档回读")
 var old={"version":4,"gold":123,"bond":56,"hunger":70,"energy":60,"gear":[{"rank":2}],"materials":[3,4,0,0],"pet":{"scale":1.25,"position":[100,200]},"collections":{"蓝丝带":2}}
 var migrated=save.sanitize(old);check(migrated.version==5 and migrated.bond==56 and migrated.legacy.has("gear"),"旧版进度迁移保留归档")
 check(migrated.pet.scale==1.25 and migrated.pet.whole_screen,"旧版桌宠设置兼容并启用整屏")
 var dirty=save.fresh();dirty.emotion={"anger":"bad","comfort":500};dirty.owned=["nope"];dirty.wear={"outfit":"knit"};dirty.pet.position=["bad",0]
 var cleaned=save.sanitize(dirty);check(cleaned.emotion.comfort==100 and cleaned.owned.is_empty() and cleaned.wear.outfit=="" and cleaned.pet.position.is_empty(),"异常存档防护")
 var physiology=load("res://scripts/body.gd").new();var health=save.fresh()
 physiology.drag(health,Vector2(20,0),.03);physiology.drag(health,Vector2(-20,0),.03)
 check(health.pet.dizziness<35,"普通拖动转向不会直接头晕")
 for i in range(15):physiology.drag(health,Vector2(30 if i%2==0 else -30,0),.03)
 check(health.pet.dizziness>=35,"持续摇晃累积真实眩晕")
 var dizziness=health.pet.dizziness
 for i in range(10):physiology.tick(health,1,"dizzy")
 check(health.pet.dizziness<dizziness,"坐下休息后眩晕恢复")
 health.pet.fatigue=0;var energy_before=health.energy
 for i in range(100):physiology.tick(health,1,"walk")
 check(health.pet.fatigue>=65 and health.energy<energy_before,"持续跑动累积疲劳并消耗精力")
 p=pet();p.change("walk",100);var tired=stats();tired.pet={"fatigue":70,"dizziness":0};simulate(p,.1,tired)
 check(p.state=="winded","跑累后主动停下喘气")
 for i in range(30):physiology.tick(health,1,"winded")
 check(health.pet.fatigue<30,"疲劳可通过休息恢复")
 p=pet();var shaken=stats();shaken.pet={"fatigue":0,"dizziness":60};simulate(p,.1,shaken)
 check(p.state=="dizzy","眩晕时暂停自主奔跑")
 var app=load("res://main.tscn").instantiate();add_child(app);await get_tree().process_frame
 check(app.mode=="desktop","默认纯桌宠启动")
 check(not app.has_method("start_hunt") and not app.has_method("start_arena"),"小游戏代码已移除")
 check(app.pet_menu.get_item_index(5)>=0 and not app.has_method("dispatch"),"没有独立探索模式")
 var positions={"ear":Vector2(100,70),"head":Vector2(110,100),"tail":Vector2(40,160),"body":Vector2(110,160),"paw":Vector2(110,230)}
 for name in positions:check(app.zone_at(positions[name])==name,"点击区域 "+name)
 for kind in ["head","ear","tail","body","paw","double","soothe"]:
  save.data.pet.last_touch=0;app.perform_touch(kind);check(app.pet.recent_action==kind,"点击动作 "+kind)
 for item in Catalog.all_items():
  var texture=app.view.portrait_texture(item.id);check(texture!=null and texture.get_width()>5,"资源可用 "+item.id)
 for outfit_entry in Catalog.OUTFITS:
  for variant in ["fed","hungry"]:
   app.view.body_variant=variant
   var body_frame=app.view.outfit_frame(outfit_entry.id,0)
   check(body_frame!=null and body_frame.get_width()>5,"体型帧 "+outfit_entry.id+" "+variant)
  var extras_ok=true
  for extra_index in range(8):
   var action_frame=app.view.extra_frame(outfit_entry.id,extra_index)
   if action_frame==null or action_frame.get_width()<=5: extras_ok=false
  check(extras_ok,"情绪与动作帧 "+outfit_entry.id)
 save.data.pet.body_weight=25;check(app.body_variant()=="hungry","偏瘦体型选择")
 save.data.pet.body_weight=50;check(app.body_variant()=="normal","常态体型选择")
 save.data.pet.body_weight=75;check(app.body_variant()=="fed","吃饱体型选择")
 check(app.pet_menu.get_item_index(23)>=0,"桌宠聊天入口")
 check(app.basic_reply("你好")!="" and app.basic_reply("帮我分析")=="","基础聊天离线规则")
 app.chat_page();await get_tree().process_frame;check(app.mode=="desktop" and app.interactions.visible() and app.view.visible,"聊天历史在本体身边展开")
 check(not app.feed_path_allowed("C:/Windows/System32/notepad.exe"),"系统文件不能喂食")
 app.pet_overview();app.interactions.hide();check(app.mode=="desktop" and app.view.visible,"收起陪伴面板仍是原桌宠")
 app.wardrobe();app.memories();app.settings();await get_tree().process_frame;check(app.mode=="desktop" and app.interactions.visible(),"所有面板保持桌面本体")
 app.growth_page();await get_tree().process_frame;check(app.mode=="desktop" and app.interactions.panel.page=="growth","人格成长在本体旁展开")
 app.stop_helper();app.queue_free();save.data=original;save.write_save()
 print("PURE_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
