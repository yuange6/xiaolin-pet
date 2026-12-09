class_name PetView
extends Node2D
const Catalog=preload("res://scripts/catalog.gd")
var frames: Array=[]
var appearance={"outfit":"","head":"","neck":"","brooch":""}
var pose=Vector2i(0,0)
var pet_state="idle"
var face=1
var emotion="comfort"
var dragging=false
var tilt=0.0
var landing=0.0
var sparkle=0.0
var elapsed=0.0
var dizziness=0.0
var sheets={}
var regions={}
var accessory_sheets={}
var body_variant="normal"
# Positions are in the 216 x 248 pet canvas, before drag rotation.  The outfit
# sheets use a different pose for each row, so one fixed head point cannot fit.
const POSE_ANCHORS={
 "front":{"head":Vector2(108,108),"neck":Vector2(108,151),"brooch":Vector2(108,169)},
 "happy":{"head":Vector2(108,108),"neck":Vector2(108,151),"brooch":Vector2(108,169)},
 "sit":{"head":Vector2(108,122),"neck":Vector2(108,161),"brooch":Vector2(108,177)},
 "sleep":{"head":Vector2(128,157),"neck":Vector2(112,181),"brooch":Vector2(105,191)},
 "run":{"head":Vector2(91,108),"neck":Vector2(86,150),"brooch":Vector2(81,166)}
}
func accessory_pose(outfit_index: int, running: bool) -> String:
 if running: return "run"
 if outfit_index==3 or pet_state=="sleep": return "sleep"
 if outfit_index==2 or pet_state in ["hover","sit","work","slack","drink","icon_watch","dizzy","winded"]: return "sit"
 if outfit_index==1: return "happy"
 return "front"
func accessory_anchor(slot: String, kind: String, running: bool) -> Vector2:
 var point: Vector2=POSE_ANCHORS[kind][slot]
 if running and face<0: point.x=216-point.x
 return point
func atlas(texture: Texture2D,cell: Rect2,key: String) -> AtlasTexture:
 if regions.has(key): return regions[key]
 var image=texture.get_image().get_region(Rect2i(cell))
 # Scan alpha bounds directly. Polygon tracing can become extremely slow on
 # detailed generated sprites with small disconnected translucent pixels.
 var bitmap=BitMap.new();bitmap.create_from_image_alpha(image,.5)
 var left=image.get_width();var top=image.get_height();var right=-1;var bottom=-1
 for y in range(image.get_height()):
  for x in range(image.get_width()):
   if bitmap.get_bit(x,y):
    left=mini(left,x);top=mini(top,y);right=maxi(right,x);bottom=maxi(bottom,y)
 var bounds=Rect2(Vector2.ZERO,cell.size) if right<left else Rect2(left,top,right-left+1,bottom-top+1).grow(3).intersection(Rect2(Vector2.ZERO,cell.size))
 var result=AtlasTexture.new(); result.atlas=texture; result.region=Rect2(cell.position+bounds.position,bounds.size)
 regions[key]=result; return result
func outfit_frame(id: String,index: int) -> AtlasTexture:
 var key=id if body_variant=="normal" else id+"_"+body_variant
 var path="res://assets/"+id+".png" if body_variant=="normal" else "res://assets/body_variants/"+key+".png"
 if not ResourceLoader.exists(path): key=id;path="res://assets/"+id+".png"
 if not sheets.has(key): sheets[key]=load(path)
 return atlas(sheets[key],Rect2((index%4)*384,(index/4 as int)*512,384,512),key+str(index))
func extra_frame(id: String,index: int) -> AtlasTexture:
 var key=id+"_extra"
 if not sheets.has(key): sheets[key]=load("res://assets/extra_actions/"+key+".png")
 return atlas(sheets[key],Rect2((index%4)*384,(index/4 as int)*512,384,512),key+str(index))
func accessory(id: String) -> AtlasTexture:
 var entry=Catalog.item(id); var sheet_name=str(entry.get("sheet","accessories"))
 if not accessory_sheets.has(sheet_name): accessory_sheets[sheet_name]=load("res://assets/"+sheet_name+".png")
 var n=int(entry.get("index",0)); var h=1024.0/3.0
 return atlas(accessory_sheets[sheet_name],Rect2((n%4)*384,(n/4 as int)*h,384,h),id)
func portrait_texture(id: String) -> Texture2D:
 if id=="": return frames[0][0] if not frames.is_empty() else null
 if Catalog.slot(id)=="outfit": return outfit_frame(id,0)
 return accessory(id)
