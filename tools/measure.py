"""measure.py img... : objective frame stats at 1280 wide. Guides, not a score."""
import sys,os,numpy as np
from PIL import Image
print(f"{'frame':18} L5  L50 L95 | sat50 sat90 | warm% cool% olive% | clipW% <5%blk | edge  flat% | R-B hi/lo")
for p in sys.argv[1:]:
    im=Image.open(p).convert("RGB"); im=im.resize((1280,round(1280*im.height/im.width)),Image.LANCZOS)
    a=np.asarray(im).astype(float); L=a@[.2126,.7152,.0722]
    mx=a.max(2); mn=a.min(2); s=(mx-mn)/np.maximum(mx,1)
    h=np.asarray(im.convert("HSV")).astype(float)[...,0]*360/255; c=s>.15
    w=c&((h<75)|(h>320)); k=c&(h>=150)&(h<=290); o=c&(h>=40)&(h<=80)&(mx<170)
    g=np.hypot(np.diff(L,axis=1)[:-1],np.diff(L,axis=0)[:,:-1])
    H,W=g.shape; b=g[:H//16*16,:W//16*16].reshape(H//16,16,W//16,16).mean((1,3))
    rb=a[...,0]-a[...,2]; q=np.percentile(L,[5,20,50,80,95])
    print(f"{os.path.basename(p)[:18]:18} {q[0]:3.0f} {q[2]:3.0f} {q[4]:3.0f} | {np.median(s):.2f}  {np.percentile(s,90):.2f} | {w.mean()*100:4.0f} {k.mean()*100:4.0f} {o.mean()*100:4.0f} | {(mn>250).mean()*100:4.1f} {(L<12).mean()*100:4.1f} | {g.mean():4.1f} {(b<1.5).mean()*100:4.0f} | {rb[L>=q[3]].mean():+.0f}/{rb[L<=q[1]].mean():+.0f}")
