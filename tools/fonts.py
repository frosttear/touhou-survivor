"""Rebuild CJK font subsets from local Noto CJK collections with fontTools."""
from pathlib import Path
from fontTools import subset
from sys import argv

root = Path(__file__).resolve().parents[1]
directory = Path(argv[1]) if len(argv) > 1 else Path('/usr/share/fonts/opentype/noto')
text = ''.join(p.read_text() for p in root.glob('*.gd'))
for family, weight in [('Sans', 'Regular'), ('Serif', 'Bold')]:
    source = directory / f'Noto{family}CJK-{weight}.ttc'
    target = root / 'assets' / f'{family}.otf'
    subset.main([str(source), '--font-number=2', '--text='+text, '--unicodes=U+0020-007E',
                 '--output-file='+str(target)])
