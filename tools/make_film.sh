#!/bin/sh
# Films scenes of real play and joins them into build/film.mp4. Slow without a graphics card: about ten minutes.
# The film joins every scene in build/film, so one scene can be filmed again on its own.
# Usage: tools/make_film.sh [scene...]     Scenes are the functions of tests/reel_clips.gd
mkdir -p build/film; cd "$(dirname "$0")/.." || exit 1
all="title town run way sail rainroot hem mother ray light moves bellwake registrar"
scenes=${*:-$all}
for s in $scenes; do
	timeout 3000 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --write-movie "build/film/$s.avi" --fixed-fps 30 \
		--script res://tests/reel.gd -- "$s" > "build/film/$s.txt" 2>&1
	rm -f build/film/"$s"-*.mp4
	i=0
	grep "^CUT" "build/film/$s.txt" | while read -r _ a b; do
		i=$((i + 1))
		ffmpeg -y -loglevel error -ss "$(awk "BEGIN{printf \"%.3f\", $a/30}")" -to "$(awk "BEGIN{printf \"%.3f\", $b/30}")" -i "build/film/$s.avi" -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac -b:a 160k "build/film/$s-$i.mp4" < /dev/null
	done
	echo "$s: $(grep -c '^CUT' "build/film/$s.txt") cuts"
	rm -f "build/film/$s.avi"
done
for s in $all; do ls build/film/"$s"-*.mp4; done 2>/dev/null | sed "s|build/film/|file '|;s|$|'|" > build/film/list.txt
ffmpeg -y -loglevel error -f concat -safe 0 -i build/film/list.txt -c copy build/film.mp4 && ls -l build/film.mp4
