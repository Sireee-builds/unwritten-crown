# A fresh machine: Godot 4.4.1 and its web export template. Then: export S=/tmp/uc
S=${S:-/tmp/uc}; V=4.4.1-stable; U=https://github.com/godotengine/godot/releases/download/$V; T=~/.local/share/godot/export_templates/4.4.1.stable
mkdir -p $S/godot $T /home/user/unwritten-crown/build/web; cd $S/godot
[ -x Godot_v${V}_linux.x86_64 ] || { curl -sSL -o godot.zip $U/Godot_v${V}_linux.x86_64.zip && unzip -qo godot.zip; }
[ -f $T/web_nothreads_release.zip ] || { curl -sSL -o t.tpz $U/Godot_v${V}_export_templates.tpz && unzip -qoj t.tpz templates/version.txt templates/web_nothreads_release.zip -d $T; rm -f t.tpz; }
python3 -c "import PIL, numpy, scipy" 2>/dev/null || pip install -q pillow numpy scipy
ls $S/godot $T
