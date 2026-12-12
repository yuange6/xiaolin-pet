extends Node
var total=0
var failures=0
func check(ok: bool,message: String):
 total+=1
 if not ok:failures+=1;push_error(message)
func find_button(node: Node,text: String):
 if node is Button and node.text==text:return node
 for child in node.get_children():
  var found=find_button(child,text)
  if found!=null:return found
 return null
func _ready():call_deferred("run")
func run():
 var old=Save.data.duplicate(true);Save.data=Save.fresh()
 var app=load("res://main.tscn").instantiate();add_child(app);await get_tree().process_frame;app.stop_helper()
 var body_id=app.view.get_instance_id();var original_size=app.get_window().size
 var work_entry=false
 for i in range(app.pet_menu.item_count):
  if app.pet_menu.get_item_text(i).contains("工作"):work_entry=true
 check(not work_entry and app.pet_menu.item_count<=16,"右键入口简短且没有工作助手")
 app.pet_action(15)
 var control=app.interactions.panel.box.get_children().filter(func(c):return c is HSlider)[0]
 for percent in [50,85,125,175,200,100]:
  control.value=percent
  check(is_equal_approx(app.pet.scale_factor,percent*.01) and is_equal_approx(Save.sanitize(Save.data).pet.scale,percent*.01),"缩放保存 "+str(percent))
 app.interactions.hide()
 for pair in [["walk",20],["jog",24],["sprint",24],["idle",16],["sleep",8]]:
  app.pet.grounded=true;app.pet.state=pair[0];check(app.desktop_fps()==pair[1],"帧率 "+pair[0])
 app.pet.change("idle",2)
 for id in [0,20,21,22,31,32,34]:
  app.pet_action(id);await get_tree().process_frame
  check(app.mode=="desktop" and app.view.visible and not app.root.visible and app.get_window().size==original_size,"入口 %d 保留原桌宠和窗口尺寸"%id)
  check(app.interactions.visible() and app.interactions.panel.size.x<=340 and app.interactions.panel.size.y<=430,"入口 %d 仅展开贴身轻面板"%id)
 app.open_bubble();await get_tree().process_frame
 check(app.view.visible and app.bubble.visible and not app.interactions.visible() and app.bubble.size.x<=340,"聊天在本体附近且收起选择面板")
 app.bubble.dismiss();Save.data.hunger=50;Save.data.food=8;app.food_page();await get_tree().process_frame
 var food_button=find_button(app.interactions.panel,Save.Life.settings().foods.fruit.name)
 check(food_button!=null,"食物选择器可直接操作")
 if food_button!=null:food_button.pressed.emit()
 check(app.pet.state=="feed" and Save.data.food==7 and not app.interactions.visible(),"选择食物后原桌宠实际进食并收起面板")
 app.wardrobe();await get_tree().process_frame
 var gift=find_button(app.interactions.panel,"领取薄荷茶裙")
 if gift!=null:gift.pressed.emit()
 check(Save.data.wear.outfit=="mint" and "mint" in Save.data.owned,"领取新装并立即穿上")
 Save.data.owned.append("spring");app.wardrobe();await get_tree().process_frame
 app.interactions.wear("spring")
 check(Save.data.wear.outfit=="spring" and app.view.get_instance_id()==body_id and not app.interactions.visible(),"换装作用于同一本体，没有角色替身")
 Save.data.energy=90;Save.data.pet.fatigue=0;Save.data.life.thirst=90;app.pet.change("idle",3);app.exercise_page();await get_tree().process_frame
 var exercise_button=find_button(app.interactions.panel,app.Exercise.NAMES.walk)
 if exercise_button!=null:exercise_button.pressed.emit()
 check(app.exercise.active and app.pet.state=="stretch" and not app.interactions.visible(),"邀请运动直接从本体热身开始")
 app.exercise.stop(app.pet);app.pet.change("idle",3);app.open_mini_game("memory");await get_tree().create_timer(2.2).timeout
 print("ATTACHED_GAME_GEOMETRY ",app.mini_game.size," transparent=",app.mini_game.transparent," borderless=",app.mini_game.borderless," visible=",app.mini_game.visible)
 var native_style=DisplayServer.get_name()=="headless" or (app.mini_game.transparent and app.mini_game.borderless)
 check(app.view.visible and app.mini_game.visible and native_style and app.mini_game.size.x<=280,"翻牌是桌面卡片，没有独立大场景")
 var duplicated=false
 for child in app.mini_game.get_children():
  if child is PetView:duplicated=true
 check(not duplicated,"小游戏中没有另一个小凛")
 var partner=-1
 for i in range(1,app.mini_game.cards.size()):
  if app.mini_game.cards[i]==app.mini_game.cards[0]:partner=i;break
 app.mini_game.choose(0);app.mini_game.choose(partner);await get_tree().create_timer(.4).timeout
 check(app.mini_game.score==1 and app.pet.state=="greet" and app.view.get_instance_id()==body_id,"配对成功由原桌宠实际回应")
 app.mini_game.finish();app.mini_game.hide();app.interactions.growth();await get_tree().process_frame
 check(app.mode=="desktop" and app.view.visible and app.interactions.panel.page=="growth","成长管理也不离开本体")
 app.interactions.hide()
 for action in ["stop","chat","cards","quiet"]:
  Save.data.energy=90;Save.data.pet.fatigue=0;app.pet.change("idle",5);app.pet_action(33)
  await get_tree().create_timer(.25).timeout
  check(app.world.game and app.world.objects.ball.visible,"开始接球 "+action)
  match action:
   "stop":app.catch_hud.stop_requested.emit()
   "chat":app.open_bubble();app.bubble.dismiss()
   "cards":app.open_mini_game("memory");app.mini_game.finish();app.mini_game.hide()
   "quiet":app.set_life_mode("quiet")
  await get_tree().create_timer(.2).timeout
  app.set_life_mode("free")
  await get_tree().create_timer(.2).timeout
  check(not app.world.game and not app.world.objects.ball.visible and not app.world.objects.ball.enabled and not app.catch_hud.visible,"中止后球和计分均不重现 "+action)
 app.interactions.preferences();await get_tree().process_frame
 check(app.interactions.panel.page=="usage","用量与偏好面板")
 app.interactions.diagnostics();await get_tree().process_frame
 check(app.interactions.panel.page=="diagnostics","调试快照")
 app.open_bubble();Save.data.chat_settings.local_only=true
 var requests=Save.data.usage.requests
 app.bubble.input.text="讲个故事";app.bubble.send()
 check(not app.bubble.busy and Save.data.usage.requests==requests and app.bubble.input.text=="讲个故事","仅本地模式不发请求")
 app.bubble.input.text="记住：我最喜欢的颜色是浅绿";app.bubble.send()
 check(app.bubble_local("我喜欢什么颜色").contains("浅绿"),"明确的颜色偏好可本地回忆")
 app.stop_helper();app.queue_free();Save.data=old;Save.write_save()
 print("PET_INTERACTION_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
