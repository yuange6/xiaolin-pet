extends Node2D
const Interactions=preload("res://scripts/pet_interactions.gd")
var interactions
const CatchHUD=preload("res://scripts/catch_hud.gd")
var catch_hud: Window
const MiniGame=preload("res://scripts/mini_game.gd")
var mini_game: Window
const Exercise=preload("res://scripts/exercise.gd")
var exercise=Exercise.new()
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
const Continuity=preload("res://scripts/continuity.gd")
var drag_moved=false
var drag_velocity=Vector2.ZERO
var drag_tilt=0.0
var drag_previous_mouse=Vector2.ZERO
var drag_reversals=0
var drag_last_sign=0
var rough_window=0.0
var touch_zone="head"
var repeated_touch_kind=""
var repeated_touch_count=0
var repeated_touch_time=-10.0
var touch_brush=false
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
var hotkey_serial=0
var hotkey_available=false
var probe_ok=false
var probe_work={}
var previous_idle=-1.0
var continuous_work=0.0
var probe_idle=999.0
var saved_window_position=Vector2i(60,60)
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
var activity_state=""
var activity_seconds=0.0
var reflection_poll=60.0
var last_greeting=-1
var travel_speed=0.0
var recall_count=0
var unanswered=0
var snooze_until=0.0
var pending_feed_file=""
var pending_feed_size=0
var pending_feed_mtime=0
func _ready():
 if "--verify-package" in OS.get_cmdline_user_args() or "--verify-package" in OS.get_cmdline_args():
  var valid=true
  for path in ["res://config/life.json","res://personality/identity.md","res://personality/character_traits.json","res://personality/local_dialogue/greetings.json","res://scripts/window_probe.ps1","res://bridge/recycle.ps1"]:
   var exists=FileAccess.file_exists(path);print("PACKAGE_RESOURCE "+path+" "+str(exists));valid=valid and exists
  for name in ["identity.json","personality.json","speaking_style.json","preferences.json","core_values.md","speaking_style.md","boundaries.md","relationship_rules.md","world_view.md","self_awareness.md","user_relationship.md","interaction_rules.md","food_preferences.json","emotional_rules.json","behavior_preferences.json","interests.json","daily_habits.json","growth_rules.json","dialogue_examples.json"]:
   var exists=FileAccess.file_exists("res://personality/"+name);print("PACKAGE_PERSONALITY "+name+" "+str(exists));valid=valid and exists
  for name in ["greetings","happiness","sadness","boredom","sleep","exercise","eating","working","slacking","affection","curiosity","complaints","random_thoughts"]:
   valid=valid and FileAccess.file_exists("res://personality/local_dialogue/"+name+".json")
  for asset in ["motion/front","motion/side","motion/beats","motion/airborne","life_actions/turn","life_actions/runner_bodies","life_actions/runner_accessories"]:
   var loaded=load("res://assets/"+asset+".png")
   var usable=loaded is Texture2D and loaded.get_width()>=700
   print("PACKAGE_MOTION ",asset," ",usable)
   valid=valid and usable
  for outfit in [""]+Catalog.all_items().map(func(item):return item.id):
   valid=valid and outfit in View.Runner.IDS
   var prefix="res://assets/life_actions/"+("default" if outfit=="" else outfit)
   var path=prefix+("_full" if ResourceLoader.exists(prefix+"_full.png") else "_daily")
   var exists=ResourceLoader.exists(path+".png") and FileAccess.file_exists(path+".qc.json");print("PACKAGE_ACTION_ART "+str(outfit)+" "+str(exists));valid=valid and exists
  for action in ["blink","talk","drink","eat","jump","wake","walk","wave","rest","tired","catch","read","run","mint_walk","mint_walk_left","mint_run","mint_left"]:
   var path="res://assets/life_actions/sequence_"+action
   var ok=ResourceLoader.exists(path+".png") and FileAccess.file_exists(path+".qc.json")
   if ok:
    var info=JSON.parse_string(FileAccess.get_file_as_string(path+".qc.json"))
    ok=info is Dictionary and info.get("cells",[]).size()==6
   print("PACKAGE_SEQUENCE ",action," ",ok)
   valid=valid and ok
  valid=valid and FileAccess.file_exists("res://assets/life_actions/gait_offsets.json")
  for group in range(3):
   var path="res://assets/life_actions/left_%d"%group
   valid=valid and ResourceLoader.exists(path+".png") and FileAccess.file_exists(path+".qc.json")
  print("PACKAGE_VERIFY "+str(valid));get_tree().quit(0 if valid else 1);return
 font=load("res://assets/font.ttc")
 for r in range(COUNTS.size()):
  var row=[]
  for i in range(COUNTS[r]): row.append(load("res://assets/character/%d_%d.png"%[r,i]))
  frames.append(row)
 view=View.new(); view.frames=frames; add_child(view);view.bounds_changed.connect(update_pet_mask)
 build_ui();interactions=Interactions.new(self);setup_pet();desktop()
 world=World.new();add_child(world);world.activity.connect(world_event);world.restore(Save.data.props,root.theme)
 get_tree().auto_accept_quit=false; get_window().close_requested.connect(on_close_requested)
 get_window().files_dropped.connect(on_files_dropped)
 if "--isolated-check" in OS.get_cmdline_user_args():
  call_deferred("check_installed_client")
 if "--overview" in OS.get_cmdline_user_args(): pet_overview()
 if OS.has_feature("editor") and "--wardrobe-test" in OS.get_cmdline_user_args():
  Save.data.owned=Catalog.all_items().map(func(item):return item.id); Save.data.wear.outfit="autumn"; Save.equip("maple_beret"); Save.equip("amber_scarf"); wardrobe()
  if "--clothes-test" in OS.get_cmdline_user_args(): wardrobe_kind="outfits";wardrobe()
