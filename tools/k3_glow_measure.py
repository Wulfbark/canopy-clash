from PIL import Image
import numpy as np,sys
s=np.asarray(Image.open('lightning_ground_smoke.png').convert('RGB')).astype(int)
win=(slice(380,500),slice(720,880))
sub=s[win]; m=(sub[...,1]<118)&(sub[...,0]<115)
ys,xs=np.nonzero(m); cy=ys.mean()+380; cx=xs.mean()+720
print('crater px',m.sum(),'centre',round(cx,1),round(cy,1),'w',xs.max()-xs.min()+1,'h',ys.max()-ys.min()+1)
ppw=float(sys.argv[1])
print('crater across WU (w,h, area-eq):',(xs.max()-xs.min()+1)/ppw,(ys.max()-ys.min()+1)/ppw, 2*np.sqrt(m.sum()/np.pi)/ppw)
for f in sys.argv[2:]:
  g=np.asarray(Image.open(f).convert('RGB')).astype(int)
  bw=(g[...,2]>200)&(g[...,0]>150)
  out=[]
  for ang in np.linspace(0,2*np.pi,16,endpoint=False):
    last=0
    for rr in np.arange(0,40,0.5):
      x=int(round(cx+rr*np.cos(ang))); y=int(round(cy+rr*np.sin(ang)*0.82))
      if bw[y,x]: last=rr
    out.append(last)
  print(f,'bw ring outer radius px median',np.median(out),'min',min(out),'-> WU',np.median(out)/ppw)
