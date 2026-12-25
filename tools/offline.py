"""Bundle the single-threaded Godot 4.6.1 Web export for desktop browsers."""
from pathlib import Path
import base64
import gzip
from html import escape
import json

from loading import loading_screen, TEMPLATES

root = Path(__file__).resolve().parents[1] / 'build'
web = root / 'web'

def data(name, compress=False):
    raw = (web / name).read_bytes()
    if compress:
        raw = gzip.compress(raw, compresslevel=6, mtime=0)
    return base64.b64encode(raw).decode()

html = (web / 'index.html').read_text().replace('lang="en"', 'lang="zh-CN"')
notices = "\n".join((root.parent / "assets" / filename).read_text()
                    for filename in ("Engine-Licenses.txt", "OFL.txt"))
html = html.replace("</body>", "<pre hidden>" + escape(notices) + "</pre></body>")
background = base64.b64encode((TEMPLATES / "lake.webp").read_bytes()).decode()
html = loading_screen(html, "data:image/webp;base64," + background)
html = html.replace("setStatusMode('progress');", """setStatusMode('progress');
        document.getElementById('lake-phase').textContent = '正在解压离线资源…';""")
for name in ('index.icon.png', 'index.apple-touch-icon.png'):
    html = html.replace(f'"{name}"', f'"data:image/png;base64,{data(name)}"')

js = (web / 'index.js').read_text()
# The PWA update API rejects file:// URLs, which have no registration.
js = js.replace('"serviceWorker"in navigator', 'location.protocol!=="file:"&&"serviceWorker"in navigator')
assert 'return fetch(file).then' in js
js = js.replace('return fetch(file).then', 'return loadEmbedded(file).then')
for suffix in ('audio.worklet.js', 'audio.position.worklet.js'):
    js = js.replace('`${loadPath}.' + suffix + '`', '"data:text/javascript;base64,' + data('index.' + suffix) + '"')
payload = {name: data(name, True) for name in ('index.pck','index.wasm')}
loader = 'const archive=' + json.dumps(payload) + ';' + """
async function loadEmbedded(name) {
    const bytes = Uint8Array.from(atob(archive[name]), c=>c.charCodeAt(0));
    const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
    const type = name.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream';
    return new Response(stream, {headers: {'Content-Type':type}});
}
"""
html = html.replace('<script src="index.js"></script>', '<script>' + loader + js + '</script>')
(root/'mist-lake.html').write_text(html)
