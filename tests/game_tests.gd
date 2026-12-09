extends Node
const Game=preload("res://scripts/mini_game.gd")
var total=0
var failures=0
func check(value: bool,text: String):
 total+=1
 if value:print("PASS "+text)
 else:failures+=1;push_error("FAIL "+text)
func _ready():call_deferred("run")
func run():
 var game=Game.new();game.kind="memory";add_child(game)
 check(game.buttons.size()==12,"翻牌初始化六对图案")
 for value in range(6):
  var indices=[]
  for i in range(game.cards.size()):
   if game.cards[i]==value:indices.append(i)
  game.choose(indices[0]);game.choose(indices[1])
 check(game.ended and game.score==6,"翻牌全部配对后结束")
 game.start();check(not game.ended and game.score==0,"小游戏可完整重开")
 game.finish();game.choose(0);check(game.opened.is_empty(),"结束后不再接受游戏输入")
 game.queue_free()
 game=Game.new();game.kind="reaction";add_child(game);game.choose(game.target)
 check(game.score==1,"反应挑战命中实际目标计分")
 game._process(61);check(game.ended,"反应挑战倒计时结束")
 game.queue_free()
 game=Game.new();game.kind="rps";add_child(game)
 for i in range(5):game.choose(i%3)
 check(game.ended and game.turns==5,"猜拳五局完整结算")
 game.queue_free()
 print("GAME_RESULT %d/%d"%[total-failures,total]);get_tree().quit(1 if failures else 0)
