extends Node
const World=preload("res://scripts/desktop_world.gd")
const Brain=preload("res://scripts/pet_brain.gd")
const Body=preload("res://scripts/body.gd")
var total=0
var failures=0
func check(value: bool,text: String):
 total+=1
 if value:print("PASS "+text)
 else:failures+=1;push_error("FAIL "+text)
func _ready():call_deferred("run")
func run():
 var world=World.new();add_child(world);world.restore({},Theme.new())
 var areas=[Rect2(0,0,1280,720)];var brain=Brain.new();brain.reset_position(areas);var stats=Save.fresh();var body=Body.new()
 for kind in World.TOYS+World.PROPS:world.summon(kind,Vector2(600,600),Theme.new())
 check(world.objects.size()==19,"8种玩具与11种功能道具可召唤")
 world.hide_all();world.save_positions();check(world.save_state.is_empty(),"收起道具不在重启后自动恢复")
 world.summon("water",Vector2(600,600),Theme.new());world.save_positions()
 check(world.save_state.has("water"),"道具位置保存")
 world.set_display(false);world.tick(.1,brain,stats,areas,true)
 check(world.objects.water.visible,"退出设置后恢复已放置道具")
 world.use_prop("water",brain,stats);check(stats.life.thirst==100 and brain.state=="drink","水碗恢复饮水需求并播放动作")
 world.use_prop("bed",brain,stats);check(brain.state=="sleep","小床触发真实睡眠")
 brain.wake();world.use_prop("desk",brain,stats);check(brain.state=="write","书桌触发实际写字状态")
 world.hide_all();world.summon("ball",Vector2(600,600),Theme.new());brain.reset_position(areas)
 for i in range(1800):
  brain.tick(1.0/30,areas,[],Vector2(-1000,-1000),stats,{"whole_screen":false,"icons":false})
  world.tick(1.0/30,brain,stats,areas,true);body.tick(stats,1.0/30,brain.state)
 check(world.score>0,"玩具追逐、拾取、带回完整循环")
 stats=Save.fresh();brain.reset_position(areas);world.start_game()
 for i in range(300):
  brain.tick(1.0/30,areas,[],Vector2(-1000,-1000),stats,{"whole_screen":false,"icons":false});world.tick(1.0/30,brain,stats,areas,true)
 check(world.score==0 and world.waiting_for_throw and world.target=="","接球挑战等待用户抛球，不会自动刷分")
 world.objects.ball.velocity=Vector2(220,-160);world.objects.ball.moved.emit()
 check(not world.waiting_for_throw,"实际抛球事件启动追逐")
 for i in range(1500):
  brain.tick(1.0/30,areas,[],Vector2(-1000,-1000),stats,{"whole_screen":false,"icons":false});world.tick(1.0/30,brain,stats,areas,true)
 check(world.score==1 and world.waiting_for_throw,"接回后等待下一次真实输入")
 world.finish_game()
 world.start_game();world.game_left=.01;world.tick(.1,brain,stats,areas,true)
 check(not world.game,"接球挑战超时结束")
 world.start_game();world.finish_game();check(not world.game and world.target=="","接球挑战可中途退出")
 world.tick(.1,brain,stats,areas,false);check(not world.objects.ball.visible,"全屏或安静状态隐藏桌面道具")
 world.summon("water",Vector2(420,430),Theme.new())
 world.summon("ball",Vector2(400,400),Theme.new());world.start_game()
 var ball=world.objects.ball
 ball.dragging=true;ball.velocity=Vector2(100,100);world.returning=true;world.target="ball"
 world.finish_game();world.set_display(true)
 check(not ball.visible and not ball.enabled and not ball.dragging and ball.velocity==Vector2.ZERO,"退出后收球且解除拖拽和惯性")
 check(world.objects.water.visible and not world.returning and world.target=="","其他道具保留且停止追逐")
 world.start_game();world.game_left=.01;world.tick(.1,brain,stats,areas,true)
 check(not ball.enabled and not ball.visible,"超时自动收球")
 world.start_game();world.hide_all()
 check(not world.game and not ball.enabled,"一键收起同步取消游戏")
 world.start_game();stats.energy=20;world.tick(.1,brain,stats,areas,true)
 check(not world.game and not ball.enabled,"体力不足时停止等球")
 stats.energy=90;world.start_game();ball.removed.emit()
 check(not world.game and not ball.enabled,"手动移除立即清场")
 world.start_game();world.rounds=4;world.target="ball";world.returning=true;world.return_origin=brain.pos
 brain.change("idle",3);stats.pet.fatigue=0;world.tick(.1,brain,stats,areas,true)
 check(not world.game and not ball.enabled and world.rounds==5,"第五次接回后自动收球")
 world.summon("water",Vector2(150,150),Theme.new())
 for kind in World.TOYS:
  world.summon(kind,Vector2(400,400),Theme.new())
  world.idle_seconds[kind]=119.99
 world.tick(.1,brain,stats,areas,true)
 for kind in World.TOYS:check(not world.objects[kind].enabled and not world.objects[kind].visible,"空闲自动收起 "+kind)
 check(world.objects.water.enabled and world.objects.water.visible,"保留水碗")
 world.queue_free()
 print("WORLD_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
