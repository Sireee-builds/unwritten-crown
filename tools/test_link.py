"""The test link: a copy of the packed web game whose page asks for the test hero
(scripts/world/test_hero.gd), and which search engines are told to leave alone.

    python3 tools/test_link.py build/vercel build/vercel_test
"""
import os, shutil, sys


def main(src, out):
    shutil.rmtree(out, ignore_errors=True)
    shutil.copytree(src, out)
    page = os.path.join(out, "index.html")
    html = open(page).read()
    assert html.count("<title>") == 1 and html.count("</title>\n") == 1
    html = html.replace("<title>", "<title>TEST: ")
    html = html.replace("</title>\n", '</title>\n\t\t<meta name="robots" content="noindex">\n')
    switch = "window.testHero = { level: 0 };"
    assert html.count(switch) == 1
    html = html.replace(switch, "window.testHero = { level: 80 };")
    open(page, "w").write(html)


main(*sys.argv[1:3])
