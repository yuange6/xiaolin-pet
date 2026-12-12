"""Build cyclic animation atlases from gait_review --raw captures."""
import sys, pathlib, cv2, numpy as np
from PIL import Image

root=pathlib.Path(sys.argv[1])
dest=pathlib.Path('assets/life_actions')
grid=np.stack(np.meshgrid(np.arange(216),np.arange(252)),axis=-1).astype('float32')
cv2.setNumThreads(2)
solver=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
def gray(a):
    return (cv2.cvtColor(a,cv2.COLOR_RGBA2GRAY)*.7+a[:,:,3]*.3).astype('uint8')
def motion(a,b):
    return cv2.GaussianBlur(solver.calc(gray(a),gray(b),None),(7,7),1.4)
def sample(a,d,t):
    return cv2.remap(a,grid-d*t,None,cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT)
for action in ['walk','sprint']:
    captures=[np.array(Image.open(root/f'audit-{action}-{i:02}.png')) for i in range(24)]
    for i,name in enumerate('default mint knit stars sakura sailor spring summer autumn winter velvet noir secret_fengguan secret_moonlaurel'.split()):
        if action=="sprint" and name!="mint":continue
        step=3 if i==0 else 4 if i==1 else 6
        sheet=Image.new('RGBA',(216*8,252*6))
        for side in range(2):
            x,y=i%4*432+side*216,i//4*252
            frames=[a[y:y+252,x:x+216].copy() for a in captures[::step]]
            for k,a in enumerate(frames):
                b=frames[(k+1)%len(frames)]
                ab,ba=motion(a,b),motion(b,a)
                for j in range(step):
                    t=j/step
                    u=t*t*(3-2*t)
                    p=sample(a,ab,t)*(1-u)+sample(b,ba,1-t)*u
                    # Transparent viewport returns premultiplied RGB.
                    p[:,:,:3]*=255/np.maximum(1,p[:,:,3:])
                    f=k*step+j
                    sheet.paste(Image.fromarray(p.clip(0,255).astype('uint8')),(216*(f%8),252*(side*3+f//8)))
        sheet.save(dest/f'cycle_{action}_{name}.png',compress_level=3)