func check_installed_client():
 var nonce=OS.get_environment("XIAOLIN_TEST_NONCE")
 var port=int(OS.get_environment("XIAOLIN_TEST_PORT"))
 if nonce.length()!=32 or port<1024 or port>65535 or not OS.get_user_data_dir().contains("xiaolin-check-"):
  get_tree().quit(2);return
 stop_helper()
 Save.data.energy=95;Save.data.pet.fatigue=0
 pet.change("idle",5);pet_action(33)
 await get_tree().create_timer(.5).timeout
 var entered=world.game and world.objects.ball.visible
 open_bubble()
 await get_tree().create_timer(.25).timeout
 var cleaned=entered and not world.game and not world.objects.ball.enabled and not world.objects.ball.visible and not catch_hud.visible
 print("CHECK_TOY ",cleaned)
 bubble.bridge_port=port
 bubble.input.text=nonce+" cancel";bubble.send()
 await get_tree().create_timer(1).timeout
 bubble.cancel()
 await get_tree().create_timer(.7).timeout
 bubble.input.text=nonce+" check";bubble.send()
 for i in range(850):
  if not bubble.busy:break
  await get_tree().create_timer(.1).timeout
 var ok=cleaned and bubble.visible and bubble.output.text.contains("小凛在线") and Save.data.usage.cancelled==1 and Save.data.usage.failures==0 and Save.data.usage.requests==2
 print("CHECK_CHAT ",ok," tokens=",Save.data.usage.tokens," failures=",Save.data.usage.failures)
 bubble.dismiss()
 if ok:print("CHECK_OK")
 get_tree().quit(0 if ok else 1)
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
 root=Control.new();root.visible=false;add_child(root)
 var theme=Theme.new();theme.default_font=font;theme.default_font_size=16;root.theme=theme
 content=Control.new();root.add_child(content);msg=Label.new();root.add_child(msg)
func clear_content():
 for node in content.get_children():node.queue_free()
func toast(text: String):pet_say(text,true)
func open_page():interactions.overview()
func body_variant() -> String:
 var weight=float(Save.data.pet.get("body_weight",50.0))
 return "hungry" if weight<35 else "fed" if weight>65 else "normal"
func pet_overview():
 interactions.overview()
func wardrobe():
 interactions.wardrobe()
func memories():
 interactions.memories()
func clear_memory_context():
 clear_chat_session()
 if is_instance_valid(bubble):bubble.cancel();bubble.history.clear();bubble.full_reply="";bubble.output.clear()
func edit_memory(entry: Dictionary):
 interactions.edit_memory(entry)
func diary_page():
 interactions.diary()
func chat_page():
 interactions.history()
func set_chat_prompt(prompt: String):
 open_bubble();bubble.input.text=prompt;bubble.input.grab_focus()
func clear_chat_session():
 Save.data.short_term=[]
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
 if text in ["累不累","你累吗","你累不累","累不累？"]:
  if pet.state in ["sleep","sleepy","yawn"]:return "眼睛都快合上了……我先眯一小会儿。"
  if Save.data.pet.fatigue>=35 or Save.data.energy<30:return "尾巴都快拖到地上了，先让我坐一会儿吧。"
  return "还有精神呢。要不要试试接球？" if not Save.data.quiet else "还好，我在旁边安静待一会儿。"
 if text in ["你穿了什么","今天穿什么","你穿的是什么"]:
  return "我现在穿的是"+Catalog.name_of(Save.data.wear.outfit)+"。"
 if text in ["你最近喜欢什么","你最近有什么习惯"]:
  var interests=Continuity.interests(Save.data.memories)
  if interests.is_empty():return "还没攒够能看出习惯的记录。再一起玩几天看看？"
  var habit=str(interests[-1]).get_slice("（",0)
  var label=habit.get_slice("：",1)
  if habit.begins_with("实际记录中常选择"):return "最近好几次都挑了"+label+"。嗯，我好像有点偏心它。"
  if habit.begins_with("实际记录中常玩"):return "最近一有空我就想玩"+label+"。"
  if habit.begins_with("我常穿"):return "最近总想穿"+label+"，你发现了吗？"
  return "翻了翻日记，我最近常练"+label+"。"
 if text in ["早上好","早安"]: return "早上好！今天想先做什么？"
 if text in ["晚安","晚上好"]: return "晚上好。需要我陪你聊一会儿吗？"
 if text in ["谢谢","谢谢你","多谢"]: return "不客气，有需要随时叫我。"
 if text in ["你是谁","你叫什么","你叫什么名字"]: return "我是小凛，住在桌面上的小狐狸。简单聊天我能直接回应；复杂问题会请 DeepSeek 帮我一起处理。"
 if text in ["你会做什么","你能做什么","帮助","help"]: return "我会在桌面上陪你聊天、玩耍，也会记住你明确想让我记住的事。想摸摸头，或一起玩球都可以。"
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
 interactions.confirm_feed(path,bytes)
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
 if is_instance_valid(bubble):bubble.send()
func settings():
 interactions.settings()
func file_dialog(importing: bool):
 interactions.backup(importing)
func zone_at(point: Vector2) -> String:
 if point.y<88:return "ear"
 if point.y<124:return "head"
 if point.y>218:return "paw"
 if point.y<145 and point.x>85 and point.x<140:return "chin"
 if point.y>175 and point.x>80 and point.x<150:return "belly"
 if point.x<65 or point.x>165:return "tail"
 return "body"
