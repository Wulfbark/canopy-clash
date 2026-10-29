#!/bin/bash
# Spell VFX proof captures (Game Art Director spec 2026-10-28): real frames from a running GL build.
# One --spell-demo run per spell; --shot-range saves every round tick of the window, then the telegraph /
# in-flight / impact frames listed in tools/vfx_shots.json are kept as qa/vfx-shots/<spell>_<state>.png.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; OUT=qa/vfx-shots; mkdir -p $OUT; T=$(mktemp -d)
Xvfb :93 -screen 0 1280x720x24 >/dev/null 2>&1 & XP=$!; sleep 1; export DISPLAY=:93
python3 - "$G" "$T" "$OUT" <<'PY'
import json,subprocess,sys,shutil,os
G,T,OUT=sys.argv[1:4]; C=json.load(open("tools/vfx_shots.json"))
from PIL import Image
def zoom(src,dst,zc=None):
    im=Image.open(src); W,H=im.size; fw,fh=C["zoom"]["crop_frac"]; w,h=int(W*fw),int(H*fh)
    cx,cy=(int(W*zc[0]),int(H*zc[1])) if zc else (W//2,H//2)   # optional per-plan zoom centre (Addendum I1 top-edge strike)
    x0=min(max(cx-w//2,0),W-w); y0=min(max(cy-h//2,0),H-h)
    box=(x0,y0,x0+w,y0+h); k=C["zoom"]["scale"]
    im.crop(box).resize((w*k,h*k),Image.NEAREST).save(dst)
jobs=[(n,c,"1280x720","") for n,c in C["spells"].items()]+[(n,C["spells"][n],C["extra"]["small_res"]["res"],"_"+C["extra"]["small_res"]["res"]) for n in C["extra"]["small_res"]["spells"]]
for name0,c,res,suf in jobs:
    name=name0+suf
    d=f"{T}/{name}"; os.makedirs(d,exist_ok=True)
    a,b=c["range"]
    cmd=["timeout","300",G,"--path",".","--rendering-driver","opengl3","--resolution",res,"--"]+C["common"]+c["args"]+[f"--shot-range={a}:{b}:{d}",f"--quit-after-ticks={b+1}"]
    log=subprocess.run(cmd,capture_output=True,text=True).stdout
    open(f"{OUT}/{name}.log","w").write("\n".join(l for l in log.splitlines() if l.startswith(("[vfx]","[spell","[cast","[hit","[bomb","[slam","[wu-ruler"))) + "\n")
    for state,t in c["frames"].items():
        src=f"{d}/t{t:04d}.png"
        if os.path.exists(src):
            shutil.copy(src,f"{OUT}/{name}_{state}.png"); zoom(src,f"{OUT}/{name}_{state}_zoom.png",c.get("zoom_center"))
            if name in C["extra"]["grayscale"]:
                Image.open(src).convert("L").save(f"{OUT}/{name}_{state}_gray.png"); Image.open(f"{OUT}/{name}_{state}_zoom.png").convert("L").save(f"{OUT}/{name}_{state}_zoom_gray.png")
            print(f"[vfx-shot] {OUT}/{name}_{state}.png tick={t}")
        else: print(f"[vfx-shot] MISSING {name} {state} tick={t}")
PY
kill $XP 2>/dev/null; rm -rf $T
