cd /home/user/unwritten-crown
python3 tools/loading_lists.py ${S:-/tmp/uc}/godot/Godot_v4.4.1-stable_linux.x86_64 && timeout 200 ${S:-/tmp/uc}/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --export-release Web build/web/index.html > ${S:-/tmp/uc}/exp.log 2>&1 && python3 tools/pack_vercel.py build/web build/vercel && python3 tools/test_link.py build/vercel build/vercel_test; echo done $?