func perform_touch(kind: String):
 unanswered=0
 if repeated_touch_kind==kind and time-repeated_touch_time<1.2:repeated_touch_count+=1
 else:repeated_touch_count=1
 repeated_touch_kind=kind;repeated_touch_time=time
 if repeated_touch_count>=5:
  pet.recent_action=kind
  if pet.state!="sleep":pet.change("flee",2)
  pet_say("别连续戳啦，慢一点我才能反应过来。",true);return
 var was_sleeping=pet.state=="sleep";var was_slacking=pet.state=="slack"
 var result=Save.pet_care(kind)
 if result.ok:
  pet.interact(kind)
  if result.get("reward",false) and kind in ["head","body","soothe"]:body.calm(Save.data)
  pet_reward_sparkle=1.5;pet_say(Save.Dialogue.touch(kind,Save.data,true) if was_sleeping else Save.Dialogue.line("slacking",Save.data) if was_slacking else str(result.get("text","♡")),true)
 else:pet_say(str(result.get("text","")),true)
func _input(event):
 if mode=="desktop":desktop_input(event)
 elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:desktop()
func _process(dt: float):
 time+=dt
 if toast_timer>0:toast_timer-=dt
 elif msg:msg.text=""
 if mode=="desktop":
  track_activity(minf(dt,.1))
  reflection_poll-=dt
  if reflection_poll<=0:
   reflection_poll=300
   if int(Time.get_datetime_dict_from_system().hour)>=22:Save.reflect_now()
  if not probe_fullscreen:body.tick(Save.data,minf(dt,.1),"sit" if pet_menu.visible or (is_instance_valid(bubble) and bubble.visible) else pet.state,pet_drag)
  if exercise_pending and not exercise.active:
   exercise_pending=false;invite_exercise("jog")
  exercise.step(minf(dt,.1),Save.data,pet,pet_menu.visible or probe_fullscreen)
  for event in exercise.events:
   if event.type=="finished":
    if event.seconds>=3 and Save.data.life.autonomy:pet.utility.plan_recovery()
    Save.record_event("activity",{"name":Exercise.NAMES.get(event.kind,event.kind),"action":"exercise:"+str(event.kind),"seconds":event.seconds,"result":"完成" if event.completed else "休息后结束"})
    Save.diary(Exercise.NAMES.get(event.kind,event.kind)+"活动了 %d 秒"%int(event.seconds)+("，已完成。" if event.completed else "，中途结束。"));Save.write_save();pet_say(Save.Dialogue.line("exercise",Save.data))
  exercise.events.clear()
  update_desktop(minf(dt,.1));interactions.tick();view.visible=not probe_fullscreen;view.set_process(not probe_fullscreen)
  outfit_poll-=dt
  if outfit_poll<=0 and not pet_drag and not pet_menu.visible and pet.state in ["idle","sit","hover","groom","greet"]:
   outfit_poll=15
   var date=Time.get_datetime_dict_from_system()
   var change=Save.maybe_change_outfit(Time.get_unix_time_from_system(),int(date.month),int(date.hour))
   if change.changed: Save.record_event("outfit",{"name":Catalog.name_of(Save.data.wear.outfit)});pet.change("groom",2.5);pet_reward_sparkle=1.8
  Emotion.tick(Save.data.emotion,minf(dt,.2),Save.data,pet.state in ["sit","sleep","hover"],Save.data.quiet)
  view.fatigue=float(Save.data.pet.fatigue);view.grounded=pet.grounded
  view.vertical_speed=pet.velocity.y/maxf(.01,pet.scale_factor);view.until_jump=pet.next_jump-pet.state_time
  view.pose=pet.frame_info();view.pet_state="drag" if drag_moved else "groom" if pet_drag and touch_brush else "think" if is_instance_valid(bubble) and bubble.visible and bubble.busy else "talk" if is_instance_valid(bubble) and bubble.visible and not bubble.paused and bubble.shown<bubble.full_reply.length() else "catch_ball" if pet.state=="play" and is_instance_valid(world) and world.last_toy=="ball" and world.waiting_for_throw and world.game else pet.state;view.appearance=Save.data.wear;view.body_variant=body_variant();view.body_weight=float(Save.data.pet.body_weight);view.travel_speed=drag_velocity.length()/pet.scale_factor if drag_moved else travel_speed;view.face=signi(int(pet.velocity.x)) if absf(pet.velocity.x)>5 else pet.direction;view.emotion=Emotion.tag(Save.data.emotion);view.dragging=drag_moved;view.tilt=drag_tilt;view.landing=pet.landing_time;view.sparkle=pet_reward_sparkle;view.dizziness=float(Save.data.pet.dizziness)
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
func setup_pet():
 pet_menu=PopupMenu.new(); add_child(pet_menu); pet_menu.theme=root.theme
 pet_menu.add_theme_font_size_override("font_size",16)
 for pair in [[23,"和小凛聊天"],[0,"身边的小日常"],[34,"吃点什么"],[20,"换件衣服"],[31,"玩具与小物"],[32,"一起运动"]]:pet_menu.add_item(pair[1],pair[0])
 var play_menu=PopupMenu.new();play_menu.name="Play";play_menu.theme=root.theme;pet_menu.add_child(play_menu);play_menu.add_item("冰晶接球",33);play_menu.add_item("霜星翻牌",35);play_menu.id_pressed.connect(pet_action);pet_menu.add_submenu_item("一起玩","Play")
 pet_menu.add_separator()
 for pair in [[5,"叫她过来"],[4,"睡觉 / 唤醒"],[14,"专注 25 分钟"],[21,"回忆与日记"],[15,"桌宠大小"],[22,"身边的设置"]]:pet_menu.add_item(pair[1],pair[0])
 pet_menu.add_separator();pet_menu.add_item("退出并保存",30)
 pet_menu.id_pressed.connect(pet_action)
 pet_menu.about_to_popup.connect(sync_pet_menu)
 get_viewport().gui_embed_subwindows=false
 if DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_STATUS_INDICATOR):
  tray=StatusIndicator.new(); tray.icon=frames[0][0]; tray.tooltip="小凛桌宠 · 右键菜单"; add_child(tray); tray.menu=pet_menu.get_path(); tray.visible=true
  tray.pressed.connect(func(_button,_where):
   if not get_window().visible: get_window().show()
   if _button==MOUSE_BUTTON_LEFT and mode=="desktop": pet_action(0)
  )
