cd /home/user/unwritten-crown; S=${S:-/tmp/uc}; G=$S/godot/Godot_v4.4.1-stable_linux.x86_64
timeout 20 $G --headless --path . --check-only --script tests/shot_setups.gd > $S/chk.txt 2>&1; if grep -q "Parse Error" $S/chk.txt; then grep -A1 "Parse Error" $S/chk.txt | head; exit; fi
one() { M=greenfield/greenfield.tscn; case $1 in k_*) M=kingdom/kingdom.tscn;; esac
timeout 57 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/screenshot.tscn -- --scene=res://scenes/maps/$M --out=$S/qw_$1.png --wait=9 --setup=world_$1 $X > $S/qw_$1.txt 2>&1; grep -aE "ERROR|SCRIPT" -A3 $S/qw_$1.txt | grep -v ALSA | head -8; }
for n in "$@"; do one $n & done; wait