func _process(dt): elapsed+=dt; queue_redraw()
func _draw():
 if frames.is_empty(): return
 if pet_state in ["float","hover","icon_watch","follow"]:
  var cloud=PackedVector2Array([Vector2(65,245),Vector2(87,236),Vector2(132,236),Vector2(153,245),Vector2(132,251),Vector2(87,251)])
  draw_colored_polygon(cloud,Color(.45,.82,1,.32)); draw_polyline(cloud,Color(.7,.94,1,.75),1)
 var bob=sin(elapsed*2)*1.1 if pet_state in ["sleep","hover","icon_watch"] else 0.0
 if dragging: draw_set_transform(Vector2(108,100),tilt,Vector2.ONE)
 var shift=Vector2(-108,-100) if dragging else Vector2.ZERO
 var id=str(appearance.get("outfit",""))
 var running=pet_state in ["walk","jog","sprint","float","follow","drag","flee","shelter"]
 var outfit_index=0
 if id!="" and not Catalog.item(id).is_empty():
  var index=0
  var extra_index=-1
  if running: index=4+(pose.y%4)
  elif pet_state=="sleep": index=3
  elif pet_state in ["hover","sit","work","slack","drink","icon_watch","dizzy","winded"]: index=2
  elif pet_state in ["pet","soothe","feed","greet","ear","play","paw"] or emotion=="joy": index=1
  if not running:
   if pet_state=="sulk" or (pet_state=="idle" and emotion=="anger"): extra_index=1
   elif pet_state=="sad_rest" or (pet_state=="idle" and emotion=="sadness"): extra_index=0
   elif pet_state in ["pet","soothe"]: extra_index=2
   elif pet_state=="feed": extra_index=3
   elif pet_state=="stretch": extra_index=4
   elif pet_state=="groom": extra_index=5
   elif pet_state in ["ear","look","icon_watch"]: extra_index=6
   elif pet_state=="tail": extra_index=7
  outfit_index=index
  var texture=extra_frame(id,extra_index) if extra_index>=0 and ResourceLoader.exists("res://assets/extra_actions/"+id+"_extra.png") else outfit_frame(id,index)
  var reference=outfit_frame(id,0)
  var factor=minf(200.0/reference.get_height(),190.0/maxf(reference.get_width(),texture.get_width()))
  var size=texture.get_size()*factor; var rect=Rect2(Vector2(108-size.x/2,248-size.y+bob)+shift,size)
  if running and face<0:
   draw_set_transform(Vector2(108,100 if dragging else 0),tilt if dragging else 0,Vector2(-1,1))
   draw_texture_rect(texture,Rect2(Vector2(-size.x/2,248-size.y-(100 if dragging else 0)+bob),size),false)
   draw_set_transform(Vector2(108,100) if dragging else Vector2.ZERO,tilt if dragging else 0,Vector2.ONE)
  else: draw_texture_rect(texture,rect,false)
 else:
  var squash=sin(clampf(landing/.2,0,1)*PI)*.06
  draw_texture_rect(frames[pose.x][pose.y],Rect2(Vector2(10-squash*80,40+bob+squash*208)+shift,Vector2(192+squash*160,208-bob-squash*208)),false)
 var pose_kind=accessory_pose(outfit_index,running)
 if id=="" and pose.x==4 and pose.y==0: pose_kind="sit"
 # Wearables stay attached to the moving head and body in every state.
 for slot in ["head","neck","brooch"]:
  var wear=str(appearance.get(slot,""))
  if wear=="" or Catalog.item(wear).is_empty(): continue
  var tex=accessory(wear); var width=32.0; var anchor=accessory_anchor(slot,pose_kind,running)
  var fit=str(Catalog.item(wear).get("fit",""))
  if slot=="neck": width=56
  elif slot=="brooch": width=23
  elif wear in ["ice_crown","leaf_crown"] or fit=="crown": width=62; anchor.y-=31
  elif wear=="blue_beret" or fit=="hat": width=68; anchor.y-=30
  elif fit=="earmuffs": width=75; anchor.y-=19
  else:
   anchor.x+=(23 if face>0 or not running else -23)
   anchor.y-=18
  if running and slot=="head": width*=.85
  if pose_kind=="sleep" and slot=="head": width*=.8
  var size=Vector2(width,width*tex.get_height()/maxf(1,tex.get_width()))
  if slot=="neck":
   if size.y>54: size*=54/size.y
   draw_texture_rect(tex,Rect2(anchor-Vector2(size.x/2,8)+shift,size),false)
  else: draw_texture_rect(tex,Rect2(anchor-size*.5+shift,size),false)
 draw_set_transform(Vector2.ZERO)
 if pet_state=="dizzy" or dizziness>=35:
  for i in range(3):
   var a=elapsed*2+i*TAU/3;draw_circle(Vector2(110,62)+Vector2(cos(a)*27,sin(a)*7),2.3,Color("d5e7ff"))
 if pet_state=="drink":
  draw_style_box(bowl_style(),Rect2(140,225,48,18))
  draw_line(Vector2(144,229),Vector2(184,229),Color("93deff"),3)
  draw_circle(Vector2(152,217+sin(elapsed*7)*3),2,Color("93deff"))
 if pet_state in ["work","slack"]:
  draw_colored_polygon(PackedVector2Array([Vector2(143,213),Vector2(174,210),Vector2(191,220),Vector2(162,226)]),Color("c7e9ee"))
  draw_line(Vector2(163,215),Vector2(168+sin(elapsed*4)*3,200),Color("88b9d4"),2)
 if pet_state=="winded":
  draw_arc(Vector2(147,153),7,-.7,1,12,Color(.7,.88,1,.5+sin(elapsed*4)*.2),1.4)
 if pet_state=="sleep":
  draw_arc(Vector2(165,60+sin(elapsed)*3),5,-.4,2.4,8,Color("c2eefe"),2)
 if emotion=="anger" and not dragging:
  var p=Vector2(152,80); draw_line(p+Vector2(-4,-4),p+Vector2(-1,-1),Color("f2b8bd"),2); draw_line(p+Vector2(4,4),p+Vector2(1,1),Color("f2b8bd"),2)
 if emotion=="sadness" and not dragging: draw_circle(Vector2(150,110),2.5,Color("93caff"))
 if sparkle>0 or (emotion=="joy" and int(elapsed*2)%4==0):
  for i in range(4):
   var angle=elapsed+i*TAU/4; var p=Vector2(108,140)+Vector2(cos(angle)*70,sin(angle)*65)
   draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("daf7ff"),1.5); draw_line(p-Vector2(0,3),p+Vector2(0,3),Color("daf7ff"),1.5)

func bowl_style() -> StyleBoxFlat:
 var result=StyleBoxFlat.new();result.bg_color=Color("3e819c");result.set_corner_radius_all(7);return result
