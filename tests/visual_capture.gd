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
 for i in range(Catalog.all_items().size()):
  for mood in range(2):
   var actor=View.new()
   actor.frames=frames
   actor.appearance={"outfit":Catalog.all_items()[i].id,"head":"","neck":"","brooch":""}
   actor.body_variant="fed" if mood==0 else "hungry"
   actor.body_weight=80 if mood==0 else 20
   actor.pet_state="idle"
   actor.emotion="comfort" if weight_mode else "anger" if mood==0 else "sadness"
   actor.position=Vector2((i%5)*216,(i/5*2+mood)*252)
   board.add_child(actor)
 await get_tree().process_frame
 await get_tree().process_frame
 await RenderingServer.frame_post_draw
 var path="user://visual-weight.png" if weight_mode else "user://visual-emotion.png"
 var result=board.get_texture().get_image().save_png(path)
 print("VISUAL_CAPTURE "+ProjectSettings.globalize_path(path)+" result="+str(result))
 get_tree().quit(0 if result==OK else 1)
