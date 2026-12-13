extends Node2D
# All dimensions are design pixels. Each cell includes its own pivot, independent of import scale.
var leap_sheet: Texture2D
var idle_since_jump=0.0
const KEYS=[Rect2(78,6,277,404),Rect2(476,5,273,405),Rect2(874,5,284,405),Rect2(77,425,283,382),Rect2(470,442,291,362),Rect2(865,418,308,390),Rect2(60,824,320,350),Rect2(459,827,324,402),Rect2(862,859,309,371)]
const SIDE=preload("res://assets/motion/side.png")
const FRONT=preload("res://assets/motion/front.png")
const PART=[
 [43,10,323,356,233,316],[461,10,323,356,651,316],[855,10,382,352,1050,307],
 [10,423,400,370,359,515],[445,423,325,372,716,714],[828,445,419,350,1109,470],
 [85,843,269,397,229,1032],[484,843,257,400,627,898],[963,850,153,391,1030,885],
 [40,3,364,345,229,302],[458,3,364,345,647,302],[876,3,364,345,1065,302],
 [58,365,307,375,210,729],[462,406,329,325,624,721],[855,452,384,280,1051,722],
 [0,748,403,490,212,1228],[409,794,397,440,610,1221],[811,851,442,357,1020,1195]]
const NEAR=Color.WHITE
const FAR=Color(.81,.82,.93)
# Contact, compression, passing and push-off knots in half-stride time.
# Cubic Hermite arcs meet with zero velocity at each weight reversal.
static func load_curve(u,low,high):
 var span=fposmod(high-low,1.0)
 var q=fposmod(u-low,1.0)
 if q<span:return 1-2*smoothstep(0,span,q)
 return -1+2*smoothstep(span,1.0,q)

var action=0
var follow_pitch=0.0
var pitch_speed=0.0
var torso=0.0
var vertical=0.0
var breath_phase=0.0
var distance=0.0
var collar=Vector2.ZERO
var skull=Vector2.ZERO
var deviation=0.0
var time=0.0
var clock=0.0
var phase=0.0
var face=1
var mood=0.0
var fatigue=0.0
var blink=false
var speed=1.0
var run=0.0
var travel=0.0
var springs=Vector3.ZERO
var velocity=Vector3.ZERO
var mirror=Transform2D.IDENTITY
var intensity=1.0
var jump=0.0
var crouch=0.0
var sit=0.0
var sleep=0.0
var next_action=-1

var auto_loop=true
var walk_head=false
var external=false
var jump_frame=-1
var body_scale=1.0
var turn=-1
var desired_face=1
var turn_time=0.0
var sleeve_lag=0.0
var sleeve_rate=0.0

func reverse():
 desired_face=-desired_face
 if action in [1,2]:
  turn_time=.34
 else:face=desired_face

func _ready():
 var shader=Shader.new()
 shader.code="""shader_type canvas_item;
 void fragment(){COLOR.a*=smoothstep(.44,.74,COLOR.a);}"""
 material=ShaderMaterial.new()
 material.shader=shader

func request(n):
 if n==action and next_action<0:return
 if action in [1,2] and n in [1,2]:
  action=n;next_action=-1
  return
 next_action=n

