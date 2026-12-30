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
    editions = {'hi': ('hindi_omari', '1.1.5'), 'ur': ('urdu_junagarhi', '1.1.3'), 'id': ('indonesian_affairs', '1.0.1'), 'ms': ('ms.basmeih', '2012-09-07'), 'tr': ('turkish_rwwad', '1.0.4'), 'fr': ('french_rashid', '1.0.6')}
    meanings = {lang: [] for lang in editions}
    for name, expected in manifest.items():
        key = 'assets/data/' + name
        raw = archive.read(prefix+key) if archive else (root / key).read_bytes()
        if hashlib.sha256(raw).hexdigest() != expected:
            raise ValueError(f'Unexpected offline file: {key}. Review changes against the publisher.')
        if name[:2] in meanings and name[2] == '_':
            data = json.loads(gzip.decompress(raw))
            source, version = editions[name[:2]]
            if (data.get('source'), data.get('version')) != (source, version):
                raise ValueError(f'Unexpected source: {key}')
            for chapter, verses in data['text'].items():
                for i, (translation, note) in enumerate(verses,1):
                    if not translation.strip():
                        raise ValueError(f'Blank verse in {key}')
                    meanings[name[:2]].append((int(chapter),i))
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
    for language, keys in meanings.items():
        if sorted(keys) != sorted(numbers):
            raise ValueError(f'Verse keys differ for {language}')
    print(path or 'Sources', '114 chapters, 6236 verses, Bengali, English, Hindi, Urdu, Indonesian, Malay, Turkish and French package contents')
    if archive:
        archive.close()
if __name__ == '__main__':
    for path in sys.argv[1:] or [None]:
        check(path)
