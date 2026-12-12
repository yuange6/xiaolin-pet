class_name PetInteractions
extends RefCounted
const AttachedPanel=preload("res://scripts/pet_panel.gd")
const Memory=preload("res://scripts/memory.gd")
var app
var panel
var hotkey_status: Label
var query=""
var memory_kind="all"
func _init(owner):app=owner
func visible() -> bool:return is_instance_valid(panel) and panel.visible
func hide():
 if is_instance_valid(panel):panel.hide()
func begin(page: String,caption: String):
 if not is_instance_valid(panel):
  panel=AttachedPanel.new();panel.app=app;panel.theme=app.root.theme;app.add_child(panel)
 if is_instance_valid(app.bubble):app.bubble.dismiss()
 if is_instance_valid(app.mini_game) and app.mini_game.visible:app.mini_game.finish();app.mini_game.hide()
 panel.begin(page,caption)
func tick():
 if not visible():return
 if app.probe_fullscreen or app.pet_drag:hide();return
 if panel.page=="size":return
 if panel.page=="settings" and is_instance_valid(hotkey_status):
  hotkey_status.text="快捷键已关闭" if not Save.data.chat_settings.global_hotkey else "正在连接桌面…" if not app.probe_ok else "快捷键已就绪" if app.hotkey_available else "快捷键不可用，可能已被占用。可右键打开聊天。"
 panel.follow(app.pet.pos,app.pet.scale_factor,app.pet.current_area)
func overview():
 begin("overview","今天也在你身边")
 panel.line("体力 %d · 饱腹 %d · 疲劳 %d\n相伴 %d 天 · 亲密 %d"%[Save.data.energy,Save.data.hunger,Save.data.pet.fatigue,Save.data.pet.days,Save.data.bond])
 var grid=panel.grid()
 for pair in [["摸摸头",func():hide();app.perform_touch("head")],["吃点什么",food],["一起活动",exercise],["换件衣服",wardrobe],["玩具与道具",world],["生活日记",diary],["回忆",memories],["设置",settings]]:panel.action(pair[0],pair[1],grid)
func food():
 begin("food","一起吃点什么")
 panel.line("选好后，我就在这里慢慢吃。")
 var grid=panel.grid();var foods=Save.Life.settings().foods
 for id in foods:panel.action(str(foods[id].name),func():
  var result=Save.Life.feed(Save.data,id)
  if result.ok:
   Save.Emotion.react(Save.data.emotion,"feed",id in Save.Life.food_preferences.get("likes",[]));Save.Life.touch(Save.data,"feed");Save.record_event("food",{"food":id,"name":foods[id].name});Save.diary(result.text);Save.write_save();hide();app.pet.change("feed",4)
  app.pet_say(result.text,true)
 ,grid)
func exercise():
 begin("exercise","一起活动，累了就休息")
 panel.line("累计活动 %d 分钟 · 体力 %d"%[int(Save.data.life.exercise_seconds/60),int(Save.data.energy)])
 var grid=panel.grid()
 for kind in app.Exercise.NAMES:panel.action(app.Exercise.NAMES[kind],func():hide();app.invite_exercise(kind),grid)
 if app.exercise.active:panel.action("结束运动，休息一会儿",func():app.exercise.stop(app.pet);hide())
func wardrobe():
 begin("wardrobe","身边的小衣箱")
 panel.line("直接给小凛换上，动作和饰品都随本体变化。")
 var grid=panel.grid()
 panel.action("原来的裙装",func():wear(""),grid)
 for item in app.Catalog.all_items():
  var owned=item.id in Save.data.owned
  if item.id=="mint" and not owned:
   panel.action("领取薄荷茶裙",func():
    if "mint" not in Save.data.owned:Save.data.owned.append("mint")
    wear("mint")
   ,grid)
   continue
  if item in app.Catalog.HIDDEN_OUTFITS and not owned:continue
  var button=panel.action(item.name+(" ✓" if Save.data.wear.outfit==item.id else "" if owned else " · 未拾获"),func():wear(item.id),grid);button.disabled=not owned
 panel.line("精选配饰已融入春装、冬装与水手服原画，不再单独叠戴。",13)
