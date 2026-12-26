cd /home/user/unwritten-crown; S=${S:-/tmp/uc}
rm -f docs/screenshots/*.import docs/samples/*.import docs/samples/*/*.import; rm -rf tools/__pycache__; git add -A
if git grep --cached -lE "pixl_[0-9a-f]{6}|X-Am[z]-|vcp_[A-Za-z0-9]{6}"; then echo SECRET FOUND; exit 1; fi
git -c user.name="Sireee-builds" -c user.email="361401552+Sireee-builds@users.noreply.github.com" commit -q -F $S/msg.txt && timeout 50 git push -q origin main
git log -1 --format='%H %an %cn'; git ls-remote origin refs/heads/main; git status --short | head -3
