"""Puts build/vercel (see pack_vercel.py) live on Vercel.

    python3 tools/deploy_vercel.py build/vercel unwrittencrown

The access token comes from VERCEL_TOKEN, or from the machine's own proxy when
that adds it. It is never written down here.

After a good upload the older uploads of the same game link are deleted, so
they don't fill the plan's 10 GB: the newest KEEP stay, and so does anything a
web address points to.
"""
import hashlib, json, os, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor

API = "https://api.vercel.com"
KEEP = 3
CLEANED = ("unwrittencrown", "unwrittencrown-test")  # never any other project


def call(path, data=None, headers=None, method=None):
    head = {"Content-Type": "application/json", **(headers or {})}
    if os.environ.get("VERCEL_TOKEN"):
        head["Authorization"] = "Bearer " + os.environ["VERCEL_TOKEN"]
    if data is not None and not isinstance(data, bytes):
        data = json.dumps(data).encode()
    for again in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(API + path, data, head, method=method), timeout=100) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code < 500 or again == 3:
                sys.exit("%s: %d %s" % (path, e.code, e.read().decode()[:600]))
        except OSError as e:
            if again == 3:
                sys.exit("%s: %s" % (path, e))
        time.sleep(2 ** again)


def send(job):
    root, name = job
    data = open(os.path.join(root, name), "rb").read()
    sha = hashlib.sha1(data).hexdigest()
    call("/v2/files", data, {"Content-Type": "application/octet-stream", "x-vercel-digest": sha})
    return {"file": name, "sha": sha, "size": len(data)}


def too_old(uploads, pointed_at, live):
    """The uploads that can go. None at all unless the new one is really live."""
    newest = sorted(uploads, key=lambda d: -d["created"])
    if live not in pointed_at or live not in [d["uid"] for d in newest[:KEEP]]:
        return []
    return [d for d in newest[KEEP:] if d["uid"] not in pointed_at]


def clean_up(project, live):
    if project not in CLEANED:
        return
    own = call("/v9/projects/" + project)["id"]
    uploads = [d for d in call("/v6/deployments?limit=100&projectId=" + own)["deployments"] if d["name"] == project]
    for _ in range(10):  # the web address follows a few seconds after the upload
        pointed_at = {a.get("deploymentId") for a in call("/v4/aliases?limit=100&projectId=" + own)["aliases"]}
        if live in pointed_at:
            break
        time.sleep(2)
    old = too_old(uploads, pointed_at, live)
    for d in old:
        call("/v13/deployments/" + d["uid"], method="DELETE")
    print("deleted %d old uploads, %d kept" % (len(old), len(uploads) - len(old)))


def main(root, project):
    names = sorted(os.path.relpath(os.path.join(d, f), root) for d, _, fs in os.walk(root) for f in fs)
    with ThreadPoolExecutor(3) as pool:
        files = list(pool.map(send, [(root, n) for n in names]))
    print("sent %d files" % len(files))
    made = call("/v13/deployments", {
        "name": project, "project": project, "target": "production", "files": files,
        "projectSettings": {"framework": None, "buildCommand": None, "installCommand": None, "outputDirectory": "."}})
    for _ in range(40):
        now = call("/v13/deployments/" + made["id"])
        if now["readyState"] in ("READY", "ERROR", "CANCELED"):
            break
        time.sleep(2)
    if now["readyState"] == "READY":
        clean_up(project, made["id"])
    print(now["readyState"], now.get("errorMessage") or "", now.get("alias"), now["url"])


if __name__ == "__main__":
    main(*sys.argv[1:3])