func wear(id: String):
 if id!="" and id not in Save.data.owned:return
 Save.record_event("outfit",{"name":app.Catalog.name_of(id)})
 Save.data.wear.outfit=id;Save.data.pet.last_outfit_change=Time.get_unix_time_from_system();Save.write_save();hide();app.pet.change("groom",3);app.pet_reward_sparkle=1.5;app.pet_say("换好啦。",true)
func world():
 begin("world","桌边的玩具与小物")
 panel.line("选一个放到身边。可拖动或抛出，右键收起。玩具两分钟未操作会自动收起，生活道具会保留。",13)
 var names={"ball":"小球","yarn":"毛线球","butterfly":"小蝴蝶","bubble":"泡泡","laser":"激光点","frisbee":"飞盘","paper":"小纸团","wand":"逗宠棒","nest":"小窝","bed":"小床","sofa":"小沙发","water":"水碗","food":"食盆","desk":"小书桌","book":"书本","computer":"小电脑","scale":"体重秤","mat":"运动垫","treadmill":"跑步机"}
 var grid=panel.grid()
 for kind in names:panel.action(names[kind],func():hide();app.world.summon(kind,app.pet.pos+Vector2(-100,150),app.root.theme),grid)
 panel.action("收起全部小物",func():app.world.hide_all();app.world.save_positions();Save.write_save();hide())
func history():
 begin("history","刚才聊到的事")
 panel.action("继续和小凛聊",func():hide();app.open_bubble())
 if Save.data.short_term.is_empty():panel.line("还没有近期对话。")
 for turn in Save.data.short_term:panel.line(("你：" if turn.role=="user" else "小凛：")+str(turn.content))
 panel.action("清空近期会话",func():app.clear_memory_context();Save.write_save();history())
func diary():
 begin("diary","一起度过的日子")
 panel.line(Save.Events.summary(Save.events_for_day(Time.get_date_string_from_system()),Time.get_date_string_from_system()))
 var entries=Save.data.pet_diary.duplicate();entries.reverse()
 for entry in entries:panel.line(str(entry))
 for name in Save.data.collections:panel.line("✧ "+name+" ×"+str(int(Save.data.collections[name])))
func memories():
 begin("memories","小凛记住的事情")
 var search=panel.field(query,"搜索记忆，回车查找");search.text_submitted.connect(func(value):query=value;memories())
 var types=OptionButton.new();types.add_item("全部类型")
 for kind in Memory.TYPES:types.add_item({"fact":"事实","episode":"共同经历","relationship":"关系","autobiography":"生活","procedure":"习惯","reflection":"反思"}[kind])
 types.selected=0 if memory_kind=="all" else Memory.TYPES.find(memory_kind)+1;panel.box.add_child(types);types.item_selected.connect(func(i):memory_kind="all" if i==0 else Memory.TYPES[i-1];memories())
 var grid=panel.grid()
 panel.action("新增明确记忆",func():edit_memory({}),grid);panel.action("人格与成长",growth,grid)
 panel.action("完整备份",func():backup(false),grid);panel.action("恢复备份",func():backup(true),grid)
 for entry in Save.data.memories:
  if memory_kind!="all" and entry.type!=memory_kind:continue
  if query!="" and not str(entry.content).to_lower().contains(query.to_lower()):continue
  panel.line(("【"+str(entry.tags[0])+"】" if entry.source=="user_plan" and not entry.tags.is_empty() else "")+("★ " if entry.get("pinned",false) else "")+str(entry.content))
  var actions=panel.grid()
  panel.action("编辑",func():edit_memory(entry),actions);panel.action("来源",func():evidence(entry),actions)
  panel.action("取消固定" if entry.get("pinned",false) else "固定",func():entry.pinned=not entry.get("pinned",false);Save.write_save();memories(),actions)
  panel.action("忘记",func():
   if Save.forget_memory(entry.id):app.clear_memory_context();memories();app.pet_say("已经忘记这条记录。",true)
   else:app.pet_say("删除未完成，请检查磁盘空间。",true)
  ,actions)
  if entry.get("status","")=="pending":panel.action("确认信息变化",func():conflict(entry.id))
