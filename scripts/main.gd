extends Node2D
const MiniGame=preload("res://scripts/mini_game.gd")
var mini_game: Window
const World=preload("res://scripts/desktop_world.gd")
var world: Node
const ChatBubble=preload("res://scripts/chat_bubble.gd")
const Memory=preload("res://scripts/memory.gd")
var bubble: Window
const Pet=preload("res://scripts/pet_brain.gd")
const Emotion=preload("res://scripts/emotion.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Body=preload("res://scripts/body.gd")
const View=preload("res://scripts/pet_view.gd")
const COUNTS=[6,8,8,4,5,8,6,6,6,8,8]
var font: Font
var frames=[]
var pet: PetBrain=Pet.new()
var body: PetBody=Body.new()
var view: PetView
var root: Control
var content: Control
var msg: Label
var mode="home"
var time=0.0
var pet_drag=false
var pet_drag_offset=Vector2i.ZERO
var drag_started=Vector2.ZERO
var drag_original_state="idle"
var drag_velocity=Vector2.ZERO
var drag_tilt=0.0
var drag_previous_mouse=Vector2.ZERO
var drag_reversals=0
var drag_last_sign=0
var rough_window=0.0
var touch_zone="head"
var touch_double=false
var touch_started=0.0
var pet_platforms: Array=[]
var desktop_icons: Array=[]
var helper_pid=-1
var pet_menu: PopupMenu
var tray: StatusIndicator
var pet_speech=""
var pet_speech_until=0.0
var pet_reward_sparkle=0.0
var pet_initialized=false
var ui_ever_opened=false
var pet_mask_key=""
var pet_save_timer=0.0
var probe_timer=0.0
var probe_fullscreen=false
var probe_ok=false
var probe_work={}
var probe_idle=999.0
var saved_window_position=Vector2i(60,60)
var saved_window_size=Vector2i(1080,720)
var toast_timer=0.0
var screen_shot=false
var wardrobe_kind="accessories"
var outfit_poll=0.0
var chat_input: LineEdit
var chat_log: RichTextLabel
var chat_status: Label
var chat_busy=false
var chat_history: Array=[]
var chat_generation=0
var last_greeting=-1
var pending_feed_file=""
var pending_feed_size=0
var pending_feed_mtime=0
var feed_dialog: ConfirmationDialog
func _ready():
 if "--verify-package" in OS.get_cmdline_user_args():
  var valid=true
  for path in ["res://config/life.json","res://personality/identity.md","res://personality/character_traits.json","res://personality/local_dialogue/greetings.json","res://scripts/window_probe.ps1","res://bridge/recycle.ps1"]:
   var exists=FileAccess.file_exists(path);print("PACKAGE_RESOURCE "+path+" "+str(exists));valid=valid and exists
  print("PACKAGE_VERIFY "+str(valid));get_tree().quit(0 if valid else 1);return
 font=load("res://assets/font.ttc")
 for r in range(COUNTS.size()):
  var row=[]
  for i in range(COUNTS[r]): row.append(load("res://assets/character/%d_%d.png"%[r,i]))
  frames.append(row)
 view=View.new(); view.frames=frames; add_child(view)
 build_ui(); setup_pet(); desktop()
 world=World.new();add_child(world);world.activity.connect(world_event);world.restore(Save.data.props,root.theme)
 get_tree().auto_accept_quit=false; get_window().close_requested.connect(on_close_requested)
 get_window().files_dropped.connect(on_files_dropped)
 if "--overview" in OS.get_cmdline_user_args(): pet_overview()
 if OS.has_feature("editor") and "--wardrobe-test" in OS.get_cmdline_user_args():
  Save.data.owned=Catalog.all_items().map(func(item):return item.id); Save.data.wear.outfit="autumn"; Save.equip("maple_beret"); Save.equip("amber_scarf"); wardrobe()
  if "--clothes-test" in OS.get_cmdline_user_args(): wardrobe_kind="outfits";wardrobe()
func style(color: Color,border=Color("3c617a"),radius=14) -> StyleBoxFlat:
 var s=StyleBoxFlat.new(); s.bg_color=color; s.border_color=border; s.set_border_width_all(1); s.set_corner_radius_all(radius)
 s.content_margin_left=16; s.content_margin_right=16; s.content_margin_top=12; s.content_margin_bottom=12; return s
func label(text: String,size=18,color=Color("e2f0fa")) -> Label:
 var l=Label.new();l.text=text;l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",color);return l
func button(text: String,action: Callable,width=150) -> Button:
 var b=Button.new();b.text=text;b.custom_minimum_size=Vector2(width,42);b.add_theme_font_override("font",font);b.add_theme_font_size_override("font_size",16)
 b.add_theme_stylebox_override("normal",style(Color("173248")));b.add_theme_stylebox_override("hover",style(Color("2b5268"),Color("9eddf3")))
 b.add_theme_stylebox_override("pressed",style(Color("37657c")));b.pressed.connect(action);return b
func build_ui():
 var layer=CanvasLayer.new();add_child(layer);root=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);layer.add_child(root)
 var theme=Theme.new();theme.default_font=font;theme.default_font_size=16;root.theme=theme
 var top=HBoxContainer.new();top.position=Vector2(25,20);top.add_theme_constant_override("separation",12);root.add_child(top)
 var title=label("小凛的日常",25);title.custom_minimum_size.x=235;top.add_child(title)
 for pair in [["返回桌宠",desktop],["陪伴",pet_overview],["聊天与工作",chat_page],["衣橱",wardrobe],["回忆",memories],["设置",settings]]:top.add_child(button(pair[0],pair[1],130))
 content=Control.new();content.position=Vector2(25,88);content.size=Vector2(1030,570);root.add_child(content)
 msg=label("",15,Color("c7edff"));msg.position=Vector2(30,684);root.add_child(msg)
func clear_content():
 for node in content.get_children():node.queue_free()
func panel_at(pos: Vector2,size: Vector2) -> VBoxContainer:
 var panel=PanelContainer.new();panel.position=pos;panel.size=size;panel.add_theme_stylebox_override("panel",style(Color("0c2134ee")));content.add_child(panel)
 var box=VBoxContainer.new();box.add_theme_constant_override("separation",12);panel.add_child(box);return box
func toast(text: String):msg.text=text;toast_timer=5
func open_page():leave_desktop();clear_content();mode="home";view.hide()
func portrait(box: VBoxContainer,size=Vector2(240,290)):
 var container=SubViewportContainer.new();container.custom_minimum_size=size;container.stretch=true;box.add_child(container)
 var viewport=SubViewport.new();viewport.size=Vector2i(size);viewport.transparent_bg=true;container.add_child(viewport)
 var actor=View.new();actor.frames=frames;actor.appearance=Save.data.wear;actor.body_variant=body_variant();actor.position=Vector2((size.x-216)/2,maxf(0,(size.y-252)/2));viewport.add_child(actor)
func body_variant() -> String:
 var weight=float(Save.data.pet.get("body_weight",50.0))
 return "hungry" if weight<35 else "fed" if weight>65 else "normal"
func meter(box: VBoxContainer,title: String,value: float,color: Color):
 box.add_child(label(title+"  "+str(int(value)),16))
 var bar=ProgressBar.new();bar.custom_minimum_size=Vector2(240,9);bar.show_percentage=false;bar.value=value;bar.add_theme_stylebox_override("background",style(Color("142c3e"),Color("142c3e"),4));bar.add_theme_stylebox_override("fill",style(color,color,4));box.add_child(bar)
