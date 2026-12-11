extends Node
const Game=preload("res://scripts/mini_game.gd")
var total=0
var failures=0
func check(value: bool,message: String):
 total+=1
 if value:print("PASS "+message)
 else:failures+=1;push_error("FAIL "+message)
func _ready():call_deferred("run")
func run():
 var game=Game.new();add_child(game)
 check(game.buttons.size()==6 and game.locked,"翻牌以六张桌面动画星片和预览阶段开始")
 game.choose(0);check(game.opened.is_empty(),"预览期间不会提前接受翻牌")
 await get_tree().create_timer(2.2).timeout
 check(game.playing and not game.locked,"预览动画结束后才开始计时交互")
 var index=0;game.choose(index)
 await get_tree().create_timer(.07).timeout
 check(game.buttons[index].flip_scale<.9 and game.buttons[index].flip_scale>.01,"点击后有实际翻面动画而非立即换文字")
 await get_tree().create_timer(.25).timeout
 check(game.buttons[index].face_up,"翻面后图案实际可见")
 var partner=-1
 for i in range(1,game.cards.size()):
  if game.cards[i]==game.cards[0]:partner=i;break
 game.choose(partner);await get_tree().create_timer(.4).timeout
 check(game.score==1 and game.matched.has(0) and game.particles.size()>0,"配对点亮卡片并产生粒子反馈")
 for value in range(3):
  var indices=[]
  for i in range(game.cards.size()):
   if game.cards[i]==value and i not in game.matched:indices.append(i)
  if indices.size()!=2:continue
  game.choose(indices[0]);game.choose(indices[1]);await get_tree().create_timer(.4).timeout
 check(game.ended and game.score==3,"三对配对后有完整结算")
 game.start();check(not game.ended and game.score==0 and game.locked,"重开会清理旧结果并重新播放预览")
 game.finish();game.choose(0);check(game.opened.is_empty(),"退出后不再接收游戏输入")
 game.queue_free()
 print("GAME_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
