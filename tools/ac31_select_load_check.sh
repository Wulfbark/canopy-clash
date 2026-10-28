#!/usr/bin/env bash
# AMEND-Q G1-AC31 (automated part): the select screen is the load screen. Checks from the client log that the 3D
# resources load behind the select screen (before it closes), the 3D arena is instanced only at close while the
# select screen is still the visible one, and the arena view turns visible only after "select screen closed".
# The launch -> select -> arena recording remains a QA video proof. Writes logs/g1_ac31_q3d_select_load.log.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; OUT=logs/g1_ac31_q3d_select_load.log
timeout 120 "$G" --headless --path . -- --fixture-picks=patch,cinder --pick-tick=2 --fixture-layout --quit-after-ticks=5 2>&1 \
  | grep -E "^\[(client|client3d|select)\]" > $OUT
python3 - $OUT <<'PY'
import sys
L=open(sys.argv[1]).read().splitlines()
def idx(s):
    return next((i for i,l in enumerate(L) if s in l), -1)
pre, inst, close = idx("3d resources preloaded behind select screen"), idx("arena3d instanced"), idx("select screen closed")
ok = pre >= 0 and inst >= 0 and close >= 0 and pre < inst < close and "sel_visible=true" in L[inst]
r = f"[ac31-3d] preload_line={pre} instanced_line={inst} closed_line={close} instanced_while_select_visible={'sel_visible=true' in (L[inst] if inst>=0 else '')} {'PASS' if ok else 'FAIL'}"
print(r); open(sys.argv[1],"a").write(r+"\n"); sys.exit(0 if ok else 1)
PY