func edit_memory(entry: Dictionary):
 begin("memory_edit","记住什么，听你的")
 var text=TextEdit.new();text.custom_minimum_size=Vector2(0,128);text.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;text.text=str(entry.get("content",""));panel.box.add_child(text)
 var sensitive=CheckBox.new();sensitive.text="敏感信息，仅保存在本机";sensitive.button_pressed=entry.get("sensitive",false);panel.box.add_child(sensitive)
 panel.action("保存",func():
  var value=text.text.strip_edges().substr(0,2000)
  if value.is_empty():return
  if entry.is_empty():
   var id=Memory.remember(Save.data.memories,value)
   if id.is_empty():
    panel.heading.text="记忆已满，请先清理或取消置顶"
    return
   for item in Save.data.memories:
    if item.id==id:item.sensitive=item.get("sensitive",false) or sensitive.button_pressed or Memory.sensitive_text(value)
  else:entry.content=value;entry.sensitive=sensitive.button_pressed or Memory.sensitive_text(value);entry.updated=Time.get_unix_time_from_system();entry.confirmed=true;entry.inferred=false
  app.clear_memory_context();Save.write_save();memories()
 )
 panel.action("返回",memories)
func evidence(entry: Dictionary):
 begin("evidence","这条记忆的依据")
 panel.line(str(entry.content));panel.line("来源："+str(entry.source)+"\n用户确认："+str(entry.confirmed)+" · 推断："+str(entry.inferred))
 for event in entry.get("evidence_events",[]):panel.line(str(event.get("day",""))+" · "+str(event.get("kind",""))+"\n"+JSON.stringify(event.get("data",{})),13)
 panel.action("返回回忆",memories)
func conflict(id: String):
 var candidate={}
 for entry in Save.data.memories:
  if entry.id==id:candidate=entry
 if candidate.is_empty():return
 begin("conflict","这件事有了变化")
 for entry in Save.data.memories:
  if entry.id in candidate.get("conflicts",[]):panel.line("以前："+str(entry.content))
 panel.line("现在："+str(candidate.content))
 for pair in [["采用新信息","new"],["保留原信息","old"],["两条都保留","both"]]:panel.action(pair[0],func():Memory.resolve(Save.data.memories,id,pair[1]);app.clear_memory_context();Save.write_save();memories())
func candidate(text: String):
 begin("candidate","这件事要记住吗？");panel.line(text.substr(0,1000))
 panel.action("确认记住",func():
  var proposal=Memory.propose_fact(Save.data.memories,text,"user_confirmed_ai_suggestion")
  if proposal.status=="conflict":
   Save.write_save();app.call_deferred("resolve_memory_conflict",proposal.id);return
  if proposal.id.is_empty():
   panel.heading.text="记忆已满，请先清理或取消置顶"
   return
  Save.write_save();hide()
 )
 panel.action("暂不保存",hide)
func growth():
 begin("growth","慢慢熟悉，慢慢成长")
 panel.line("身份与核心价值保持稳定；习惯从真实活动中慢慢形成。")
 panel.action("整理已有的活动记录",func():Save.reflect_now();Save.write_save();growth())
 panel.action("重新加载人格配置",func():Save.Life.Personality.reset();Save.Life.food_preferences={};app.pet_say("人格配置已重新加载。",true))
 for key in Save.data.growth.traits:panel.line(str({"curiosity":"好奇","playful":"爱玩","lazy":"偶尔偷懒","friendly":"亲近"}.get(key,key))+"倾向 %d%%"%roundi(Save.data.growth.traits[key]*100))
 var traces=Save.data.growth.trace.duplicate();traces.reverse()
 for trace in traces:panel.line(str(trace.day)+" · "+str(trace.get("reason","")),13)
