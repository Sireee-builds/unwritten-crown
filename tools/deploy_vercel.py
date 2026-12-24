"""Puts build/vercel (see pack_vercel.py) live on Vercel.

    python3 tools/deploy_vercel.py build/vercel unwrittencrown

The access token comes from VERCEL_TOKEN, or from the machine's own proxy when
that adds it. It is never written down here.
"""
import hashlib, json, os, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor

API = "https://api.vercel.com"


def call(path, data=None, headers=None):
    head = {"Content-Type": "application/json", **(headers or {})}
    if os.environ.get("VERCEL_TOKEN"):
        head["Authorization"] = "Bearer " + os.environ["VERCEL_TOKEN"]
    if data is not None and not isinstance(data, bytes):
        data = json.dumps(data).encode()
    for again in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(API + path, data, head), timeout=100) as r:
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
    print(now["readyState"], now.get("errorMessage") or "", now.get("alias"), now["url"])


main(*sys.argv[1:3])
