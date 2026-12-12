extends Node2D
const View=preload("res://scripts/pet_view.gd")
const Catalog=preload("res://scripts/catalog.gd")
const COUNTS=[6,8,8,4,5,8,6,6,6,8,8]

func _ready():
 var weight_mode="--weight" in OS.get_cmdline_user_args()
 var frames=[]
 for row in range(COUNTS.size()):
  var items=[]
  for i in range(COUNTS[row]): items.append(load("res://assets/character/%d_%d.png"%[row,i]))
  frames.append(items)
 var board=SubViewport.new()
 board.size=Vector2i(216*5,252*6)
 board.transparent_bg=true
 board.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(board)
 board.size=Vector2i(216,252)
 var actor=View.new()
 actor.frames=frames;actor.pet_state="read";board.add_child(actor);actor.set_process(false)
 actor.animation.blend=1
 for i in range(6):
  actor.state_clock=5.08+i*.15
  actor.queue_redraw()
  await RenderingServer.frame_post_draw
  var img=board.get_texture().get_image()
  print("PAGE ",i," ",img.get_used_rect())
  img.save_png("user://page%d.png"%i)
 get_tree().quit()