func size_page():
 begin("size","桌宠大小")
 panel.follow(app.pet.pos,app.pet.scale_factor,app.pet.current_area)
 var label=panel.line("当前大小 %d%%"%roundi(app.pet.scale_factor*100))
 var slider=HSlider.new()
 slider.min_value=50;slider.max_value=200;slider.step=5;slider.value=roundi(app.pet.scale_factor*100)
 slider.custom_minimum_size=Vector2(0,36);slider.tick_count=7;panel.box.add_child(slider)
 slider.value_changed.connect(func(percent):
  app.set_pet_size(percent/100.0)
  label.text="当前大小 %d%%"%int(percent)
  if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):app.save_pet_position()
 )
 slider.drag_ended.connect(func(changed):
  if changed:app.save_pet_position()
 )
 var presets=panel.grid()
 for percent in [50,75,100,125,150,200]:
  panel.action("默认 100%" if percent==100 else "%d%%"%percent,func():slider.value=percent;app.save_pet_position(),presets)
 panel.line("也可以在小凛身上按住 Ctrl 滚动鼠标。",13)
 panel.action("完成",func():app.save_pet_position();hide())
func settings():
 begin("settings","安静而自在")
 var modes=panel.grid()
 for pair in [["自由活动","free"],["安静陪伴","quiet"],["睡眠休息","sleep"]]:panel.action(pair[0]+(" ✓" if Save.data.life.mode==pair[1] else ""),func():app.set_life_mode(pair[1]);hide(),modes)
 for pair in [["自主生活","autonomy"],["自主运动","exercise"],["主动交流","proactive"]]:
  var toggle=CheckBox.new();toggle.text=pair[0];toggle.button_pressed=Save.data.life[pair[1]];panel.box.add_child(toggle);toggle.toggled.connect(func(value):Save.data.life[pair[1]]=value;Save.write_save())
 var toggles=panel.grid()
 for pair in [["自由散步",10,Save.data.pet.roam],["办公避让",11,Save.data.pet.office],["窗口散步",12,Save.data.pet.edges],["整屏巡游",18,Save.data.pet.whole_screen],["图标互动",19,Save.data.pet.icons],["勿扰",13,Save.data.quiet]]:panel.action(pair[0]+(" ✓" if pair[2] else ""),func():app.pet_action(pair[1]);settings(),toggles)
 var hotkey=CheckBox.new();hotkey.text="聊天快捷键 Ctrl+Alt+L";hotkey.button_pressed=Save.data.chat_settings.global_hotkey;panel.box.add_child(hotkey);hotkey.toggled.connect(func(value):Save.data.chat_settings.global_hotkey=value;Save.write_save();app.stop_helper();app.start_helper())
 hotkey_status=panel.line("")
 panel.action("聊天用量与偏好",preferences)
 panel.action("桌宠大小",size_page)
 panel.action("运行详情",diagnostics)
 for pair in [["气泡收起秒数，0 为常驻","auto_hide",0,600],["主动交流最短间隔（秒）","proactive_cooldown",60,7200],["自主探索间隔（秒）","explore_interval",30,7200],["自主运动间隔（秒）","exercise_interval",120,7200],["免打扰开始小时","quiet_start",0,23],["免打扰结束小时","quiet_end",0,23]]:
  panel.line(pair[0],13);var spin=SpinBox.new();spin.min_value=pair[2];spin.max_value=pair[3];spin.step=1;spin.value=Save.data.chat_settings[pair[1]];panel.box.add_child(spin);spin.value_changed.connect(func(value):Save.data.chat_settings[pair[1]]=value;Save.write_save())
 panel.action("备份存档",func():backup(false));panel.action("恢复存档",func():backup(true));panel.action("聊天历史",history);panel.action("找回小凛",func():app.pet_action(16);hide())
