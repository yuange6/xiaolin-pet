class_name PetMiniGame
extends Window
signal finished(kind: String,score: int)
var kind="memory"
var panel: VBoxContainer
var board: GridContainer
var status: Label
var cards: Array=[]
var opened: Array=[]
var matched: Array=[]
var buttons: Array=[]
var turns=0
var score=0
var locked=false
var left=60.0
var target=0
var generation=0
var ended=false
var rng=RandomNumberGenerator.new()
func _ready():
 rng.randomize();title="和小凛玩一会儿";size=Vector2i(420,390);unresizable=true;always_on_top=true;transient=false
 panel=VBoxContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(panel)
 status=Label.new();panel.add_child(status)
 board=GridContainer.new();board.columns=3;panel.add_child(board)
 var row=HBoxContainer.new();panel.add_child(row)
 var restart=Button.new();restart.text="重新开始";restart.pressed.connect(start);row.add_child(restart)
 var exit=Button.new();exit.text="结束并退出";exit.pressed.connect(func():finish();hide());row.add_child(exit)
 close_requested.connect(func():finish();hide())
 start()
func start():
 generation+=1
 ended=false;locked=false;left=60;score=0;turns=0;opened.clear();matched.clear();buttons.clear()
 for node in board.get_children():board.remove_child(node);node.queue_free()
 cards=[0,1,2,3,4,5,0,1,2,3,4,5];cards.shuffle()
 board.columns=4 if kind=="memory" else 3
 for i in range(12 if kind=="memory" else 9 if kind=="reaction" else 3):
  var b=GameCard.new();b.custom_minimum_size=Vector2(95,85);b.value=-1;board.add_child(b);buttons.append(b)
  b.pressed.connect(func():choose(i))
  if kind=="rps":b.value=i
 target=rng.randi_range(0,8)
 if kind=="reaction":buttons[target].value=5
 update_status()
func choose(index: int):
 if ended or locked:return
 match kind:
  "memory":
   if index in matched or index in opened:return
   opened.append(index);buttons[index].value=cards[index];buttons[index].queue_redraw()
   if opened.size()==2:
    turns+=1
    if cards[opened[0]]==cards[opened[1]]:
     matched.append_array(opened);opened.clear();score+=1
     if score==6:finish()
    else:
     locked=true;var expected=generation
     await get_tree().create_timer(.7).timeout
     if not is_instance_valid(self) or ended or generation!=expected:return
     for i in opened:buttons[i].value=-1;buttons[i].queue_redraw()
     opened.clear();locked=false
  "reaction":
   if index==target:
    score+=1;buttons[target].value=-1;buttons[target].queue_redraw()
    target=(target+rng.randi_range(1,8))%9;buttons[target].value=5;buttons[target].queue_redraw()
  "rps":
   var pet=rng.randi_range(0,2);turns+=1
   var win=(index-pet+3)%3==1
   if win:score+=1
   status.text="小凛出了"+["石头","布","剪刀"][pet]+"，"+("平局" if index==pet else "你赢了" if win else "这次小凛赢啦")+" · %d / 5 局"%turns
   if turns>=5:finish()
 if kind!="rps":update_status()
func update_status():
 if ended:return
 status.text=("翻开相同的图案 · %d / 6 对 · %d 次"%[score,turns] if kind=="memory" else "点击发光的星星 · 得分 %d"%score if kind=="reaction" else "选择石头、布或剪刀 · 共五局")+" · 剩余 %d 秒"%int(left)
func _process(dt):
 if ended or not visible:return
 left-=dt
 if left<=0:finish()
 elif kind!="rps":update_status()
func finish():
 if ended:return
 ended=true;locked=false;status.text="结束啦 · 得分 %d · 可以再玩一次，也可以休息。"%score
 finished.emit(kind,score)
class GameCard extends Button:
 var value=-1
 func _draw():
  var c=size*.5;var blue=Color("9cdcef");var white=Color("e4f6fc")
  match value:
   -1:draw_arc(c,13,0,TAU,24,blue,2);draw_circle(c,4,white)
   0:draw_circle(c,20,blue)
   1:draw_rect(Rect2(c-Vector2(17,20),Vector2(34,40)),blue)
   2:draw_line(c+Vector2(-16,-18),c+Vector2(17,18),white,5);draw_line(c+Vector2(17,-18),c+Vector2(-16,18),white,5)
   3:draw_colored_polygon(PackedVector2Array([c+Vector2(0,-22),c+Vector2(23,18),c+Vector2(-23,18)]),blue)
   4:draw_arc(c,22,.2,5.5,28,blue,5)
   5:
    var points=PackedVector2Array()
    for i in range(10):points.append(c+Vector2(cos(i*PI/5-PI/2),sin(i*PI/5-PI/2))*(24 if i%2==0 else 11))
    draw_colored_polygon(points,Color("f3dc9e"))