func advance(dt):
 if action==3:
  idle_since_jump=0.0
 elif leap_sheet!=null:
  idle_since_jump+=dt
  if idle_since_jump>2:leap_sheet=null
 clock+=dt
 time+=dt
 var moving=action in [1,2]
 var exit=next_action>=0
 if action==3 and (fmod(time,2.0) if auto_loop else time)<1.02:exit=false
 if turn_time>0:
  turn_time=maxf(0,turn_time-dt)
  if turn_time<=.17:face=desired_face
 if exit and not moving and sit<.02 and sleep<.02:
  action=next_action;next_action=-1;time=0
  moving=action in [1,2];exit=false
 run=move_toward(run,float(action==2),dt*4)
 travel=move_toward(travel,float(moving and not exit),dt*3.5)
 if exit and moving and travel<=0:
  action=next_action;next_action=-1;time=0
  moving=false;exit=false
 intensity=1+.13*mood-.22*fatigue
 speed=lerpf(68,162,run)*intensity*travel
 if not external:phase=fposmod(phase+dt*speed/lerpf(68,112,run),1.0)
 var s=time
 if auto_loop:
  if action==3:s=fmod(time,2.0)
  if action==4:s=fmod(time,4.0)
  if action==5:s=fmod(time,8.0)
 var resting=action in [4,5] and not exit and not (auto_loop and ((action==4 and s>3.18) or (action==5 and s>6.18)))
 sleep=move_toward(sleep,float(resting and action==5 and sit>=1),dt*.94)
 sit=move_toward(sit,float(resting or sleep>0),dt*1.72)
 jump=0;crouch=0
 if action==3:
  var flight=clampf((s-.24)/.52,0,1)
  jump=4*flight*(1-flight)
  crouch=smoothstep(.015,.16,s)-smoothstep(.16,.26,s)+.76*(smoothstep(.69,.81,s)-smoothstep(.81,1.08,s))
 var beat=phase*TAU
 distance+=dt*speed
 breath_phase+=dt*(2.45+.32*mood-.35*fatigue)
 var step=fposmod(2*phase,1)
 var low=lerpf(.16,.245,run)
 var high=lerpf(.57,.825,run)
 var weight=load_curve(step,low,high)
 var rebound=load_curve(step,low+.078,high+.068)
 var force=intensity*travel
 vertical=lerpf(2.1,4.25,run)*weight*force
 # The shoulders follow the pelvis. Lean into toe-off, yield on contact.
 torso=travel*(.038+.145*run+.038*fatigue)+force*(.019*cos(beat-.58)+lerpf(.026,.047,run)*rebound)
 var aim=travel*(.015+.055*run+.05*fatigue-.028*mood)
 var target_pitch=aim+force*(lerpf(.035,.048,run)*rebound+.011*cos(beat-.58))
 var breath=sin(breath_phase)
 var target=Vector3(-.24*travel+.085*weight*travel+.05*breath+.28*jump-.13*crouch,
   -.14*travel+.18*sin(beat+.4)*travel+.10*sin(clock*2)+.28*jump,
   .08*travel+.14*cos(beat)*travel+.11*jump-.12*crouch)
 # Independent damped followers, substepped across slow frames.
 var count=maxi(1,ceili(dt*100))
 var h=dt/count
 for k in count:
  # Stable damped head pitch in world space. No independent head translation.
  var omega=lerpf(24.0,32.0,run)
  pitch_speed+=((target_pitch-follow_pitch)*omega*omega-1.54*omega*pitch_speed)*h
  follow_pitch+=pitch_speed*h
  sleeve_rate+=(cos(beat)*force-sleeve_lag)*400*h
  sleeve_rate*=exp(-26*h)
  sleeve_lag+=sleeve_rate*h
  var freq=Vector3(17,11,23)
  velocity+=((target-springs)*freq*freq-velocity*freq*1.52)*h
  springs+=velocity*h
 var period=3.42-.54*fatigue
 blink=fposmod(clock+1.74,period)<.125+.07*fatigue

 queue_redraw()

func part(i,at,scale_xy,angle=0.0,color=NEAR):
 var a=PART[i]
 var src=Rect2(a[0],a[1],a[2],a[3])
 var tex=SIDE if i<9 else FRONT
 var ratio=tex.get_width()/1254.0
 var dest=Rect2((src.position-Vector2(a[4],a[5]))*scale_xy,src.size*scale_xy)
 draw_set_transform_matrix(mirror*Transform2D(angle,at))
 draw_texture_rect_region(tex,dest,Rect2(src.position*ratio,src.size*ratio),color)

