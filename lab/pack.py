"""Create a single portable file, no build dependencies."""
from pathlib import Path
import sys

root = Path(__file__).parent
html = (root / 'index.html').read_text(encoding='utf8')
for src in ('fixture.js', 'model.js', 'lab.js'):
    html = html.replace(f'<script src="{src}"></script>',
                        '<script>\n'+(root / src).read_text(encoding='utf8')+'</script>')
Path(sys.argv[1]).write_text(html, encoding='utf8')
