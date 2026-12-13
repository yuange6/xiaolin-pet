extends Sprite2D
# The eye line, chin and collar use atlas pixels rather than the bounding box of the hair.
const ATLAS=preload("res://assets/motion/glance.png")
const X=[210,534,862]
const Y=[219,531,842,1155,1472]
var attention=0.0
var gaze=0.0
var age=0.0
var vertical=0.0
var next_glance=1.1
var until=0.0
var count=0
var head_pitch=0.0

func _ready():
 texture=ATLAS;region_enabled=true;centered=false
 var code=Shader.new()
 code.code="""shader_type canvas_item;
 uniform vec2 eye;
 uniform vec4 look;
 void fragment(){
  vec2 p=UV/TEXTURE_PIXEL_SIZE-eye;
  vec2 d=p.x<32.0?p:p-vec2(55.,-4.);
  vec2 width=p.x<32.0?vec2(22.,21.):vec2(13.,20.);
  float iris=1.-smoothstep(.45,1.06,length(d/width));
  vec4 tex=texture(TEXTURE,UV-vec2(look.x,look.y)*iris*TEXTURE_PIXEL_SIZE);
  if(look.z>0.0){
   vec2 lid=d/(width*vec2(1.28,1.31));
   float mask=1.-smoothstep(.86,1.,length(lid));
   float lash=1.-smoothstep(1.7,3.9,abs(d.y-4.+lid.x*lid.x*10.));
   tex.rgb=mix(tex.rgb,mix(vec3(1.,.887,.823),vec3(.19,.12,.20),lash),mask*look.z);
  }
  vec2 lip=(p-vec2(31.,34.))/vec2(9.,1.+6.*look.w);
  tex.rgb=mix(tex.rgb,vec3(.65,.24,.31),(1.-smoothstep(.7,1.,length(lip)))*look.w);
  tex.a*=smoothstep(.52,.87,tex.a);
  COLOR=tex;
 }"""
 var mat=ShaderMaterial.new();mat.shader=code;material=mat

func update_face(v,dt):
 var s=v.current_sprite
 var moving=v.pet_state in ["walk","shelter","follow"] and not v.dragging and s.has("runner") and not s.get("turn",false) and s.pace<.24 and s.get("motion",1.0)>.54
 visible=moving
 v.material.set_shader_parameter("replace_head",moving)
 if v.rig!=null:v.rig.walk_head=moving
 if not moving:
  if not v.pet_state in ["walk","shelter","follow"]:age=0;next_glance=1.1;until=0;gaze=0;attention=0;vertical=0;head_pitch=0
  return
 age+=dt
 if age>=next_glance:
  count+=1
  until=age+[1.18,.78,1.42][count%3]
  next_glance=until+[2.27,3.52,2.88][count%3]
 var mouse=v.get_local_mouse_position()-Vector2(108,112)
 var near=mouse.length()<350 and mouse.length()>20 and DisplayServer.get_name()!="headless"
 var interested=age<until or (near and mouse.x*v.face<0)
 var h=minf(.08,dt)
 gaze=lerpf(gaze,1.0 if interested else 0.0,1-exp(-20*h))
 attention=lerpf(attention,gaze,1-exp(-7*h))
 vertical=lerpf(vertical,clampf(mouse.y/200,-1,1) if near else -.28*attention,1-exp(-7*h))
 var idx=s.runner
 var row=int(idx/3);var col=idx%3
 var center=Vector2(X[col],Y[row])
 if idx==13:center+=Vector2(3,1)
 region_rect=Rect2([5,330,655][col],Y[row]-193,315,278)
 offset=region_rect.position-center-Vector2(-22,51)
 var r=v.rig
 var target=0.0-.016*attention+.034*vertical+.018*cos(2*TAU*s.phase-1.72)
 head_pitch=lerpf(head_pitch,target,1-exp(-18*h))
 var anchor=Vector2(121+.95*cos(TAU*s.phase+.48)*r.travel*r.intensity,187+r.vertical+r.fatigue*2)+Vector2(0,-48.4).rotated(r.torso) if idx==0 else Vector2(124+1.6*cos(TAU*s.phase+.24),187+r.vertical+1.5*r.fatigue)+Vector2(0,-43).rotated(r.torso)
 var scale_head=.298 if idx==0 else .295
 # The default rig has a lower neckline than the atlas outfits.
 var collar=Vector2(-7,4.5) if idx==0 else Vector2(-10,-4.5)
 var aim=anchor+collar+Vector2(-1.5*attention,vertical*.65)
 var flip=Transform2D(Vector2(-1,0),Vector2.DOWN,Vector2(216,0)) if s.flip else Transform2D.IDENTITY
 transform=flip*Transform2D(head_pitch,aim).scaled_local(Vector2.ONE*scale_head)
 var expression=attention*(.72+.28*r.mood)
 material.set_shader_parameter("eye",center)
 material.set_shader_parameter("look",Vector4(3.3-8.4*gaze,vertical*3-1,float(r.blink),expression))
