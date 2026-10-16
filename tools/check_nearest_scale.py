import sys, subprocess
from collections import Counter
# G1-AC3 (Amend G large case): a 1920x1080 grab of a 720x405 logical view, nearest-neighbour at x2.667.
# Nearest scaling makes every logical texel 2 or 3 screen px wide/tall, so every run of equal colour along a
# row/column is >= 2 px, and no in-between (blended) colours appear: the distinct-colour count stays at palette size.
p=sys.argv[1]; lw,lh=int(sys.argv[2]),int(sys.argv[3]); W,H=1920,1080
raw=subprocess.run(["ffmpeg","-loglevel","error","-i",p,"-f","rawvideo","-pix_fmt","rgb24","-"],capture_output=True).stdout
assert len(raw)==W*H*3
px=lambda x,y: raw[(y*W+x)*3:(y*W+x)*3+3]
def runs(seq):
    out=[];n=1
    for a,b in zip(seq,seq[1:]):
        if a==b: n+=1
        else: out.append(n); n=1
    out.append(n); return out
rh=Counter(); rv=Counter()
for y in range(0,H,3): rh.update(r for r in runs([px(x,y) for x in range(W)])[1:-1])
for x in range(0,W,5): rv.update(r for r in runs([px(x,y) for y in range(H)])[1:-1])
cols=len({px(x,y) for y in range(H) for x in range(0,W,2)})
print(f"{p}: logical={lw}x{lh} scale={W/lw:.3f} 1px_runs_h={rh[1]} 1px_runs_v={rv[1]} min_run_h={min(rh)} min_run_v={min(rv)} distinct_colors={cols}")
