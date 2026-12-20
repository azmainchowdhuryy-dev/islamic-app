"""Run at source, APK or AAB level. Compare the actual packaged files with approved data."""
import gzip
import hashlib
import json
from pathlib import Path
import sys
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
manifest = json.loads((root / 'tool/noori_offline_files.json').read_text())
def check(path=None):
    archive = ZipFile(path) if path else None
    prefix = ('base/' if path and path.endswith('.aab') else '') + 'assets/flutter_assets/'
    numbers = []
    for name, expected in manifest.items():
        key = 'assets/data/' + name
        raw = archive.read(prefix+key) if archive else (root / key).read_bytes()
        if hashlib.sha256(raw).hexdigest() != expected:
            raise ValueError(f'Unexpected offline file: {key}. Review changes against the publisher.')
        if name.startswith('mushaf_'):
            data = json.loads(gzip.decompress(raw))
            for num, chapter in data.items():
                if chapter['number'] != int(num) or chapter['ayah_count'] != len(chapter['verses']):
                    raise ValueError(f'Chapter index {num}')
                for i, item in enumerate(chapter['verses'],1):
                    if item['number'] != i or not all(item[k].strip() for k in ('arabic','translation','translation_en')):
                        raise ValueError(f'Incomplete {num}:{i}')
                    numbers.append((int(num),i))
    if len(set(numbers)) != 6236 or len(numbers) != 6236 or {n for n,_ in numbers} != set(range(1,115)):
        raise ValueError('Unexpected number of verses')
    print(path or 'Sources', '114 chapters, 6236 verses and verified package contents')
    if archive:
        archive.close()
if __name__ == '__main__':
    for path in sys.argv[1:] or [None]:
        check(path)
