#!/bin/bash
# Usage: tools/strips.sh out.png view view view   Photographs up to three views side by side in one tall picture.
cd "$(dirname "$0")/.."
out=$1; shift
log=$(mktemp)
for v in "$@"; do rm -f "build/shots/$v.png"; done
setsid timeout 170 tools/shots.sh "$@" > "$log" 2>&1 &
pid=$!
for i in $(seq 160); do
	ok=1; for v in "$@"; do grep -q "shot $v" "$log" || ok=0; done
	[ $ok = 1 ] && break
	kill -0 $pid 2>/dev/null || break
	sleep 1
done
kill -- -$pid 2>/dev/null
grep -E "SCRIPT ERROR|ERROR.*gd|at: .*gd:" "$log" | head
python3 - "$out" "$@" <<'P'
import sys
from PIL import Image
a=[Image.open('build/shots/%s.png'%v).convert('RGB') for v in sys.argv[2:]]
b=[]
for i in a:
    w,h=i.size; b.append(i.crop((0,int(h*.12),w,int(h*.86))))
s=Image.new('RGB',(b[0].width,sum(i.height for i in b)));y=0
for i in b: s.paste(i,(0,y)); y+=i.height
s.save(sys.argv[1])
P