func pet_overview():
 open_page()
 var left=panel_at(Vector2.ZERO,Vector2(300,570));left.add_child(label("今天也在你身边",24));portrait(left,Vector2(260,275))
 left.add_child(label("小凛  ·  "+Emotion.label(Save.data.emotion),20,Color("b7e6f5")))
 left.add_child(label("头有点晕，先缓一会儿" if float(Save.data.pet.dizziness)>=25 else "跑累了，正在喘口气" if pet.state=="winded" else str(Save.data.emotion.reason),15,Color("9bbcd0")))
 left.add_child(label("相伴 %d 天  ·  亲密 %d"%[int(Save.data.pet.days),int(Save.data.bond)],16))
 left.add_child(button("回到桌面",desktop,250))
 var center=panel_at(Vector2(320,0),Vector2(340,570));center.add_child(label("小小的日常",24))
 meter(center,"饱腹",Save.data.hunger,Color("e4c699"));meter(center,"精力",Save.data.energy,Color("9bd3e8"));meter(center,"安心",Save.data.emotion.comfort,Color("a5ddc5"));meter(center,"疲劳",float(Save.data.pet.fatigue),Color("b7bddf"))
 center.add_child(label("今日点心  %d 份"%int(Save.data.food),17))
 var row=HBoxContainer.new();center.add_child(row)
 for i in range(3):
  var b=button(["霜糖","莓果","奶香"][i],func():Save.data.pet.snack_choice=i;pet_action(1);pet_overview(),85);b.tooltip_text="喂一份"+["霜糖饼干","莓果点心","奶香小鱼"][i];row.add_child(b)
 center.add_child(button("轻轻摸头",func():perform_touch("head");pet_overview(),290));center.add_child(button("去桌面陪她玩",func():desktop();pet_action(3),290))
 center.add_child(label("偏爱："+["霜糖饼干","莓果点心","奶香小鱼"][Save.data.pet.tastes.find(Save.data.pet.tastes.max())],15,Color("adc9dc")))
 var right=panel_at(Vector2(680,0),Vector2(350,570));right.add_child(label("带回来的小礼物",24))
 right.add_child(label("发现 %d 次  ·  收藏 %d / %d"%[int(Save.data.pet.discoveries),Save.data.owned.size(),Catalog.all_items().size()],16))
 right.add_child(label("她会在实际桌面活动时，\n偶尔捡到一件小东西。",16,Color("adc9dc")))
 right.add_child(button("看看衣橱",wardrobe,290))
 var recent=Save.data.pet_diary.slice(-5);recent.reverse()
 for item in recent:
  var text=label(str(item),13,Color("adc9dc"));text.custom_minimum_size.x=290;text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(text)
func wardrobe():
 open_page()
 var side=panel_at(Vector2.ZERO,Vector2(300,570));side.add_child(label("小凛的衣橱",25));portrait(side,Vector2(260,280))
 side.add_child(label("她选了："+Catalog.name_of(Save.data.wear.outfit),15))
 side.add_child(label("发型："+Catalog.hair_of(Save.data.wear.outfit),15,Color("adc9dc")))
 for slot in ["head","neck","brooch"]:
  if Save.data.wear[slot]!="":side.add_child(button(Catalog.name_of(Save.data.wear[slot])+" ×",func():Save.unequip(slot);wardrobe(),250))
 side.add_child(label("她会自己挑选服装与发型。",14,Color("adc9dc")))
 var pane=panel_at(Vector2(320,0),Vector2(710,570));pane.add_child(label("桌面拾获 · %d / %d"%[Save.data.owned.size(),Catalog.all_items().size()],23))
 var tabs=HBoxContainer.new();pane.add_child(tabs)
 tabs.add_child(button("饰品搭配",func():wardrobe_kind="accessories";wardrobe(),200))
 tabs.add_child(button("她的衣箱",func():wardrobe_kind="outfits";wardrobe(),200))
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(665,420);pane.add_child(scroll)
 var grid=GridContainer.new();grid.columns=3;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",12);scroll.add_child(grid)
 for item in (Catalog.ACCESSORIES if wardrobe_kind=="accessories" else Catalog.OUTFITS):
  var card=VBoxContainer.new();card.custom_minimum_size=Vector2(207,205);grid.add_child(card)
  var picture=TextureRect.new();picture.texture=view.portrait_texture(item.id);picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;picture.custom_minimum_size=Vector2(200,140)
  picture.modulate=Color.WHITE if item.id in Save.data.owned else Color(.65,.7,.75,.5);card.add_child(picture)
  card.add_child(label(item.name,15))
  var owned=item.id in Save.data.owned;var worn=Save.data.wear[Catalog.slot(item.id)]==item.id
  if Catalog.slot(item.id)=="outfit":
   card.add_child(label("她正在穿" if worn else "她会自己选择" if owned else "桌面随机拾获",14,Color("adc9dc")))
   card.add_child(label(str(item.get("hair","")),13,Color("90aebf")))
  else:
   var b=button("已佩戴" if worn else "戴上" if owned else "桌面随机拾获",func():Save.equip(item.id);wardrobe(),200);b.disabled=not owned or worn;card.add_child(b)