func set_pet_size(value: float):
 if pet_drag or not is_finite(value):return
 var foot=pet.pos+Vector2(108,248)*pet.scale_factor
 var area=pet.area_for(foot,screen_areas())
 pet.scale_factor=clampf(snappedf(value,.05),.5,2.0)
 var size=Vector2(216,252)*pet.scale_factor
 pet.pos=foot-Vector2(108,248)*pet.scale_factor
 pet.pos.x=clampf(pet.pos.x,area.position.x,maxf(area.position.x,area.end.x-size.x))
 pet.pos.y=clampf(pet.pos.y,area.position.y,maxf(area.position.y,area.end.y-size.y))
 if DisplayServer.get_name()!="headless":
  get_window().size=Vector2i(size.round());get_window().position=Vector2i(pet.pos.round())
 pet_mask_key="";update_pet_mask()
 Save.data.pet.scale=pet.scale_factor
func sync_pet_menu():
 pet_menu.set_item_text(pet_menu.get_item_index(15),"桌宠大小  %d%%"%roundi(pet.scale_factor*100))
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
  saved_window_position=get_window().position
 Engine.max_fps=20
 Save.write_save(); clear_content(); mode="desktop"; root.hide(); view.show()
 var win=get_window()
 if DisplayServer.get_name()!="headless":
  win.mode=Window.MODE_WINDOWED; win.borderless=true; win.transparent=true; win.transparent_bg=true; win.always_on_top=true; win.unresizable=true
  win.content_scale_size=Vector2i(216,252); win.size=Vector2i((Vector2(216,252)*pet.scale_factor).round())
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
 if DisplayServer.get_name()!="headless": win.size=Vector2i((Vector2(216,252)*pet.scale_factor).round()); win.position=Vector2i(pet.pos)
 pet_mask_key=""; start_helper(); toast_timer=0; get_window().show()
func leave_desktop():
 interactions.overview()
func save_pet_position():
 Save.data.pet.position=[pet.pos.x,pet.pos.y]; Save.data.pet.scale=pet.scale_factor; Save.data.pet.sleep=pet.state=="sleep" and pet.manual_sleep
 Save.write_save()
func quit_pet():
 flush_activity()
 if is_instance_valid(world):world.save_positions()
 save_pet_position(); stop_helper(); get_tree().quit()
func on_close_requested():
 if mode!="desktop": desktop()
 else: quit_pet()
func desktop_input(event):
 if event is InputEventMouseButton:
  if event.ctrl_pressed and event.pressed and not pet_drag and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   set_pet_size(pet.scale_factor+(.05 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.05))
   save_pet_position()
   return
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   if pet_drag:release_pet_drag(true)
   pet_menu.position=DisplayServer.mouse_get_position(); pet_menu.popup()
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    if pet_drag:return
    Engine.max_fps=24
    touch_started=time;touch_brush=event.shift_pressed; touch_zone=zone_at(event.position); touch_double=event.double_click; drag_reversals=0; drag_last_sign=0; rough_window=time
    pet_drag=true; drag_started=Vector2(DisplayServer.mouse_get_position()); drag_previous_mouse=drag_started; drag_velocity=Vector2.ZERO; drag_tilt=0; drag_moved=false
    pet_drag_offset=DisplayServer.mouse_get_position()-get_window().position
   else: release_pet_drag()
 if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ENTER:open_bubble()
 if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
  if is_instance_valid(bubble):bubble.dismiss()
  if pet_menu.visible: pet_menu.hide()
func start_drag_if_needed(mouse: Vector2) -> bool:
 if drag_moved:return true
 if touch_brush or mouse.distance_to(drag_started)<=6:return false
 drag_moved=true
 pet.velocity=Vector2.ZERO
 pet.change("drag",999)
 DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2.ZERO,Vector2(get_window().size.x,0),Vector2(get_window().size),Vector2(0,get_window().size.y)])); pet_mask_key="drag"
 return true
func release_pet_drag(cancelled=false):
 if not pet_drag: return
 pet_drag=false
 var moved=drag_moved
 drag_moved=false
 if not moved and cancelled:return
 if moved:
  pet.pos=Vector2(get_window().position);pet.velocity=Vector2.ZERO
  pet.support_id="";pet.grounded=false
 if not moved:
  perform_touch("brush" if touch_brush else "double" if touch_double else "hug" if time-touch_started>1.1 else touch_zone)
 else:
  pet.change("idle",8); pet.velocity=Vector2(clampf(drag_velocity.x*.2,-200,200),clampf(drag_velocity.y*.15,-130,180))
  if drag_reversals>=5: Save.rough(); pet_say(Emotion.response("rough",Save.data.emotion),true)
  Save.data.pet.favorite_spot=[pet.pos.x,pet.pos.y]
  Save.record_event("rest_spot",{"x":pet.pos.x,"y":pet.pos.y})
 body.release()
 if float(Save.data.pet.dizziness)>=35 and moved: pet.change("dizzy",12);pet_say("晕乎乎……先坐一会儿。",true)
 save_pet_position()
func pet_say(text: String,manual=false,duration=5.0):
 if not manual:
  var now=Time.get_unix_time_from_system();var hour=int(Time.get_datetime_dict_from_system().hour);var config=Save.Life.settings()
  if Save.data.quiet or not Save.data.life.proactive or Save.data.life.mode in ["quiet","work","sleep"] or float(Save.data.pet.focus_end)>now or probe_fullscreen or in_quiet_hours(hour):return
  if now<snooze_until or (is_instance_valid(bubble) and bubble.visible):return
  if now-float(Save.data.life.last_proactive)<float(Save.data.chat_settings.proactive_cooldown)*pow(2,mini(3,unanswered)):return
  unanswered+=1
  Save.data.life.last_proactive=now
 pet_speech=text; pet_speech_until=time+duration; pet_mask_key=""