func preferences():
 begin("usage","聊天与生活偏好")
 var u=Save.data.usage
 panel.line("请求 %d 次 · 失败 %d · 取消 %d"%[u.requests,u.failures,u.cancelled])
 panel.line("接口已报告 %d Token，另有 %d 次成功回复未报告用量。后台不主动请求模型。"%[u.tokens,u.missing],13)
 panel.line("约定：周六读书  ·  我的约定  ·  完成约定：周六读书  ·  取消约定：周六读书",13)
 panel.line("学习笔记：手动摘录的内容。不会自动访问网页或读取文件。",13)
 var keep=CheckBox.new();keep.text="重启后保留最近六轮对话";keep.button_pressed=Save.data.chat_settings.keep_turns;panel.box.add_child(keep)
 keep.toggled.connect(func(on):
  Save.data.chat_settings.keep_turns=on
  if not on:app.clear_memory_context()
  if Save.write_save() and not on:Save.write_save()
 )
 for pair in [["低消耗 · 最近两轮与两条记忆","economy"],["仅本地 · 暂停联网聊天","local_only"]]:
  var toggle=CheckBox.new();toggle.text=pair[0];toggle.button_pressed=Save.data.chat_settings[pair[1]];panel.box.add_child(toggle)
  toggle.toggled.connect(func(on):Save.data.chat_settings[pair[1]]=on;Save.write_save())
 for pair in [["好奇","curiosity"],["爱玩","playful"],["休息倾向","lazy"],["亲近","friendly"]]:
  panel.line(pair[0],13)
  var slider=HSlider.new();slider.min_value=Save.fresh().growth.traits[pair[1]]-.15;slider.max_value=slider.min_value+.30;slider.step=.01;slider.value=Save.data.growth.traits[pair[1]];panel.box.add_child(slider)
  slider.value_changed.connect(func(value):Save.data.growth.traits[pair[1]]=value;Save.write_save())
 panel.action("还原四项倾向",func():Save.data.growth.traits=Save.fresh().growth.traits;Save.write_save();preferences())
 panel.action("返回设置",settings)
func diagnostics():
 begin("diagnostics","运行详情 · 本地快照")
 panel.line("本机实例 "+Save.data.instance_id.left(12)+" · 仅随完整备份迁移",13)
 panel.line("动作 "+app.pet.state_label()+" · 目标 "+("无" if app.world.target=="" else app.world.target))
 panel.line("情绪 "+app.Emotion.label(Save.data.emotion)+" · "+str(Save.data.emotion.reason))
 panel.line("意图 "+app.pet.utility.reason+" · 后续 "+str(app.pet.utility.queue))
 panel.line("最近选择 "+str(app.pet.utility.recent))
 panel.line("上次检索 %d 条 · 未回应 %d 次"%[app.recall_count,app.unanswered])
 panel.line("请求 %d · 失败 %d · 已报告 %d Token"%[Save.data.usage.requests,Save.data.usage.failures,Save.data.usage.tokens])
 panel.action("刷新",diagnostics);panel.action("返回设置",settings)
func backup(importing: bool):
 begin("backup","恢复备份" if importing else "保存完整备份")
 var target=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("xiaolin-backup-"+Time.get_datetime_string_from_system().replace(":","-")+".zip")
 panel.line("粘贴 ZIP 或旧 JSON 存档的完整路径。" if importing else "存档、每日记录和删除标记一起保存。可以修改保存路径。",13)
 var path=panel.field("" if importing else target,"完整文件路径")
 panel.action("恢复" if importing else "保存",func():
  var location=path.text.strip_edges().trim_prefix('"').trim_suffix('"');var ok=false
  if importing:
   if location.get_extension().to_lower()=="zip":ok=Save.import_backup(location)
   elif location.get_extension().to_lower()=="json":
    var file=FileAccess.open(location,FileAccess.READ)
    if file and file.get_length()<64*1024*1024:
     var parsed=JSON.parse_string(file.get_as_text())
     if parsed is Dictionary and int(Save.numeric(parsed.get("version",0))) in [4,5]:Save.data=Save.sanitize(parsed);ok=Save.write_save()
   if ok:app.clear_memory_context();app.world.restore(Save.data.props,app.root.theme)
  else:ok=Save.export_backup(location)
  app.pet_say("恢复完成。" if importing and ok else "完整备份已保存。" if ok else "没有完成，请检查路径和文件。",true)
  if ok:hide()
 )
 if importing:panel.action("恢复上次自动备份",func():
  if Save.restore():app.clear_memory_context();app.world.restore(Save.data.props,app.root.theme);hide();app.pet_say("已恢复上次备份。",true)
 )
func confirm_feed(path: String,bytes: int):
 begin("file_feed","把文件放进回收站？")
 panel.line(path.get_file()+"\n%.1f MB"%(float(bytes)/1048576.0));panel.line("确认后移到 Windows 回收站并喂食；取消保持文件原样。",13)
 panel.action("确认移到回收站并喂食",func():hide();app.confirm_file_feed());panel.action("取消",func():app.pending_feed_file="";hide())