func _draw():
 mirror=Transform2D(Vector2(-1,0),Vector2.DOWN,Vector2(216,0)) if face<0 else Transform2D.IDENTITY
 if turn>=0:key_pose(turn)
 elif action in [1,2] and turn_time>0:key_pose(clampi(int(absf(turn_time-.17)*18),0,2))
 elif action in [1,2] and travel<.58:key_pose(clampi(int(travel*5),0,2))
 elif action in [1,2]:side()
 else:front()
 draw_set_transform(Vector2.ZERO)

func key_pose(frame):
 if leap_sheet==null:leap_sheet=load("res://assets/motion/beats.png")
 var ratio=leap_sheet.get_width()/1254.0
 var src=KEYS[frame]
 var size=src.size*Vector2(.506,.484)
 var pivot=[242,658,1052,240,636,1042,236,637,1047][frame]
 var y=248 if frame!=6 else 241
 if not external:y-=jump*(42+4*mood-6*fatigue)
 var x=108.0+([0,5,11][frame] if frame<3 else 0)
 var rotation_delta=0.0 if frame<3 else jump*.035
 draw_set_transform_matrix(mirror*Transform2D(rotation_delta,Vector2(x,y)))
 draw_texture_rect_region(leap_sheet,Rect2(Vector2((src.position.x-pivot)*.506,-size.y),size),Rect2(src.position*ratio,src.size*ratio))

func leap():
 if external:
  if jump_frame>=0:key_pose(jump_frame)
  else:front_idle()
  return
 var t=fmod(time,2.0) if auto_loop else time
 if t<.055 or t>=1.0:
  front_idle()
  return
 var frame=3 if t<.13 else 4 if t<.235 else 5 if t<.396 else 6 if t<.60 else 7 if t<.77 else 8 if t<.90 else 3
 key_pose(frame)

func front():
 if action==3:leap()
 else:front_idle()

func front_idle():
 var b=sin(breath_phase)
 var breath=1.1*b
 if sleep>.16:
  var pose=15 if sleep<.44 else 16 if sleep<.8 else 17
  var u=smoothstep(.16,.44,sleep) if pose==15 else smoothstep(.44,.8,sleep) if pose==16 else smoothstep(.8,1,sleep)
  var size=[.339,.358,.389][pose-15]
  part(pose,Vector2(108,245),Vector2(size,size*(1+.008*b+.03*(1-u))),.025*(.5-u))
  return
 var down=smoothstep(0,1,sit)
 var base=Vector2(108,245)
 var lean=.036*sin(clock*1.65)+.038*fatigue
 var neck=base+Vector2(2.5*sin(clock*1.43),-108+35*down+breath)
 var choice=12 if down<.26 else 14 if down>.8 else 13
 var neck_height=[353,299,253][choice-12]
 var sy=(base.y-neck.y+4)/neck_height
 part(4,base+Vector2(-29,-38+down*8),Vector2(.166,.18),springs.y+.08*sin(clock*2))
 part(3,neck+Vector2(6,-22),Vector2(.18,.225),-.32+springs.x)
 part(choice,base,Vector2((.322+down*.053)*body_scale,sy),.012*sin(clock*1.5))
 var tired=fatigue>.63 and fmod(clock,4.0)>.29 and fmod(clock,4.0)<1.4
 var eye=10 if blink or sleep>.035 or (mood>.5 and fmod(clock,3.2)<.53) else 11 if tired else 9
 part(eye,neck,Vector2(.25,.25),lean-.17*sleep)

func foot(p):
 var stance=lerpf(.56,.36,run)
 var stride=lerpf(68,112,run)
 var reach=.5*stance*stride
 if p<=stance:return Vector2(reach-p*stride,0)
 var u=(p-stance)/(1-stance)
 var t=stride*(1-stance)/3
 var walk=Vector2(-reach,0).bezier_interpolate(Vector2(-reach-t,0),Vector2(reach+t,0),Vector2(reach,0),u)
 walk.y=-9*pow(sin(PI*u),2)
 var dash=Vector2(-reach,0).bezier_interpolate(Vector2(-reach-t,-9),Vector2(-53,-29),Vector2(-27,-30),u/.32) if u<.32 else Vector2(-27,-30).bezier_interpolate(Vector2(19,-32),Vector2(reach+t,0),Vector2(reach,0),(u-.32)/.68)
 return walk.lerp(dash,run)