func drain_pet_events(manual=false):
 for event in pet.events:
  if event.type=="exercise_request":exercise_pending=true
  elif event.type=="say":
   if manual: pet_say(event.text,true)
  elif event.type=="need_action":
   if event.action=="drink":
    if is_instance_valid(world) and world.objects.has("water") and world.objects.water.enabled:
     world.visit("water",pet);continue
    Save.data.life.thirst=minf(100,float(Save.data.life.thirst)+45);Save.diary("喝了一碗水");Save.record_event("drink",{})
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
  15:interactions.size_page()
  16: pet.reset_position(screen_areas()); get_window().position=Vector2i(pet.pos); save_pet_position(); pet_say("在这里！找到我啦。",true)
  17:
   pet.reset_position(screen_areas()); pet.change("sit",10); get_window().position=Vector2i(pet.pos); pet_say("我在角落陪你。",true)
  18: Save.data.pet.whole_screen=not Save.data.pet.whole_screen; Save.write_save()
  19: Save.data.pet.icons=not Save.data.pet.icons; Save.write_save();stop_helper();desktop_icons=[];start_helper()
  20: wardrobe()
  21: memories()
  22: settings()
  23: open_bubble()
  30: quit_pet()
  31: world_page()
  32: exercise_page()
  33:
   if is_instance_valid(bubble):bubble.dismiss()
   if is_instance_valid(mini_game) and mini_game.visible:mini_game.finish();mini_game.hide()
   if world.game:world.finish_game(false)
   elif Save.data.energy<40 or Save.data.pet.fatigue>35 or pet.state in ["sleep","winded","dizzy"]:pet_say("让我歇一会儿，再一起接球吧。",true)
   else:world.summon("ball",pet.pos+Vector2(-150,140),root.theme);world.start_game()
  34: food_page()
  35: open_mini_game("memory")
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
 if int(parsed.get("source_pid",-1))!=helper_pid:return
 var age=Time.get_unix_time_from_system()-float(parsed.utc)
 if age< -2 or age>3: return
 probe_ok=true
 if parsed.get("windows") is Array:
  for item in parsed.windows:
   if item is Dictionary and item.has_all(["id","x","y","w","h"]): pet_platforms.append(item)
 if parsed.get("icons") is Array:
  for icon in parsed.icons:
   if icon is Dictionary and icon.has_all(["id","x","y","w","h"]): desktop_icons.append(icon)
 hotkey_available=bool(parsed.get("hotkey_available",false))
 var serial=int(parsed.get("chat_hotkey",0))
 if serial>hotkey_serial and not bool(parsed.get("fullscreen",false)) and Save.data.chat_settings.global_hotkey:call_deferred("open_bubble")
 hotkey_serial=serial
 probe_idle=maxf(0,float(parsed.get("idle",999)));
 if previous_idle>300 and probe_idle<3:
  Save.record_event("return",{})
  var greeting=Save.Dialogue.line("greetings",Save.data)
  for event in Save.data.events.slice(-40):
   if event.kind=="game" and event.data.get("game","") in ["冰晶接球","霜星翻牌"] and "key:daily:"+event.day not in Save.deleted_memory_ids:
    greeting="回来啦。还记得我们玩过的"+str(event.data.game)+"吗？"
  pet_say(greeting)
 previous_idle=probe_idle
 probe_fullscreen=bool(parsed.get("fullscreen",false)); probe_work=parsed.get("foreground",{}) if parsed.get("foreground",{}) is Dictionary else {}
func move_held_pet(mouse: Vector2,dt: float):
 if not pet_drag or touch_brush:return
 var areas=screen_areas(); var area=pet.area_for(mouse,areas)
 if not start_drag_if_needed(mouse):return
 body.drag(Save.data,mouse-drag_previous_mouse,dt)
 var change_x=mouse.x-drag_previous_mouse.x
 if absf(change_x)>4:
  var dir=int(signf(change_x))
  if time-rough_window>2: drag_reversals=0; rough_window=time
  if drag_last_sign!=0 and drag_last_sign!=dir and absf(change_x)/maxf(dt,.001)>800: drag_reversals+=1
  drag_last_sign=dir
 pet.drag_motion(mouse-drag_previous_mouse,dt)
 drag_velocity=drag_velocity.lerp((mouse-drag_previous_mouse)/maxf(dt,.001),.35); drag_previous_mouse=mouse
 drag_tilt=lerpf(drag_tilt,clampf(-drag_velocity.x/4800,-.13,.13),1.0-exp(-dt*12))
 pet.pos=mouse-Vector2(pet_drag_offset); pet.pos.x=clampf(pet.pos.x,area.position.x-50*pet.scale_factor,area.end.x-160*pet.scale_factor); pet.pos.y=clampf(pet.pos.y,area.position.y,maxf(area.position.y,area.end.y-248*pet.scale_factor))
 get_window().position=Vector2i(pet.pos); return
func desktop_fps() -> int:
 if probe_fullscreen:return 5
 if pet_drag or (is_instance_valid(mini_game) and mini_game.visible) or (is_instance_valid(world) and world.game):return 24
 if pet.state in ["walk","follow","shelter","float"]:return 20
 if not pet.grounded or pet.state in ["jog","sprint","hurdle","circuit","flee","play"]:return 24
 if pet.state=="sleep":return 8
 return 16