var memory_filter=""
var memory_type="all"
func memories():
 open_page()
 var left=panel_at(Vector2.ZERO,Vector2(300,570));left.add_child(label("记住的事情",24))
 var search=LineEdit.new();search.placeholder_text="搜索记忆…";search.text=memory_filter;left.add_child(search)
 search.text_submitted.connect(func(value):memory_filter=value;memories())
 var types=OptionButton.new();types.add_item("全部类型")
 for kind in Memory.TYPES:types.add_item(kind)
 types.selected=0 if memory_type=="all" else Memory.TYPES.find(memory_type)+1
 types.item_selected.connect(func(index):memory_type="all" if index==0 else Memory.TYPES[index-1];memories());left.add_child(types)
 left.add_child(button("新增明确记忆",func():edit_memory({}),250))
 left.add_child(button("生活日记与收藏",diary_page,250))
 left.add_child(button("导出全部存档与记忆",func():file_dialog(false),250))
 left.add_child(button("导入存档与记忆",func():file_dialog(true),250))
 left.add_child(button("恢复上次备份",func():toast("已恢复" if Save.restore() else "暂无备份");memories(),250))
 left.add_child(label("只有你明确要求记住的信息
会进入长期事实记忆。
敏感条目不发送给模型。",14,Color("adc9dc")))
 var right=panel_at(Vector2(320,0),Vector2(710,570));right.add_child(label("本机长期记忆 · %d 条"%Save.data.memories.size(),24))
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(660,470);right.add_child(scroll)
 var list=VBoxContainer.new();list.custom_minimum_size.x=630;scroll.add_child(list)
 for entry in Save.data.memories:
  if memory_type!="all" and entry.type!=memory_type:continue
  if memory_filter!="" and not str(entry.content).to_lower().contains(memory_filter.to_lower()):continue
  var text=label(("★ " if entry.get("pinned",false) else "")+str(entry.content),16);text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;text.custom_minimum_size.x=620;list.add_child(text)
  list.add_child(label(str(entry.type)+" · "+str(entry.source)+( " · 敏感" if entry.get("sensitive",false) else ""),12,Color("adc9dc")))
  var row=HBoxContainer.new();list.add_child(row)
  row.add_child(button("编辑",func():edit_memory(entry),100))
  row.add_child(button("取消固定" if entry.get("pinned",false) else "固定",func():entry.pinned=not entry.get("pinned",false);Save.write_save();memories(),100))
  row.add_child(button("删除",func():toast("已删除" if Save.forget_memory(entry.id) else "删除未完成，请检查磁盘空间");clear_memory_context();memories(),100))
func clear_memory_context():
 clear_chat_session()
 if is_instance_valid(bubble):bubble.cancel();bubble.history.clear();bubble.full_reply="";bubble.output.clear()
func edit_memory(entry: Dictionary):
 var dialog=ConfirmationDialog.new();dialog.title="编辑长期记忆";dialog.ok_button_text="保存";dialog.cancel_button_text="取消";dialog.size=Vector2i(560,320);add_child(dialog)
 var box=VBoxContainer.new();dialog.add_child(box)
 var text=TextEdit.new();text.custom_minimum_size=Vector2(520,180);text.text=str(entry.get("content",""));box.add_child(text)
 var sensitive=CheckBox.new();sensitive.text="敏感信息（仅本地查看，不提供给 AI）";sensitive.button_pressed=entry.get("sensitive",false);box.add_child(sensitive)
 dialog.confirmed.connect(func():
  var value=text.text.strip_edges().substr(0,2000)
  if value!="":
   if entry.is_empty():
    var id=Memory.remember(Save.data.memories,value)
    for item in Save.data.memories:
     if item.id==id:item.sensitive=sensitive.button_pressed
   else:entry.content=value;entry.sensitive=sensitive.button_pressed;entry.updated=Time.get_unix_time_from_system();entry.confirmed=true;entry.inferred=false
   clear_memory_context();Save.write_save();memories()
  dialog.queue_free()
 )
 dialog.canceled.connect(dialog.queue_free);dialog.popup_centered()
func diary_page():
 open_page()
 var left=panel_at(Vector2.ZERO,Vector2(300,570));left.add_child(label("桌边的小收藏",24))
 left.add_child(button("返回记忆管理",memories,250))
 for name in Save.data.collections:left.add_child(label("✧ "+name+" ×"+str(int(Save.data.collections[name])),16))
 var right=panel_at(Vector2(320,0),Vector2(710,570));right.add_child(label("一起度过的日子",24))
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(660,480);right.add_child(scroll);var list=VBoxContainer.new();list.add_theme_constant_override("separation",14);scroll.add_child(list)
 var entries=Save.data.pet_diary.duplicate();entries.append(Save.Life.day_summary(Time.get_date_string_from_system(),Save.data.life.daily));entries.reverse()
 for entry in entries:
  var l=label(str(entry),15,Color("b4cfdf"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.custom_minimum_size.x=610;list.add_child(l)
func chat_page():
 open_page();mode="chat";chat_generation+=1
 var box=panel_at(Vector2(75,0),Vector2(880,570))
 box.add_child(label("和小凛聊天 · 轻量工作",24))
 chat_status=label("正在连接本机记忆服务…",14,Color("a7c6d8"));box.add_child(chat_status)
 chat_log=RichTextLabel.new();chat_log.custom_minimum_size=Vector2(820,345);chat_log.size_flags_vertical=Control.SIZE_EXPAND_FILL
 chat_log.add_theme_font_override("normal_font",font);chat_log.add_theme_font_size_override("normal_font_size",16)
 chat_log.add_theme_color_override("default_color",Color("e2f0fa"));box.add_child(chat_log)
 var quick=HBoxContainer.new();box.add_child(quick)
 for pair in [["帮我列计划","请根据我接下来提供的目标，先列出可执行的计划和需要确认的问题。"],["整理思路","请帮我梳理下面的问题，区分事实、推测和下一步。"],["写作草稿","请根据我接下来提供的要求写一份草稿，先不要发布或发送。"]]:
  quick.add_child(button(pair[0],func():set_chat_prompt(pair[1]),190))
 quick.add_child(button("清空会话",clear_chat_session,180))
 var row=HBoxContainer.new();box.add_child(row)
 chat_input=LineEdit.new();chat_input.custom_minimum_size=Vector2(690,44);chat_input.placeholder_text="输入消息或工作需求…";chat_input.max_length=4000
 chat_input.text_submitted.connect(func(_text):send_chat());row.add_child(chat_input)
 row.add_child(button("发送",send_chat,100))
 chat_log.append_text("简单寒暄可离线回复；分析与写作使用 DeepSeek。最近对话保存在运行内存；用“记住：……”明确保存本机长期记忆。\n\n")
 var req=HTTPRequest.new();req.timeout=8;add_child(req)
 req.request_completed.connect(func(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray):
  req.queue_free()
  if mode!="chat" or not is_instance_valid(chat_status): return
  if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
   chat_status.text="基础对话可用；DeepSeek 桥接未启动。";return
  var data=JSON.parse_string(body.get_string_from_utf8())
  if data is Dictionary: chat_status.text="已连接 · "+str(data.get("model","DeepSeek"))
 )
 req.request("http://127.0.0.1:8766/status")
func set_chat_prompt(prompt: String):
 if is_instance_valid(chat_input):
  chat_input.text=prompt
  chat_input.grab_focus()
func clear_chat_session():
 chat_history.clear();chat_generation+=1
 if is_instance_valid(chat_log): chat_log.clear()
 if is_instance_valid(chat_status): chat_status.text="当前会话已清空"
func basic_reply(message: String) -> String:
 var text=message.strip_edges().to_lower()
 if text in ["你好","你好呀","嗨","嗨小凛","hello","hi","在吗","小凛在吗"]:
  var lines=JSON.parse_string(FileAccess.get_file_as_string("res://personality/local_dialogue/greetings.json"))
  if lines is Array and lines.size()>1:
   last_greeting=(last_greeting+randi_range(1,lines.size()-1)+lines.size())%lines.size();return str(lines[last_greeting])
  return "在呢。想聊聊，还是有事要我帮忙？"
 if text in ["早上好","早安"]: return "早上好！今天想先做什么？"
 if text in ["晚安","晚上好"]: return "晚上好。需要我陪你聊一会儿吗？"
 if text in ["谢谢","谢谢你","多谢"]: return "不客气，有需要随时叫我。"
 if text in ["你是谁","你叫什么","你叫什么名字"]: return "我是小凛，住在桌面上的小狐狸。简单聊天我能直接回应；复杂问题会请 DeepSeek 帮我一起处理。"
 if text in ["你会做什么","你能做什么","帮助","help"]: return "我能陪你聊几句，也能用 DeepSeek 帮你列计划、整理思路和写草稿。涉及实际操作时，我会先说明需要什么。"
 return ""
func feed_path_allowed(path: String) -> bool:
 if OS.get_name()!="Windows" or not path.is_absolute_path() or not FileAccess.file_exists(path): return false
 var normalized=path.replace("\\","/").to_lower()
 var home=OS.get_environment("USERPROFILE").replace("\\","/").to_lower()
 if home.is_empty(): return false
 for folder in ["desktop","downloads","documents"]:
  if normalized.begins_with(home+"/"+folder+"/"): return true
 return false
func on_files_dropped(files: PackedStringArray):
 if mode!="desktop":
  toast("文件喂食请拖到桌面上的小凛身上。");return
 if files.size()!=1:
  pet_say("一次只能喂一个普通文件。",true);return
 var path=files[0]
 if not feed_path_allowed(path):
  pet_say("先只收桌面、下载或文档里的普通文件。",true);return
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null: pet_say("这个文件打不开，先不吃。",true);return
 var bytes=file.get_length();file.close()
 if bytes>50*1024*1024: pet_say("文件超过 50 MB，这次先不吃。",true);return
 pending_feed_file=path;pending_feed_size=bytes;pending_feed_mtime=FileAccess.get_modified_time(path)
 if not is_instance_valid(feed_dialog):
  feed_dialog=ConfirmationDialog.new();feed_dialog.title="确认文件喂食";feed_dialog.ok_button_text="移到回收站并喂食";feed_dialog.cancel_button_text="取消"
  feed_dialog.confirmed.connect(confirm_file_feed)
  feed_dialog.canceled.connect(func():pending_feed_file="")
  add_child(feed_dialog)
 feed_dialog.dialog_text="要把《%s》（%.1f MB）移到 Windows 回收站吗？\n此操作会改变文件位置，取消则保持原样。"%[path.get_file(),float(bytes)/1048576.0]
 feed_dialog.popup_centered(Vector2i(580,220))
func confirm_file_feed():
 var path=pending_feed_file;pending_feed_file=""
 if not feed_path_allowed(path): pet_say("文件位置已变化，喂食取消。",true);return
 var current=FileAccess.open(path,FileAccess.READ)
 if current==null: pet_say("文件已变化，喂食取消。",true);return
 var current_size=current.get_length();current.close()
 if current_size!=pending_feed_size or FileAccess.get_modified_time(path)!=pending_feed_mtime:
  pet_say("文件内容已变化，请重新拖入。",true);return
 var helper=ProjectSettings.globalize_path("user://recycle.ps1")
 var script=FileAccess.get_file_as_string("res://bridge/recycle.ps1")
 if script.is_empty(): pet_say("回收站组件不可用，文件没有移动。",true);return
 var file=FileAccess.open(helper,FileAccess.WRITE)
 if file==null: pet_say("无法准备回收站组件，文件没有移动。",true);return
 file.store_string(script);file.close()
 var output=[]
 var result=OS.execute("powershell.exe",PackedStringArray(["-NoProfile","-NonInteractive","-ExecutionPolicy","Bypass","-File",helper,"-LiteralPath",path]),output,true,false)
 if result!=0 or FileAccess.file_exists(path):
  pet_say("没有移入回收站，文件仍在原处。",true);return
 Save.data.hunger=minf(100,float(Save.data.hunger)+15)
 Save.data.life.energy_balance+=20
 Save.diary("接过一个文件并送进回收站")
 Save.write_save();pet.change("feed",4);pet_say("收到啦，放进回收站了。",true)
func send_chat():
 if chat_busy or not is_instance_valid(chat_input) or not is_instance_valid(chat_log): return
 var message=chat_input.text.strip_edges()
 if message.is_empty(): return
 var request_generation=chat_generation
 chat_input.clear();chat_busy=true;chat_status.text="小凛正在思考…"
 chat_log.append_text("你："+message+"\n")
 var local=bubble_local(message)
 if local!="":
  chat_log.append_text("小凛："+local+"\n\n")
  chat_history.append({"role":"user","content":message});chat_history.append({"role":"assistant","content":local})
  if chat_history.size()>12: chat_history=chat_history.slice(chat_history.size()-12)
  chat_status.text="基础对话 · 离线";chat_busy=false;return
 var req=HTTPRequest.new();req.timeout=90;add_child(req)
 req.request_completed.connect(func(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray):
  req.queue_free();chat_busy=false
  if mode!="chat" or request_generation!=chat_generation or not is_instance_valid(chat_log): return
  var data=JSON.parse_string(body.get_string_from_utf8())
  if result==HTTPRequest.RESULT_SUCCESS and code==200 and data is Dictionary:
   chat_log.append_text("小凛："+str(data.get("reply",""))+"\n\n")
   chat_history.append({"role":"user","content":message})
   chat_history.append({"role":"assistant","content":str(data.get("reply",""))})
   if chat_history.size()>12: chat_history=chat_history.slice(chat_history.size()-12)
   apply_chat_action(str(data.get("action","")));apply_chat_emotion(str(data.get("emotion","")))
   chat_status.text="已回复 · "+str(data.get("provider","本机"))
  else:
   var error="连接失败或模型不可用"
   if data is Dictionary: error=str(data.get("error",error))
   chat_log.append_text("系统："+error+"\n\n");chat_status.text=error
 )
 var payload=JSON.stringify({"message":message,"history":chat_history,"state":chat_context(message)})
 var error=req.request("http://127.0.0.1:8766/chat",["Content-Type: application/json"],HTTPClient.METHOD_POST,payload)
 if error!=OK:
  req.queue_free();chat_busy=false;chat_log.append_text("系统：无法连接本机核心。\n\n");chat_status.text="本机核心未启动"
func settings():
 open_page();var panel=panel_at(Vector2(160,0),Vector2(710,570));panel.add_child(label("安静而自在",25))
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(660,490);panel.add_child(scroll);var box=VBoxContainer.new();scroll.add_child(box)
 var modes=HBoxContainer.new();box.add_child(modes)
 for pair in [["自由","free"],["安静","quiet"],["工作","work"],["睡眠","sleep"]]:
  modes.add_child(button(pair[0]+(" ✓" if Save.data.life.mode==pair[1] else ""),func():set_life_mode(pair[1]);settings(),145))
 for pair in [["自主生活","autonomy"],["自主运动","exercise"],["主动交流","proactive"]]:
  box.add_child(button(pair[0]+"："+("开" if Save.data.life[pair[1]] else "关"),func():Save.data.life[pair[1]]=not Save.data.life[pair[1]];Save.write_save();settings(),600))
 for pair in [["整屏活动",18,Save.data.pet.whole_screen],["办公避让",11,Save.data.pet.office],["图标互动",19,Save.data.pet.icons],["勿扰",13,Save.data.quiet]]:
  box.add_child(button(pair[0]+"："+("开" if pair[2] else "关"),func():pet_action(pair[1]);settings(),600))
 var row=HBoxContainer.new();box.add_child(row);row.add_child(button("导出存档",func():file_dialog(false),295));row.add_child(button("导入存档",func():file_dialog(true),295))
 box.add_child(button("恢复上次备份",func():toast("已恢复" if Save.restore() else "暂无可用备份"),600))
 box.add_child(button("聊天历史与工作面板",chat_page,600))
 box.add_child(button("找回小凛",func():desktop();pet_action(16),600));box.add_child(button("退出并保存",quit_pet,600))
func file_dialog(importing: bool):
 var dialog=FileDialog.new();dialog.access=FileDialog.ACCESS_FILESYSTEM;dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE if importing else FileDialog.FILE_MODE_SAVE_FILE;dialog.filters=PackedStringArray(["*.json ; 存档"]);dialog.current_file="xiaolin.json";dialog.size=Vector2i(760,480);root.add_child(dialog)
 dialog.file_selected.connect(func(path):
  if importing:
   var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
   if parsed is Dictionary and int(Save.numeric(parsed.get("version",0))) in [4,5]:Save.data=Save.sanitize(parsed);clear_memory_context();world.restore(Save.data.props,root.theme);Save.write_save();toast("已导入")
   else:toast("文件格式不符，进度已保留")
  else:
   var file=FileAccess.open(path,FileAccess.WRITE)
   if file:file.store_string(JSON.stringify(Save.data,"  "));file.close();toast("已导出")
   else:toast("导出失败")
  dialog.queue_free()
 );dialog.canceled.connect(dialog.queue_free);dialog.popup_centered()
func zone_at(point: Vector2) -> String:
 if point.y<88:return "ear"
 if point.y<124:return "head"
 if point.y>218:return "paw"
 if point.x<65 or point.x>165:return "tail"
 return "body"
func perform_touch(kind: String):
 var result=Save.pet_care(kind)
 if result.ok:
  pet.interact(kind)
  if result.get("reward",false) and kind in ["head","body","soothe"]:body.calm(Save.data)
  pet_reward_sparkle=1.5;pet_say(str(result.get("text","♡")),true)
 else:pet_say(str(result.get("text","")),true)
func _input(event):
 if mode=="desktop":desktop_input(event)
 elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:desktop()
func _process(dt: float):
 time+=dt
 if toast_timer>0:toast_timer-=dt
 elif msg:msg.text=""
 if mode=="desktop":
  if not probe_fullscreen:body.tick(Save.data,minf(dt,.1),"sit" if pet_menu.visible or (is_instance_valid(bubble) and bubble.visible) else pet.state,pet_drag)
  if exercise_pending and pet.state=="stretch" and pet.remaining<=.15:
   exercise_pending=false;pet.change("jog",12)
  elif exercise_pending and pet.state!="stretch":exercise_pending=false
  update_desktop(minf(dt,.1));view.show()
  outfit_poll-=dt
  if outfit_poll<=0 and not pet_drag and not pet_menu.visible and pet.state in ["idle","sit","hover","groom","greet"]:
   outfit_poll=15
   var date=Time.get_datetime_dict_from_system()
   var change=Save.maybe_change_outfit(Time.get_unix_time_from_system(),int(date.month),int(date.hour))
   if change.changed: pet.change("groom",2.5);pet_reward_sparkle=1.8
  Emotion.tick(Save.data.emotion,minf(dt,.2),Save.data,pet.state in ["sit","sleep","hover"],Save.data.quiet)
  view.pose=pet.frame_info();view.pet_state=pet.state;view.appearance=Save.data.wear;view.body_variant=body_variant();view.face=pet.direction;view.emotion=Emotion.tag(Save.data.emotion);view.dragging=pet_drag;view.tilt=drag_tilt;view.landing=pet.landing_time;view.sparkle=pet_reward_sparkle;view.dizziness=float(Save.data.pet.dizziness)
 queue_redraw()
 if "--capture" in OS.get_cmdline_user_args() and time>5 and not screen_shot:
  screen_shot=true
  var capture_texture=get_viewport().get_texture()
  if capture_texture!=null:
   capture_texture.get_image().save_png("user://pure-pet.png")
   print("CAPTURE "+ProjectSettings.globalize_path("user://pure-pet.png"))
  quit_pet()
func _draw():
 if not font:return
 if mode=="desktop":
  if time<pet_speech_until and not probe_fullscreen:
   draw_style_box(style(Color("102b40ee"),Color("78b6cb"),10),Rect2(4,2,208,37))
   draw_string(font,Vector2(12,17),pet_speech.substr(0,15),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e0f3fc"))
   draw_string(font,Vector2(12,32),pet_speech.substr(15,15),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e0f3fc"))
  return
 draw_rect(Rect2(0,0,1080,720),Color("091c2b"))
 for i in range(14):
  var p=Vector2(i*96,400+sin(i*1.2)*260);draw_circle(p,160,Color(.15,.34,.43,.08))
func setup_pet():
 pet_menu=PopupMenu.new(); add_child(pet_menu); pet_menu.theme=root.theme
 pet_menu.add_theme_font_size_override("font_size",16)
 var entries={0:"状态、收藏与陪伴日记",1:"喂一份点心",2:"摸摸头",3:"陪她玩一会儿",4:"睡觉 / 唤醒",5:"叫她过来"}
 for id in entries: pet_menu.add_item(entries[id],id)
 pet_menu.add_separator()
 for pair in [[10,"自由散步"],[11,"办公避让"],[12,"窗口边缘行走"],[13,"勿扰模式"]]: pet_menu.add_check_item(pair[1],pair[0])
 pet_menu.add_check_item("整屏巡游",18); pet_menu.add_check_item("图标互动",19)
 pet_menu.add_item("专注 25 分钟 / 取消",14); pet_menu.add_item("切换大小",15); pet_menu.add_item("找回小凛 · 重置位置",16); pet_menu.add_item("靠边休息",17)
 pet_menu.add_separator(); pet_menu.add_item("聊天与工作",23); pet_menu.add_item("衣橱",20); pet_menu.add_item("回忆与收藏",21); pet_menu.add_item("设置",22)
 pet_menu.add_separator()
 for pair in [[31,"玩具与生活道具"],[32,"邀请慢跑"],[33,"接球挑战 / 结束"],[34,"食物菜单"],[35,"记忆翻牌"],[36,"反应力挑战"],[37,"猜拳"]]:pet_menu.add_item(pair[1],pair[0])
 pet_menu.add_separator(); pet_menu.add_item("退出并保存",30)
 pet_menu.id_pressed.connect(pet_action)
 pet_menu.about_to_popup.connect(sync_pet_menu)
 get_viewport().gui_embed_subwindows=false
 if DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_STATUS_INDICATOR):
  tray=StatusIndicator.new(); tray.icon=frames[0][0]; tray.tooltip="小凛桌宠 · 右键菜单"; add_child(tray); tray.menu=pet_menu.get_path(); tray.visible=true
  tray.pressed.connect(func(_button,_where):
   if not get_window().visible: get_window().show()
   if _button==MOUSE_BUTTON_LEFT and mode=="desktop": pet_action(0)
  )
func sync_pet_menu():
 for pair in [[10,bool(Save.data.pet.roam)],[11,bool(Save.data.pet.office)],[12,bool(Save.data.pet.edges)],[13,bool(Save.data.quiet)],[18,bool(Save.data.pet.whole_screen)],[19,bool(Save.data.pet.icons)]]:
  pet_menu.set_item_checked(pet_menu.get_item_index(pair[0]),pair[1])
 pet_menu.set_item_text(pet_menu.get_item_index(1),"喂点心（剩余 %d）"%int(Save.data.food))
 pet_menu.set_item_text(pet_menu.get_item_index(4),"唤醒小凛" if pet.state=="sleep" else "让小凛睡觉")
 pet_menu.set_item_text(pet_menu.get_item_index(14),"取消专注" if float(Save.data.pet.focus_end)>Time.get_unix_time_from_system() else "专注 25 分钟")
func screen_areas() -> Array:
 var areas: Array=[]
 for i in range(DisplayServer.get_screen_count()):
  var rect=DisplayServer.screen_get_usable_rect(i)
  if rect.size.x>100 and rect.size.y>100: areas.append(Rect2(rect))
 if areas.is_empty(): areas.append(Rect2(0,0,1280,720))
 return areas
func desktop():
 if mode=="desktop": return
 if mode!="home" or ui_ever_opened:
  saved_window_position=get_window().position; saved_window_size=get_window().size
 Engine.max_fps=30
 Save.write_save(); clear_content(); mode="desktop"; root.hide(); view.show()
 var win=get_window()
 if DisplayServer.get_name()!="headless":
  win.mode=Window.MODE_WINDOWED; win.borderless=true; win.transparent=true; win.transparent_bg=true; win.always_on_top=true; win.unresizable=true
  win.content_scale_size=Vector2i(216,252); win.size=Vector2i(Vector2(216,252)*pet.scale_factor)
 get_viewport().transparent_bg=true
 if not pet_initialized:
  pet.scale_factor=float(Save.data.pet.scale)
  var remembered=Save.data.pet.position
  if remembered.size()==2:
   pet.pos=Vector2(float(remembered[0]),float(remembered[1])); pet.current_area=pet.area_for(pet.pos+Vector2(108,245)*pet.scale_factor,screen_areas())
   var safe=pet.current_area.grow(-10).has_point(pet.pos+Vector2(108,245)*pet.scale_factor)
   if not safe: pet.reset_position(screen_areas())
  else: pet.reset_position(screen_areas())
  if bool(Save.data.pet.sleep): pet.sleep_now(true)
  else: pet.change("greet",3); Emotion.react(Save.data.emotion,"return")
  pet.discovery_after=35 if int(Save.data.pet.discoveries)==0 else 65
  pet_initialized=true
 else:
  # A window used as a perch may have moved while a game was open.
  pet.support_id=""; pet.grounded=false; pet.velocity=Vector2.ZERO
 if DisplayServer.get_name()!="headless": win.size=Vector2i(Vector2(216,252)*pet.scale_factor); win.position=Vector2i(pet.pos)
 pet_mask_key=""; start_helper(); toast_timer=0; get_window().show()
func leave_desktop():
 if is_instance_valid(world):world.set_display(false)
 if is_instance_valid(mini_game):mini_game.hide()
 if is_instance_valid(bubble):bubble.dismiss()
 if mode!="desktop": return
 Engine.max_fps=60
 save_pet_position(); stop_helper(); pet_drag=false; get_viewport().transparent_bg=false
 var win=get_window()
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_mouse_passthrough(PackedVector2Array())
  win.transparent_bg=false; win.transparent=false; win.borderless=false; win.always_on_top=false; win.unresizable=false
  win.content_scale_size=Vector2i(1080,720); win.size=saved_window_size
  var area=DisplayServer.screen_get_usable_rect()
  if not Rect2i(area).intersects(Rect2i(saved_window_position,saved_window_size)): saved_window_position=area.position+(area.size-saved_window_size)/2
  win.position=saved_window_position; win.call_deferred("grab_focus")
 ui_ever_opened=true; root.show(); view.hide(); mode="home"
func save_pet_position():
 Save.data.pet.position=[pet.pos.x,pet.pos.y]; Save.data.pet.scale=pet.scale_factor; Save.data.pet.sleep=pet.state=="sleep" and pet.manual_sleep
 Save.write_save()
func quit_pet():
 if is_instance_valid(world):world.save_positions()
 save_pet_position(); stop_helper(); get_tree().quit()
func on_close_requested():
 if mode!="desktop": desktop()
 else: quit_pet()
func desktop_input(event):
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   pet_drag=false; pet_menu.position=DisplayServer.mouse_get_position(); pet_menu.popup()
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    Engine.max_fps=60
    touch_started=time; touch_zone=zone_at(event.position); touch_double=event.double_click; drag_reversals=0; drag_last_sign=0; rough_window=time
    pet_drag=true; drag_started=Vector2(DisplayServer.mouse_get_position()); drag_previous_mouse=drag_started; drag_velocity=Vector2.ZERO; drag_tilt=0; drag_original_state=pet.state
    DisplayServer.window_set_mouse_passthrough(PackedVector2Array()); pet_mask_key="drag"
    pet_drag_offset=DisplayServer.mouse_get_position()-get_window().position; pet.velocity=Vector2.ZERO; pet.change("drag",999)
   else: release_pet_drag()
 if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ENTER:open_bubble()
 if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
  if is_instance_valid(bubble):bubble.dismiss()
  if pet_menu.visible: pet_menu.hide()
func release_pet_drag():
 if not pet_drag: return
 pet_drag=false; var moved=Vector2(DisplayServer.mouse_get_position()).distance_to(drag_started)>6
 pet.pos=Vector2(get_window().position); pet.velocity=Vector2.ZERO; pet.support_id=""; pet.grounded=false
 if not moved:
  perform_touch("double" if touch_double else "soothe" if time-touch_started>1.1 else touch_zone)
 else:
  pet.change("idle",8); pet.velocity=Vector2(clampf(drag_velocity.x*.2,-200,200),clampf(drag_velocity.y*.15,-130,180))
  if drag_reversals>=5: Save.rough(); pet_say(Emotion.response("rough",Save.data.emotion),true)
  Save.data.pet.favorite_spot=[pet.pos.x,pet.pos.y]
 body.release()
 if float(Save.data.pet.dizziness)>=35 and moved: pet.change("dizzy",12);pet_say("晕乎乎……先坐一会儿。",true)
 save_pet_position()
func pet_say(text: String,manual=false,duration=5.0):
 if not manual:
  var now=Time.get_unix_time_from_system();var hour=int(Time.get_datetime_dict_from_system().hour);var config=Save.Life.settings()
  if Save.data.quiet or not Save.data.life.proactive or Save.data.life.mode in ["quiet","work","sleep"] or float(Save.data.pet.focus_end)>now or probe_fullscreen or hour>=int(config.quiet_start_hour) or hour<int(config.quiet_end_hour):return
  if now-float(Save.data.life.last_proactive)<float(config.proactive_cooldown_seconds):return
  Save.data.life.last_proactive=now
 pet_speech=text; pet_speech_until=time+duration; pet_mask_key=""
func drain_pet_events(manual=false):
 for event in pet.events:
  if event.type=="say":
   if manual: pet_say(event.text,true)
  elif event.type=="need_action":
   if event.action=="drink":
    if is_instance_valid(world) and world.objects.has("water") and world.objects.water.enabled:
     world.visit("water",pet);continue
    Save.data.life.thirst=minf(100,float(Save.data.life.thirst)+45);Save.diary("喝了一碗水")
   elif event.action=="feed":
    if is_instance_valid(world) and world.objects.has("food") and world.objects.food.enabled:
     world.visit("food",pet);continue
    var result=Save.pet_care("feed")
    if not result.ok: pet.change("idle",5)
  elif event.type=="icon_interest": pet_say("嗅嗅……「"+str(event.name).replace("\n","").substr(0,9)+"」",false,3)
  elif event.type=="discovery":
   var reward=Save.pet_discovery()
   pet_say("捡到了「"+str(reward.text)+"」",false,8) if reward.ok else null
   if reward.ok: pet_reward_sparkle=2.5
 pet.events.clear()
func pet_action(id: int):
 match id:
  0: pet_overview()
  1,2,3:
   var kind={1:"feed",2:"pet",3:"play"}[id]
   var result=Save.pet_care(kind)
   if result.ok:
    pet.interact(kind)
    if kind=="play": pet.change("follow",10)
    pet_say(str(result.get("text","♡")),true); pet_reward_sparkle=1.8
   else: pet_say(result.text,true)
  4:
   if pet.state=="sleep": pet.wake()
   else: pet.sleep_now(true)
   drain_pet_events(true); save_pet_position()
  5:
   if not Save.data.quiet:
    Emotion.react(Save.data.emotion,"call"); pet.change("follow",8); pet_say("♡",true)
  10: Save.data.pet.roam=not Save.data.pet.roam; Save.write_save(); pet_say("可以四处散步啦。" if Save.data.pet.roam else "我会留在这里陪你。",true)
  11: Save.data.pet.office=not Save.data.pet.office; Save.write_save(); pet_say("办公避让已"+("开启" if Save.data.pet.office else "关闭"),true)
  12: Save.data.pet.edges=not Save.data.pet.edges; Save.write_save(); pet_say("窗口边缘行走已"+("开启" if Save.data.pet.edges else "关闭"),true)
  13:
   Save.data.quiet=not Save.data.quiet; Save.write_save()
   if Save.data.quiet: pet.change("sit",6)
   pet_say("我安静陪着你。" if Save.data.quiet else "又可以一起玩啦。",true)
  14:
   if float(Save.data.pet.focus_end)>Time.get_unix_time_from_system(): Save.data.pet.focus_end=0; pet_say("专注已取消。",true)
   else: Save.data.pet.focus_end=Time.get_unix_time_from_system()+25*60; pet.change("sit",6); pet_say("一起专注25分钟，我不打扰你。",true)
   Save.write_save()
  15:
   var old=pet.scale_factor; pet.scale_factor=1.0 if old<.9 else 1.25 if old<1.1 else .75
   pet.pos.y+=(old-pet.scale_factor)*248
   get_window().size=Vector2i(Vector2(216,252)*pet.scale_factor); pet_mask_key=""; save_pet_position()
  16: pet.reset_position(screen_areas()); get_window().position=Vector2i(pet.pos); save_pet_position(); pet_say("在这里！找到我啦。",true)
  17:
   pet.reset_position(screen_areas()); pet.change("sit",10); get_window().position=Vector2i(pet.pos); pet_say("我在角落陪你。",true)
  18: Save.data.pet.whole_screen=not Save.data.pet.whole_screen; Save.write_save()
  19: Save.data.pet.icons=not Save.data.pet.icons; Save.write_save()
  20: wardrobe()
  21: memories()
  22: settings()
  23: open_bubble()
  30: quit_pet()
  31: world_page()
  32: apply_chat_action("jog")
  33:
   if world.game:world.finish_game()
   else:world.summon("ball",pet.pos+Vector2(-150,140),root.theme);world.start_game()
  34: food_page()
  35,36,37: open_mini_game({35:"memory",36:"reaction",37:"rps"}[id])
func update_probe(dt: float):
 probe_timer-=dt
 if probe_timer>0: return
 probe_timer=.35
 pet_platforms=[]; probe_fullscreen=false; probe_work={}; probe_idle=999.0; probe_ok=false; desktop_icons=[]
 if helper_pid<=0 or not FileAccess.file_exists("user://desktop_windows.json"): return
 var parser=JSON.new()
 if parser.parse(FileAccess.get_file_as_string("user://desktop_windows.json"))!=OK:return
 var parsed=parser.data
 if not parsed is Dictionary or not parsed.get("utc",null) is float: return
 var age=Time.get_unix_time_from_system()-float(parsed.utc)
 if age< -2 or age>3: return
 probe_ok=true
 if parsed.get("windows") is Array:
  for item in parsed.windows:
   if item is Dictionary and item.has_all(["id","x","y","w","h"]): pet_platforms.append(item)
 if parsed.get("icons") is Array:
  for icon in parsed.icons:
   if icon is Dictionary and icon.has_all(["id","x","y","w","h"]): desktop_icons.append(icon)
 probe_idle=maxf(0,float(parsed.get("idle",999))); probe_fullscreen=bool(parsed.get("fullscreen",false)); probe_work=parsed.get("foreground",{}) if parsed.get("foreground",{}) is Dictionary else {}
func update_desktop(dt: float):
 Engine.max_fps=60 if pet_drag else 30 if pet.state in ["walk","jog","sprint","float","follow","flee","play","shelter"] or not pet.grounded else 12 if pet.state=="sleep" else 20
 if pet_drag:
  # Poll the button as well, since a release can occur outside the moving window.
  if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): release_pet_drag()
  else:
   var mouse=Vector2(DisplayServer.mouse_get_position()); var areas=screen_areas(); var area=pet.area_for(mouse,areas)
   body.drag(Save.data,mouse-drag_previous_mouse,dt)
   var change_x=mouse.x-drag_previous_mouse.x
   if absf(change_x)>4:
    var dir=int(signf(change_x))
    if time-rough_window>2: drag_reversals=0; rough_window=time
    if drag_last_sign!=0 and drag_last_sign!=dir and absf(change_x)/maxf(dt,.001)>800: drag_reversals+=1
    drag_last_sign=dir
   pet.drag_motion(mouse-drag_previous_mouse,dt)
   drag_velocity=drag_velocity.lerp((mouse-drag_previous_mouse)/maxf(dt,.001),.35); drag_previous_mouse=mouse
   drag_tilt=lerpf(drag_tilt,clampf(-drag_velocity.x/12000,-.035,.035),.3)
   pet.pos=mouse-Vector2(pet_drag_offset); pet.pos.x=clampf(pet.pos.x,area.position.x-50*pet.scale_factor,area.end.x-160*pet.scale_factor); pet.pos.y=clampf(pet.pos.y,area.position.y,area.end.y-70*pet.scale_factor)
   get_window().position=Vector2i(pet.pos); return
 update_probe(dt)
 var now=Time.get_unix_time_from_system()
 if float(Save.data.pet.focus_end)>0 and now>=float(Save.data.pet.focus_end):
  Save.data.pet.focus_end=0; Save.data.mood=minf(100,Save.data.mood+4); Save.diary("完成一次25分钟专注"); Save.write_save(); pet_say("25分钟专注完成，伸个懒腰吧。",true,8)
 var options={"quiet":Save.data.quiet or Save.data.life.mode=="quiet","focus":float(Save.data.pet.focus_end)>now,"fullscreen":probe_fullscreen,"roam":Save.data.pet.roam,"office":Save.data.pet.office,"edges":Save.data.pet.edges,"paused":probe_fullscreen or (is_instance_valid(mini_game) and mini_game.visible) or pet_menu.visible or (is_instance_valid(bubble) and bubble.visible and pet.state not in ["pet","stretch","jog","sit"]),"working":probe_ok and probe_idle<3,"work_rect":pet.rect_of(probe_work),"whole_screen":Save.data.pet.whole_screen,"icons":Save.data.pet.icons,"icon_items":desktop_icons,"emotion":Emotion.tag(Save.data.emotion),"favorite_spot":Save.data.pet.favorite_spot,"hour":Time.get_datetime_dict_from_system().hour}
 if is_instance_valid(bubble) and bubble.visible:
  bubble.follow(pet.pos,pet.scale_factor,pet.current_area)
  if probe_fullscreen:bubble.dismiss()
 if probe_fullscreen and is_instance_valid(mini_game):mini_game.hide()
 var previous_state=pet.state
 pet.tick(dt,screen_areas(),pet_platforms,Vector2(DisplayServer.mouse_get_position()),Save.data,options)
 if is_instance_valid(world) and world.target=="" and pet.state!=previous_state and pet.state in ["sleep","work","stretch"] and not pet.manual_sleep:
  var kind={"sleep":"bed","work":"desk","stretch":"mat"}[pet.state]
  if world.objects.has(kind) and world.objects[kind].enabled and Save.data.life.autonomy:world.visit(kind,pet)
 drain_pet_events()
 if is_instance_valid(world):world.tick(dt,pet,Save.data,screen_areas(),not probe_fullscreen and mode=="desktop" and not Save.data.quiet and Save.data.life.mode=="free" and float(Save.data.pet.focus_end)<=now and not (is_instance_valid(bubble) and bubble.visible) and not (is_instance_valid(mini_game) and mini_game.visible))
 pet_reward_sparkle=maxf(0,pet_reward_sparkle-dt)
 if DisplayServer.get_name()!="headless":
  get_window().position=Vector2i(pet.pos)
  if get_window().always_on_top==probe_fullscreen: get_window().always_on_top=not probe_fullscreen
 update_pet_mask()
 pet_save_timer+=dt
 if pet_save_timer>=30: pet_save_timer=0; save_pet_position()
func update_pet_mask():
 if DisplayServer.get_name()=="headless" or pet_drag: return
 var info=pet.frame_info(); var bubble=time<pet_speech_until and not probe_fullscreen
 var key="%s:%s:%s:%s"%[str(info),str(bubble),str(pet.scale_factor),str(Save.data.wear)]
 if key==pet_mask_key: return
 pet_mask_key=key
 var points=PackedVector2Array([Vector2(42,55),Vector2(170,55),Vector2(203,140),Vector2(185,248),Vector2(38,248),Vector2(14,160)])
 if bubble: points.append_array(PackedVector2Array([Vector2(4,2),Vector2(212,2),Vector2(212,39),Vector2(4,39)]))
 var hull=Geometry2D.convex_hull(points)
 for i in range(hull.size()): hull[i]*=pet.scale_factor
 DisplayServer.window_set_mouse_passthrough(hull)
func start_helper():
 if OS.get_name()!="Windows" or DisplayServer.get_name()=="headless" or helper_pid>0: return
 probe_ok=false
 var path=ProjectSettings.globalize_path("user://window_probe.ps1")
 var src=FileAccess.get_file_as_string("res://scripts/window_probe.ps1")
 var f=FileAccess.open(path,FileAccess.WRITE)
 if not f: return
 f.store_string(src); f.close()
 helper_pid=OS.create_process("powershell.exe",PackedStringArray(["-NoProfile","-NonInteractive","-WindowStyle","Hidden","-ExecutionPolicy","Bypass","-File",path,"-OutputPath",ProjectSettings.globalize_path("user://desktop_windows.json"),"-ParentPid",str(OS.get_process_id())]),false)
func stop_helper():
 if helper_pid>0: OS.kill(helper_pid); helper_pid=-1
 pet_platforms=[]; probe_ok=false

func open_bubble():
 if mode!="desktop":desktop()
 if not is_instance_valid(bubble):
  bubble=ChatBubble.new();bubble.theme=root.theme;bubble.local_reply=bubble_local;bubble.context_provider=chat_context
  add_child(bubble);bubble.action_requested.connect(apply_chat_action);bubble.emotion_requested.connect(apply_chat_emotion);bubble.memory_proposed.connect(confirm_memory_candidate)
 pet.change("look",8);bubble.follow(pet.pos,pet.scale_factor,pet.current_area);bubble.show();bubble.grab_focus();bubble.input.grab_focus()
func bubble_local(message: String) -> String:
 if message.begins_with("记住：") or message.begins_with("记住:"):
  var id=Memory.remember(Save.data.memories,message.substr(3))
  Save.write_save();return "记下了。你可以在回忆面板中查看、编辑或删除。" if id!="" else "想让我记住什么？"
 if message.contains("今天做了什么"):
  return Save.Life.day_summary(Time.get_date_string_from_system(),Save.data.life.daily)
 return basic_reply(message)
func chat_context(message: String) -> Dictionary:
 var memories=Memory.retrieve(Save.data.memories,message)
 var relevant=[]
 for entry in memories:relevant.append({"type":entry.type,"content":entry.content,"source":entry.source})
 return {"time":Time.get_datetime_string_from_system(),"mood":Emotion.label(Save.data.emotion),"energy":Save.data.energy,"hunger":Save.data.hunger,"fatigue":Save.data.pet.fatigue,"body_weight":Save.data.pet.body_weight,"wear":Save.data.wear,"behavior":pet.state_label(),"today":Save.Life.day_summary(Time.get_date_string_from_system(),Save.data.life.daily),"recent_events":Save.data.pet_diary.slice(-4),"memories":relevant}
func apply_chat_action(action: String):
 if pet_drag or pet.state in ["sleep","dizzy","winded"]:return
 match action:
  "head":perform_touch("head")
  "stretch":pet.change("stretch",3)
  "rest":pet.change("sit",15)
  "jog":
   if Save.data.energy>55 and Save.data.pet.fatigue<25 and Save.data.life.thirst>35 and Save.data.pet.roam and not Save.data.quiet:pet.change("stretch",3);exercise_pending=true
var exercise_pending=false


func world_event(action: String,text: String):
 match action:
  "invite_prop":world.visit(text,pet)
  "feed":Save.pet_care("feed")
  "exercise":exercise_pending=true
  "say":pet_say(text,true,8)
  "toy_finished":Save.Life.touch(Save.data,"play");Save.data.mood=minf(100,float(Save.data.mood)+3);pet_say("这个小玩具还挺有意思的。")
  "game_finished":Save.diary(text);pet_say(text,true,8);Save.write_save()
  "prop_used":Save.diary("使用了生活道具："+text)

func world_page():
 open_page();var box=panel_at(Vector2(80,0),Vector2(880,570));box.add_child(label("桌面玩具与生活道具",24))
 box.add_child(label("拖动可以移动或抛出，右键道具可收起。点击生活道具邀请小凛使用。",15))
 var grid=GridContainer.new();grid.columns=4;box.add_child(grid)
 var names={"ball":"小球","yarn":"毛线球","butterfly":"小蝴蝶","bubble":"泡泡","laser":"激光点","frisbee":"飞盘","paper":"小纸团","wand":"逗宠棒","bed":"小床","sofa":"小沙发","water":"水碗","food":"食盆","desk":"小书桌","book":"书本","computer":"小电脑","scale":"体重秤","mat":"运动垫","treadmill":"跑步机"}
 for kind in names:
  grid.add_child(button(names[kind],func():desktop();world.summon(kind,pet.pos+Vector2(-100,150),root.theme),190))
 box.add_child(button("收起全部道具",func():world.hide_all();world.save_positions();Save.write_save();desktop(),790))
func food_page():
 open_page();var box=panel_at(Vector2(180,0),Vector2(650,570));box.add_child(label("一起吃点什么",24))
 var grid=GridContainer.new();grid.columns=2;box.add_child(grid)
 var foods=Save.Life.settings().foods
 for id in foods:
  grid.add_child(button(str(foods[id].name),func():
   var result=Save.Life.feed(Save.data,id)
   if result.ok:Emotion.react(Save.data.emotion,"feed",id in Save.Life.food_preferences.get("likes",[]));Save.Life.touch(Save.data,"feed");Save.diary(result.text);Save.write_save();desktop();pet.change("feed",4);pet_say(result.text,true)
   else:toast(result.text)
  ,280))
 box.add_child(button("回到桌宠",desktop,580))

func open_mini_game(kind: String):
 if pet.state in ["sleep","dizzy","winded"] or Save.data.energy<25:pet_say("先休息一会儿，待会再玩吧。",true);return
 if is_instance_valid(mini_game):mini_game.queue_free()
 mini_game=MiniGame.new();mini_game.kind=kind;mini_game.theme=root.theme;add_child(mini_game)
 var area=pet.current_area;mini_game.position=Vector2i(Vector2(clampf(pet.pos.x-200,area.position.x,area.end.x-420),clampf(pet.pos.y-390,area.position.y,area.end.y-390)))
 mini_game.finished.connect(func(game_kind,score):
  Save.diary("一起玩了"+{"memory":"记忆翻牌","reaction":"反应力挑战","rps":"猜拳"}.get(game_kind,game_kind)+"，得分 %d"%score)
  Save.Life.touch(Save.data,"play");Emotion.react(Save.data.emotion,"play");Save.write_save();pet.change("greet",3)
 )
 pet.change("look",60);mini_game.show()

func apply_chat_emotion(emotion: String):
 if emotion=="joy":Save.data.emotion.joy=minf(100,float(Save.data.emotion.joy)+5)
 elif emotion=="comfort":Save.data.emotion.comfort=minf(100,float(Save.data.emotion.comfort)+3)
func confirm_memory_candidate(text: String):
 var dialog=ConfirmationDialog.new();dialog.title="这件事要记住吗？";dialog.dialog_text=text.substr(0,1000);dialog.ok_button_text="确认记住";dialog.cancel_button_text="暂不保存";add_child(dialog)
 dialog.confirmed.connect(func():Memory.remember(Save.data.memories,text,"fact","user_confirmed_ai_suggestion",true);Save.write_save();dialog.queue_free())
 dialog.canceled.connect(dialog.queue_free);dialog.popup_centered(Vector2i(480,210))

func set_life_mode(next: String):
 var previous=str(Save.data.life.mode);Save.data.life.mode=next
 if next=="sleep":pet.sleep_now(true)
 elif previous=="sleep" and pet.state=="sleep":pet.wake()
 Save.write_save()
