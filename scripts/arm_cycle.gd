# Per-facing anchors in the 216 x 252 animation cell.
# shoulder, trailing wrist, forward wrist, sleeve radius, far cuff width.
extends RefCounted
const KEYS={
 "":[[92,149,124,174,52,156,12,8],[126,149,99,174,169,147,13,8]],
 "mint":[[88,153,111,187,54,183,8,7],[126,153,98,186,164,183,8,7]],
 "mint_run":[[94,151,120,172,54,154,9,8],[126,154,94,173,159,158,9,8]],
 "knit":[[78,163,118,178,42,159,11,10],[138,160,99,173,166,157,10,10]],
 "stars":[[75,163,105,187,38,159,10,9],[136,162,119,187,173,159,10,7]],
 "sakura":[[77,158,107,183,41,158,12,9],[137,155,107,180,172,154,12,9]],
 "sailor":[[77,159,113,179,37,159,9,9],[135,160,130,176,166,163,9,8]],
 "spring":[[82,165,115,184,44,164,10,9],[127,155,97,177,159,161,10,9]],
 "summer":[[73,162,103,182,47,164,8,7],[124,156,94,175,165,156,8,7]],
 "autumn":[[77,162,85,193,47,162,9,9],[125,155,99,181,163,155,9,9]],
 "winter":[[73,162,97,170,40,163,10,9],[127,163,102,182,170,163,10,10]],
 "velvet":[[77,151,115,177,44,153,8,7],[132,151,113,168,167,152,8,7]],
 "noir":[[85,155,121,176,46,155,8,7],[132,154,101,176,157,152,8,7]],
 "secret_fengguan":[[75,164,108,184,42,159,10,8],[126,164,101,185,166,166,11,7]],
 "secret_moonlaurel":[[79,160,123,182,44,160,11,8],[128,165,81,193,179,168,12,9]]
}
static func pose(id:String,left:bool,walk:bool,phase:int) -> Dictionary:
 var key="mint_run" if id=="mint" and not walk else id
 var data=KEYS[key][0 if left else 1]
 var side=-1.0 if left else 1.0
 var pivot=Vector2(data[0],data[1])
 var near=Vector2(data[2],data[3])
 var far=Vector2(data[4],data[5])
 var forward=side*(near.x-pivot.x)>0
 if forward:
  var temp=near;near=far;far=temp
  pivot.y+=3
  pivot.x-=side*3
 var u=.5-.5*cos(TAU*phase/24.0)
 var reach=lerpf(near.distance_to(pivot),35.0 if walk else 31.0,u)
 var direction=side
 var target=Vector2(direction*(.59 if walk else .99),.81 if walk else .04).normalized()*reach
 var delta=wrapf(target.angle()-(near-pivot).angle(),-PI,PI)
 var hand=pivot+(near-pivot).rotated(delta*u).normalized()*reach
 return {"shoulder":pivot,"wrist":near,"far_hand":far,"arm_target":hand,"radius":float(data[6])*.84,"far_width":float(data[7]),"swing":u,"side":side,"stride":phase,"bend":(3.0 if walk else 10.0)*u}