func update_desktop(dt: float):
 Engine.max_fps=desktop_fps()
 if pet_drag:
  # Poll the button as well, since a release can occur outside the moving window.
  if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): release_pet_drag()
  else:
   if touch_brush:
    return
   move_held_pet(Vector2(DisplayServer.mouse_get_position()),dt)
   return
 update_probe(dt)
 var now=Time.get_unix_time_from_system()
 if probe_ok and probe_idle<60 and not probe_fullscreen:continuous_work+=dt
 elif probe_idle>300:continuous_work=0
 if continuous_work>=3600:
  continuous_work=0;pet_say("已经坐了好一会儿，方便时让眼睛和肩膀歇一下吧。")
 if float(Save.data.pet.focus_end)>0 and now>=float(Save.data.pet.focus_end):
  Save.data.pet.focus_end=0; Save.data.mood=minf(100,Save.data.mood+4); Save.diary("完成一次25分钟专注");Save.record_event("focus",{"seconds":1500}); Save.write_save(); pet_say("25分钟专注完成，伸个懒腰吧。",true,8)
 var options={"book":is_instance_valid(world) and world.objects.has("book") and world.objects.book.enabled,"quiet":Save.data.quiet or Save.data.life.mode=="quiet","focus":float(Save.data.pet.focus_end)>now,"fullscreen":probe_fullscreen,"roam":Save.data.pet.roam,"office":Save.data.pet.office,"edges":Save.data.pet.edges,"paused":interactions.visible() or probe_fullscreen or (is_instance_valid(mini_game) and mini_game.visible) or pet_menu.visible or (is_instance_valid(bubble) and bubble.visible and pet.state not in ["pet","stretch","jog","sit"]),"working":probe_ok and probe_idle<3,"work_rect":pet.rect_of(probe_work),"whole_screen":Save.data.pet.whole_screen,"icons":Save.data.pet.icons,"icon_items":desktop_icons,"emotion":Emotion.tag(Save.data.emotion),"favorite_spot":Save.Growth.preferred_place(Save.data.growth) if not Save.Growth.preferred_place(Save.data.growth).is_empty() else Save.data.pet.favorite_spot,"hour":Time.get_datetime_dict_from_system().hour}
 if is_instance_valid(bubble) and bubble.visible:
  bubble.follow(pet.pos,pet.scale_factor,pet.current_area)
  if probe_fullscreen:bubble.dismiss()
 if is_instance_valid(mini_game) and mini_game.visible:
  if probe_fullscreen:mini_game.finish();mini_game.hide()
  else:mini_game.follow(pet.pos,pet.scale_factor,pet.current_area)
 var previous_state=pet.state
 var before_move=pet.pos
 pet.tick(dt,screen_areas(),pet_platforms,Vector2(DisplayServer.mouse_get_position()),Save.data,options)
 travel_speed=minf(190,absf(pet.pos.x-before_move.x)/maxf(.001,dt*pet.scale_factor))
 if pet.state in ["float","follow"]:
  travel_speed=minf(140,before_move.distance_to(pet.pos)/maxf(.001,dt*pet.scale_factor))
 if is_instance_valid(world) and world.target=="" and pet.state!=previous_state and pet.state in ["sleep","work","read","write","computer","stretch"] and not pet.manual_sleep:
  var kind={"sleep":"bed","work":"desk","read":"book","write":"desk","computer":"computer","stretch":"mat"}[pet.state]
  if world.objects.has(kind) and world.objects[kind].enabled and Save.data.life.autonomy:world.visit(kind,pet)
 drain_pet_events()
 if is_instance_valid(world) and world.game and (Save.data.quiet or Save.data.life.mode!="free" or float(Save.data.pet.focus_end)>now):world.finish_game(false)
 if is_instance_valid(world):world.tick(dt,pet,Save.data,screen_areas(),not probe_fullscreen and mode=="desktop" and not Save.data.quiet and Save.data.life.mode=="free" and float(Save.data.pet.focus_end)<=now and not (is_instance_valid(bubble) and bubble.visible) and not (is_instance_valid(mini_game) and mini_game.visible))
 if is_instance_valid(world) and world.game:
  if not is_instance_valid(catch_hud):
   catch_hud=CatchHUD.new();catch_hud.theme=root.theme;add_child(catch_hud);catch_hud.stop_requested.connect(func():world.finish_game(false))
  if not probe_fullscreen:
   catch_hud.refresh(world.score,world.game_left,world.waiting_for_throw);catch_hud.follow(pet.pos,pet.current_area);catch_hud.show()
  else:catch_hud.hide()
 pet_reward_sparkle=maxf(0,pet_reward_sparkle-dt)
 if DisplayServer.get_name()!="headless":
  get_window().position=Vector2i(pet.pos)
  if get_window().always_on_top==probe_fullscreen: get_window().always_on_top=not probe_fullscreen
 update_pet_mask()
 pet_save_timer+=dt
 if pet_save_timer>=30: pet_save_timer=0; save_pet_position()
func update_pet_mask():
 if DisplayServer.get_name()=="headless" or drag_moved:return
 var points=view.visible_polygon()
 var speech=time<pet_speech_until and not probe_fullscreen
 if speech:points.append_array(PackedVector2Array([Vector2(3,1),Vector2(213,1),Vector2(213,40),Vector2(3,40)]))
 var hull=Geometry2D.convex_hull(points)
 var canvas=Vector2(216,252)*pet.scale_factor
 for i in range(hull.size()):
  hull[i]*=pet.scale_factor
  hull[i].x=clampf(hull[i].x,0,canvas.x);hull[i].y=clampf(hull[i].y,0,canvas.y)
 var key=str(hull)
 if key==pet_mask_key:return
 pet_mask_key=key;DisplayServer.window_set_mouse_passthrough(hull)
