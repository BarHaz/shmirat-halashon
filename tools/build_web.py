"""Inline the fonts, the leather texture and the letter pe, so the page needs nothing from outside."""
import base64, hashlib, os, re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
b64 = lambda f: base64.b64encode(open(f'{R}/web/{f}', 'rb').read()).decode()
css = ''
for sub, rng in (('hebrew', 'U+0307-0308,U+0590-05FF,U+200C-2010,U+20AA,U+25CC,U+FB1D-FB4F'), ('latin', 'U+0000-00FF,U+2000-206F')):
    for w in (500, 700, 900):
        css += f'@font-face{{font-family:Sefer;font-weight:{w};src:url(data:font/woff2;base64,{b64(f"noto/package/files/noto-serif-hebrew-{sub}-{w}-normal.woff2")}) format("woff2");unicode-range:{rng}}}\n'
h = open(f'{R}/web/index.src.html', encoding='utf-8').read()
h = h.replace('/*FONTS*/', css).replace('/*TEX*/', 'data:image/webp;base64,' + b64('leather.webp')).replace('/*PEH*/', open(f'{R}/web/peh.txt').read())
scripts = re.findall(r'<script>(.*?)</script>', h, re.S)
hashes = ' '.join("'sha256-" + base64.b64encode(hashlib.sha256(x.encode()).digest()).decode() + "'" for x in scripts)
csp = f"default-src 'none'; script-src file: {hashes}; style-src 'unsafe-inline'; font-src data:; img-src data:; base-uri 'none'; form-action 'none'"
h = h.replace('<meta charset="utf-8">', f'<meta charset="utf-8">\n<meta http-equiv="Content-Security-Policy" content="{csp}">', 1)
open(f'{R}/app/assets/index.html', 'w', encoding='utf-8').write(h)
