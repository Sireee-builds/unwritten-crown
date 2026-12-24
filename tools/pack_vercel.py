"""Makes the small web version for Vercel out of a Godot web export.

    godot --headless --export-release Web build/web/index.html
    python3 tools/pack_vercel.py build/web build/vercel

Vercel's free plan takes 100 MB an upload and the plain export is 114 MB. Here
the engine and the game data are stored gzip-compressed and unpacked by the
browser while they arrive. Their names carry a fingerprint of what is inside, so
a browser keeps them for good and only fetches again what has changed.
"""
import gzip, hashlib, json, os, shutil, sys
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PART = 16 * 1024 * 1024
SITE = "https://unwrittencrown.vercel.app/"
TITLE = "The Unwritten Crown"
ABOUT = ("A 2D dark fantasy action RPG in your browser, on a computer or a phone. "
         "Rise from a poor villager of Ashbrook to a mage of Greenfield.")

SHIM = """		<script>
// The engine and the game data lie on the server compressed and in parts.
// They are joined and unpacked here when the loader asks for them.
{
	const plainFetch = window.fetch.bind(window);
	const packed = %s;
	window.fetch = function (url, options) {
		const name = typeof url === 'string' ? url.split('/').pop() : '';
		if (!(name in packed)) {
			return plainFetch(url, options);
		}
		return Promise.all(packed[name].map(function (part) { return plainFetch(part, options); })).then(function (all) {
			const bad = all.find(function (r) { return !r.ok; });
			if (bad) return bad;
			let part = 0;
			let reader = null;
			const bytes = new ReadableStream({
				async pull(out) {
					for (;;) {
						if (!reader) {
							if (part === all.length) {
								out.close();
								return;
							}
							reader = all[part++].body.getReader();
						}
						const got = await reader.read();
						if (!got.done) {
							out.enqueue(got.value);
							return;
						}
						reader = null;
					}
				}
			});
			const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
			return new Response(bytes.pipeThrough(new DecompressionStream('gzip')), { status: 200, headers: { 'Content-Type': type } });
		});
	};
}
		</script>
"""


def main(src, out):
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(os.path.join(out, "data"))
    packed = {}
    for name in ("index.wasm", "index.pck"):
        data = gzip.compress(open(os.path.join(src, name), "rb").read(), 9, mtime=0)
        packed[name] = []
        for at in range(0, len(data), PART):
            piece = data[at:at + PART]
            to = "data/%s.bin" % hashlib.sha256(piece).hexdigest()[:20]
            open(os.path.join(out, to), "wb").write(piece)
            packed[name].append(to)
    for name in sorted(os.listdir(src)):
        if name.endswith((".js", ".png")):
            shutil.copy(os.path.join(src, name), out)
    cover = Image.open(os.path.join(HERE, "assets/codex/logo/web_cover.png")).convert("RGB")
    cover.resize((1200, 675), Image.LANCZOS).save(os.path.join(out, "cover.jpg"), quality=86)

    html = open(os.path.join(src, "index.html")).read()
    script = '\t\t<script src="index.js"></script>'
    assert html.count(script) == 1 and html.count("</title>\n") == 1 and "claude:search" not in html
    head = "".join('\t\t<meta %s content="%s">\n' % m for m in (
        ('name="description"', ABOUT), ('property="og:title"', TITLE), ('property="og:description"', ABOUT),
        ('property="og:type"', "website"), ('property="og:url"', SITE), ('property="og:image"', SITE + "cover.jpg"),
        ('name="twitter:card"', "summary_large_image")))
    html = html.replace("</title>\n", "</title>\n" + head).replace(script, SHIM % json.dumps(packed) + script)
    open(os.path.join(out, "index.html"), "w").write(html)
    json.dump({"$schema": "https://openapi.vercel.sh/vercel.json", "framework": None, "buildCommand": None,
               "installCommand": None, "outputDirectory": ".",
               "headers": [{"source": "/data/(.*)", "headers": [
                   {"key": "Cache-Control", "value": "public, max-age=31536000, immutable"}]}]},
              open(os.path.join(out, "vercel.json"), "w"), indent=2)
    total = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(out) for f in fs)
    print("%.1f MB in %s" % (total / 1e6, out))


main(*sys.argv[1:3])