func start_helper():
 if OS.get_name()!="Windows" or DisplayServer.get_name()=="headless" or helper_pid>0: return
 probe_ok=false
 var path=ProjectSettings.globalize_path("user://window_probe.ps1")
 var src=FileAccess.get_file_as_string("res://scripts/window_probe.ps1")
 var f=FileAccess.open(path,FileAccess.WRITE)
 if not f: return
 f.store_string(src); f.close()
 hotkey_serial=0
 var arguments=PackedStringArray(["-NoProfile","-NonInteractive","-WindowStyle","Hidden","-ExecutionPolicy","Bypass","-File",path,"-OutputPath",ProjectSettings.globalize_path("user://desktop_windows.json"),"-ParentPid",str(OS.get_process_id())])
 if Save.data.pet.icons:arguments.append("-DesktopIcons")
 if Save.data.chat_settings.global_hotkey:arguments.append("-ChatHotkey")
 helper_pid=OS.create_process("powershell.exe",arguments,false)
func stop_helper():
 if helper_pid>0: OS.kill(helper_pid); helper_pid=-1
 pet_platforms=[]; probe_ok=false; previous_idle=-1.0;hotkey_available=false

func open_bubble():
 if is_instance_valid(world) and world.game:world.finish_game(false)
 if is_instance_valid(catch_hud):catch_hud.hide()
 interactions.hide()
 if is_instance_valid(mini_game) and mini_game.visible:mini_game.finish();mini_game.hide()
 if mode!="desktop":desktop()
 if not is_instance_valid(bubble):
  bubble=ChatBubble.new();bubble.theme=root.theme;bubble.history=Save.data.short_term.duplicate(true);bubble.auto_hide_seconds=float(Save.data.chat_settings.auto_hide);bubble.local_reply=bubble_local;bubble.context_provider=chat_context
  add_child(bubble);bubble.action_requested.connect(apply_chat_action);bubble.emotion_requested.connect(apply_chat_emotion);bubble.memory_proposed.connect(confirm_memory_candidate);bubble.turn_completed.connect(save_chat_turn)
 bubble.auto_hide_seconds=float(Save.data.chat_settings.auto_hide)
 if pet.state=="sleep":pet.wake()
 else:pet.change("look",8)
 bubble.follow(pet.pos,pet.scale_factor,pet.current_area);bubble.show();bubble.grab_focus();bubble.input.grab_focus()
func bubble_local(message: String) -> String:
 unanswered=0
 if message in ["先别打扰我","先别说话","安静一会儿"]:
  snooze_until=Time.get_unix_time_from_system()+3600
  return "好，接下来一小时我自己玩。"
 if message in ["我喜欢什么颜色","我喜欢什么颜色？","我最喜欢什么颜色"]:
  for item in Memory.retrieve(Save.data.memories,"喜欢的颜色",8):
   if item.type=="fact" and item.content.begins_with("我最喜欢的颜色是"):return "你之前告诉我，最喜欢的颜色是"+item.content.trim_prefix("我最喜欢的颜色是")
 if message.begins_with("记住：") or message.begins_with("记住:"):
  var proposal=Memory.propose_fact(Save.data.memories,message.substr(3))
  Save.write_save()
  if proposal.status=="full":return "记忆已满，请先清理记忆或取消置顶。"
  if proposal.status=="conflict":call_deferred("resolve_memory_conflict",proposal.id);return "这条信息和以前记住的有变化。请你决定更新还是保留。"
  return "记下了。你可以在回忆面板中查看、编辑或删除。" if proposal.id!="" else "想让我记住什么？"
 if message.begins_with("学习笔记："):
  var note=message.trim_prefix("学习笔记：").strip_edges()
  if note.is_empty() or note.length()>300 or Memory.sensitive_text(note):return "请只摘录不含敏感信息的要点，最多 300 字。"
  var note_id=Memory.remember(Save.data.memories,note,"reflection","user_excerpt")
  if note_id=="":return "没有空位保存这条笔记。"
  for item in Save.data.memories:
   if item.id==note_id and item.source=="user_excerpt":item.tags=["摘录","未核验"];item.inferred=true
  if not Save.write_save():return "笔记暂时没能写入磁盘。"
  return "这条摘录会标记为未核验，能在回忆里查看和删除。"
 var plan=Continuity.plan_reply(Save.data.memories,message)
 if plan!="":
  if message.begins_with("完成约定") or message.begins_with("取消约定"):clear_chat_session()
  if not Save.write_save():return "这次变更还没有写入磁盘，请检查存储空间。"
  return plan
 var target=Continuity.target_day(message,Time.get_date_string_from_system())
 if target!="" and ("做了什么" in message or "做了啥" in message or "玩了什么" in message or "日记" in message):
  if "key:daily:"+target in Save.deleted_memory_ids:return "这天的活动记录已经按你的要求忘记了。"
  return Continuity.diary(Save.events_for_day(target),target)
 return basic_reply(message)
