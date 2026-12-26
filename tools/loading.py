"""Share the pre-engine loading screen between Pages and single-file exports."""
from pathlib import Path

TEMPLATES = Path(__file__).parent / "web"


def loading_screen(html, background):
    # Both packaged builds size the backing buffer from the visible mobile viewport.
    html = html.replace('"canvasResizePolicy":2', '"canvasResizePolicy":0')
    html = html.replace('user-scalable=no, initial-scale=1.0', 'user-scalable=no, initial-scale=1.0, maximum-scale=1.0')
    html = html.replace('</canvas>', '</canvas>\n' + (TEMPLATES / "viewport.html").read_text(), 1)
    start = html.index('<div id="status">')
    end = html.index('<script src="index.js"></script>', start)
    screen = (TEMPLATES / "loading.html").read_text()
    return html[:start] + screen.replace('url("lake.webp")', f'url("{background}")') + html[end:]
