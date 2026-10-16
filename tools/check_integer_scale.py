import sys, subprocess
# decode PNG via ffmpeg to raw rgb, verify every 3x3 block is uniform (no blur at 3x)
p=sys.argv[1]; w,h=1920,1080
raw=subprocess.run(["ffmpeg","-loglevel","error","-i",p,"-f","rawvideo","-pix_fmt","rgb24","-"],capture_output=True).stdout
assert len(raw)==w*h*3, len(raw)
bad=0; colors=set()
for by in range(0,h,3):
  for bx in range(0,w,3):
    c=raw[(by*w+bx)*3:(by*w+bx)*3+3]; colors.add(c)
    for dy in range(3):
      row=(by+dy)*w
      for dx in range(3):
        i=(row+bx+dx)*3
        if raw[i:i+3]!=c: bad+=1
print(f"{p}: 3x3 blocks={w//3*h//3} non-uniform_pixels={bad} distinct_colors={len(colors)}")