func chat_context(message: String) -> Dictionary:
 var memories=Memory.retrieve(Save.data.memories,message,2 if Save.data.chat_settings.economy else 5)
 recall_count=memories.size()
 var relevant=[]
 for entry in memories:relevant.append({"type":entry.type,"content":str(entry.content).left(400),"source":entry.source,"inferred":entry.get("inferred",false)})
 var today=Time.get_date_string_from_system()
 var target=Continuity.target_day(message,today)
 if target=="" and ("上次" in message or "接着" in message):target=Continuity.relative_day(today,1)
 var past=""
 if target!="" and target!=today and "key:daily:"+target not in Save.deleted_memory_ids:
  past=Continuity.diary(Save.events_for_day(target),target).left(300)
 var plans=[]
 var ask_plan=["约定","约好","说好","接着","计划","待办","做完","上次提"].any(func(word):return word in message)
 if ask_plan:
  var open=Continuity.open_plans(Save.data.memories)
  var weekdays=["周一","周二","周三","周四","周五","周六","周日"]
  for weekday in weekdays:
   if weekday in message:open=open.filter(func(item):return weekday in item.content);break
  for plan in open.slice(0,3):plans.append(str(plan.content).left(100))
 return {"past":past,"open_plans":plans,"habits":Continuity.interests(Save.data.memories),"thirst_reserve":Save.data.life.thirst,"outfit":Catalog.name_of(Save.data.wear.outfit),"intent":pet.utility.reason,"emotion_reason":Save.data.emotion.reason,"economy":Save.data.chat_settings.economy,"traits":Save.data.growth.traits,"time":Time.get_datetime_string_from_system(),"mood":Emotion.label(Save.data.emotion),"energy":Save.data.energy,"hunger":Save.data.hunger,"fatigue":Save.data.pet.fatigue,"body_weight":Save.data.pet.body_weight,"wear":Save.data.wear,"behavior":pet.state_label(),"today":Save.Events.summary(Save.events_for_day(today),today).left(360) if "key:daily:"+Time.get_date_string_from_system() not in Save.deleted_memory_ids else "该日活动已删除","recent_events":Save.data.pet_diary.slice(-2).map(func(line):return str(line).left(120)),"memories":relevant}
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
  "toy_finished":Save.record_event("toy",{"toy":world.last_toy});Save.Life.touch(Save.data,"play");Save.data.mood=minf(100,float(Save.data.mood)+3);pet_say("这个小玩具还挺有意思的。")
  "game_cancelled":
   if is_instance_valid(catch_hud):catch_hud.hide()
   if pet.state=="float":pet.change("idle",2)
  "game_finished":
   Save.record_event("game",{"game":"冰晶接球","score":world.score});Save.diary(text);pet_say(text,true,8);pet.change("greet",3);pet_reward_sparkle=2;Save.write_save()
   if is_instance_valid(catch_hud):catch_hud.end_result(world.score)
  "prop_used":
   Save.diary("使用了生活道具："+text)
   if text=="water":Save.record_event("drink",{})
   if text in ["bed","nest","sofa"]:Save.record_event("rest_spot",{"x":pet.pos.x,"y":pet.pos.y})

func world_page():
 interactions.world()
func food_page():
 interactions.food()
func open_mini_game(kind: String):
 if kind!="memory":return
 interactions.hide()
 if is_instance_valid(bubble):bubble.dismiss()
 if is_instance_valid(world) and world.game:world.finish_game(false)
 if is_instance_valid(catch_hud):catch_hud.hide()
 if pet.state in ["sleep","dizzy","winded"] or Save.data.energy<25:pet_say("先休息一会儿，待会再玩吧。",true);return
 if is_instance_valid(mini_game):mini_game.queue_free()
 mini_game=MiniGame.new();mini_game.kind=kind;mini_game.theme=root.theme;add_child(mini_game)
 mini_game.follow(pet.pos,pet.scale_factor,pet.current_area)
 mini_game.character_reaction.connect(func(next):pet.change(next,2);pet_reward_sparkle=1.2 if next=="greet" else 0)
 mini_game.finished.connect(func(game_kind,score):
  Save.record_event("game",{"game":game_kind,"score":score})
  Save.diary("一起玩了"+{"memory":"霜星翻牌"}.get(game_kind,game_kind)+"，得分 %d"%score)
  Save.Life.touch(Save.data,"play");Emotion.react(Save.data.emotion,"play");Save.write_save();pet.change("greet",3)
 )
 pet.change("look",60);mini_game.show();mini_game.grab_focus()

func apply_chat_emotion(emotion: String):
 if emotion=="joy":Save.data.emotion.joy=minf(100,float(Save.data.emotion.joy)+5)
 elif emotion=="comfort":Save.data.emotion.comfort=minf(100,float(Save.data.emotion.comfort)+3)
func confirm_memory_candidate(text: String):
 if Memory.candidate_allowed(text):interactions.candidate(text)
func set_life_mode(next: String):
 var previous=str(Save.data.life.mode);Save.data.life.mode=next
 if next=="sleep":pet.sleep_now(true)
 elif previous=="sleep" and pet.state=="sleep":pet.wake()
 Save.write_save()

func track_activity(dt: float):
 if probe_fullscreen or pet_menu.visible:return
 var action="toy_chase" if is_instance_valid(world) and world.target!="" else pet.state
 if action!=activity_state:flush_activity();activity_state=action
 activity_seconds+=dt
func flush_activity():
 if activity_state!="" and activity_seconds>=1:Save.record_event("activity",{"action":activity_state,"seconds":activity_seconds})
 activity_seconds=0
func save_chat_turn(message: String,reply: String):
 if message.begins_with("学习笔记：") or message.begins_with("约定：") or message.begins_with("约定:") or message.begins_with("取消约定") or message.begins_with("完成约定") or message in ["我的约定","还有什么约定","还有什么约定？"] or Memory.sensitive_text(message) or Memory.sensitive_text(reply) or message.begins_with("记住:") or message.begins_with("记住："):
  if is_instance_valid(bubble):bubble.history=Save.data.short_term.duplicate(true)
  Save.write_save();return
 if not Save.data.chat_settings.keep_turns:
  Save.record_event("chat",{});Save.write_save();return
 Save.data.short_term.append({"role":"user","content":message.substr(0,4000)})
 Save.data.short_term.append({"role":"assistant","content":reply.substr(0,4000)});Save.data.short_term=Save.data.short_term.slice(-12)
 Save.record_event("chat",{});Save.write_save()
func resolve_memory_conflict(id: String):
 interactions.conflict(id)
func in_quiet_hours(hour: int) -> bool:
 var start=int(Save.data.chat_settings.quiet_start);var end=int(Save.data.chat_settings.quiet_end)
 if start==end:return false
 return hour>=start or hour<end if start>end else hour>=start and hour<end

func growth_page():
 interactions.growth()
func memory_evidence(entry: Dictionary):
 interactions.evidence(entry)
func invite_exercise(kind: String) -> bool:
 if exercise.start(kind,Save.data,pet):pet_say("先热身，再慢慢开始。",true);return true
 pet_say("先休息或喝点水，状态好了再一起活动。",true);return false
func exercise_page():
 interactions.exercise()
