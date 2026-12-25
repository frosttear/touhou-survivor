"""Share the pre-engine loading screen between Pages and single-file exports."""
from pathlib import Path

TEMPLATES = Path(__file__).parent / "web"


def loading_screen(html, background):
    start = html.index('<div id="status">')
    end = html.index('<script src="index.js"></script>', start)
    screen = (TEMPLATES / "loading.html").read_text()
    return html[:start] + screen.replace('url("lake.webp")', f'url("{background}")') + html[end:]
