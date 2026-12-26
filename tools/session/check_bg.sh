cd /home/user/unwritten-crown; S=${S:-/tmp/uc}; G=$S/godot/Godot_v4.4.1-stable_linux.x86_64
run() { XDG_DATA_HOME=$S/$1 timeout 280 $G --headless --fixed-fps 60 --path . res://tests/$2.tscn -- "${@:4}" > $S/$3 2>&1; }
run td1 test_runner full.log --early &
run td2 test_runner late.log --new --late &
run td4 test_runner kingdom.log --new --kingdom &
run td5 test_runner kquests.log --new --kquests &
run td6 test_runner guests.log --new --guests &
run td8 test_runner feats.log --new --feats &
run td9 test_runner portals.log --new --portals &
run td12 test_runner house.log --new --house &
run td10 test_runner feast_v.log --new --feasts --at=greenfield &
run td11 test_runner feast_k.log --new --feasts --at=kingdom &
(run soakdata_b soak soak_b.log --class=mage --boy; run soakdata_g soak soak_g.log --class=mage) &
run td13 test_runner contest_v.log --new --contests --at=greenfield &
run td14 test_runner contest_k.log --new --contests --at=kingdom &
wait; for x in quests skills hiring fights parties elspeth places bag; do run td8$x test_runner guild_$x.log --new --guild --part=$x & done; wait; for x in west east south north; do run td7$x test_runner gates_$x.log --new --gates --side=$x & done; wait; for f in full late kingdom kquests guild_quests guild_skills guild_hiring guild_fights guild_parties guild_elspeth guild_places guild_bag guests house feats portals feast_v feast_k contest_v contest_k gates_west gates_east gates_south gates_north; do echo "== $f"; grep -aE "  FAIL  |SCRIPT|passed" $S/$f.log; done; grep -ahE "ERROR|DONE|NOT USED" $S/soak_[bg].log | sort | uniq -c | head