func side():
 var a=TAU*phase
 var force=travel*intensity
 var drop=vertical
 var root=Vector2(121+.95*cos(a+.48)*force,187+drop+fatigue*2)
 var angle=torso
 var waist=root+Vector2(0,-14).rotated(angle)
 # Local collar is atlas point (229,860), mapped with the same scale as the bodice.
 collar=waist+Vector2(0,-34.4).rotated(angle)
 var head_angle=follow_pitch
 var neck=collar+Vector2(1,3.8).rotated(head_angle)
 skull=neck-Vector2(1,3.8).rotated(head_angle)
 deviation=maxf(deviation,skull.distance_to(collar))
 part(4,root+Vector2(-19,4),Vector2(.23,.22),-.2+springs.y)
 part(3,neck+Vector2(-22,-35).rotated(head_angle),Vector2(.229,.234),springs.x)
 for far in [true,false]:
  var p=fposmod(phase+(.5 if far else 0),1)
  var col=FAR if far else NEAR
  var hip=root+Vector2(2 if far else -2,0)
  var roll=-.16*cos(p*PI/.24) if p<.12 else .42*smoothstep(.43,.61,p)-.58*smoothstep(.64,.96,p)
  roll=lerpf(roll,1.1*sin(PI*clampf((p-.36)/.48,0,1)),run)*travel
  var ankle=Vector2(121,241.5)+foot(p)*travel
  ankle.y-=maxf(0,sin(roll)*11.5)
  var d=ankle-hip
  var gap=lerpf(26*26,28*28,run)-d.length_squared()*.25
  var knee=hip+d*.5+Vector2(d.y,-d.x).normalized()*sqrt(.5*(gap+sqrt(gap*gap+160)))
  draw_set_transform_matrix(mirror)
  draw_line(hip,knee,Color("f6d7cc")*col,12,true)
  var shin=ankle-knee
  var shin_angle=shin.angle()-PI*.5
  # Stocking and shoe share an ankle pivot but the shoe rolls independently.
  draw_set_transform_matrix(mirror*Transform2D(shin_angle,knee))
  var ratio=SIDE.get_width()/1254.0
  draw_texture_rect_region(SIDE,Rect2(-8,-2,16,shin.length()+5),Rect2(Vector2(963,852)*ratio,Vector2(153,293)*ratio),col)
  draw_set_transform_matrix(mirror*Transform2D(roll,ankle))
  draw_texture_rect_region(SIDE,Rect2(-9,-6,24,14),Rect2(Vector2(963,1136)*ratio,Vector2(153,105)*ratio),col)
 for far in [true,false]:
  if not far:
   part(5,root+Vector2(0,-16),Vector2(.228*body_scale,.158),springs.z)
   part(6,waist,Vector2(.19,.20),angle)
   if not walk_head:part(1 if blink else 0,neck,Vector2(.275,.275),head_angle)
  var p=phase+(.5 if far else 0)
  var col=FAR if far else NEAR
  var upper=(-.23-lerpf(.63,1.03,run)*cos(TAU*(p+.025)))*force
  var start=collar+Vector2((7 if far else -4)-3*cos(TAU*p)*force,14+1.25*sin(TAU*p)).rotated(angle)
  var elbow=start+Vector2(sin(upper),cos(upper))*15
  draw_set_transform_matrix(mirror)
  draw_line(start,elbow,Color("756c98")*col,13,true)
  draw_line(start,elbow,Color("dce6ff")*col,11,true)
  draw_circle(start,6,Color("dee8ff")*col,true,-1,true)
  var bend=lerpf(.63,1.12,run)-.12*cos(TAU*p)+.15*sleeve_lag*(-1 if far else 1)
  part(7,elbow,Vector2(.105,.097),-upper-bend+.18,col)

