cd /home/user/unwritten-crown; S=${S:-/tmp/uc}; G=$S/godot/Godot_v4.4.1-stable_linux.x86_64
for f in "$@"; do timeout 25 $G --headless --path . --check-only --script $f 2>&1 | grep -A1 "Parse Error" | sort -u | head -12; done; echo checked
