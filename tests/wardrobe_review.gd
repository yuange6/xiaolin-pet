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
 var outfits=[""]+Catalog.all_items().map(func(item):return item.id)
 var states=["idle","walk","sprint","jumping","sit","sleep","drag","jog","follow","float","shelter","flee","hurdle","circuit","hover","read","work","write","computer","slack","caught","drink","wash","lie","yawn","wake","roll","sleepy","rope","aerobic","winded","dizzy","sulk","sad_rest","feed","pet","soothe","groom","ear","stretch","look","think","talk","tail","play","paw","catch_ball","greet","icon_watch"]
 board.size=Vector2i(216*7,252*2)
 var actors=[]
 var errors=0
 var samples=0
 var grid=Image.create(108*7,126*14,false,Image.FORMAT_RGBA8)
 for i in outfits.size():
  var v=View.new()
  v.frames=frames;v.appearance.outfit=outfits[i]
  v.position=Vector2(i%7*216,int(i/7)*252)
  board.add_child(v);v.set_process(false);actors.append(v)
 for j in states.size():
  var action=states[j]
  for sample in 3:
   for v in actors:
    v.pet_state=action;v.dragging=action=="drag";v.face=1
    v.travel_speed=68 if action=="walk" else 162
    v.grounded=not (action=="jumping" and sample==1)
    v.landing=.16 if action=="jumping" and sample==2 else 0
    v.until_jump=.14 if action=="jumping" and sample==0 else 1.0
    for step in (1 if sample==0 else 10 if sample==1 else 24):v._process(.05)
   await RenderingServer.frame_post_draw
   var img=board.get_texture().get_image()
   if sample==1 or (sample==2 and j<7):img.save_png("user://all-%s-%d.png"%[action,sample])
   for i in outfits.size():
    var tile=img.get_region(Rect2i(i%7*216,int(i/7)*252,216,252))
    var r=tile.get_used_rect()
    samples+=1
    if r.size.y<60 or r.position.x==0 or r.position.y==0 or r.end.x>=216 or r.end.y>=252:
     errors+=1
     if errors<30:print("BOUNDS ",outfits[i]," ",action," ",sample," ",r)
    if j<7 and sample==(2 if action=="sleep" else 1):
     tile.resize(108,126,Image.INTERPOLATE_BILINEAR)
     grid.blit_rect(tile,Rect2i(0,0,108,126),Vector2i(j*108,i*126))
 grid.save_png("user://wardrobe.png")
 print("REVIEW ",samples," samples ",errors," errors")
 get_tree().quit(int(errors>0))

