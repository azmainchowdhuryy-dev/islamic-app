"""Check static pages without any live service or indexing."""
from pathlib import Path
from urllib.parse import urlsplit
from xml.etree import ElementTree
import re
import sys
import json

root = Path(__file__).resolve().parents[1]
host = sys.argv[1] if len(sys.argv)>1 else 'preview.invalid'
site = root/'build/noori-web'/host
urls = [el.text for el in ElementTree.parse(site/'sitemap.xml').iterfind('.//{*}loc')]
routes = {urlsplit(url).path for url in urls}
assert len(urls) == len(routes)
assert len(routes) == len(list(site.glob('share/**/index.html')))
assert sum('/quran/' in route for route in routes)==2*(114+6236)
for url in urls:
    parts=urlsplit(url)
    assert parts.hostname==host and parts.scheme=='https'
    html=(site/parts.path.lstrip('/')/'index.html').read_text()
    assert f'rel="canonical" href="{url}"' in html and f'property="og:url" content="{url}"' in html
    assert 'id="play"' in html and 'utm_campaign' in html
    assert html.count('hreflang=')==2
    for ref in re.findall('href="([^"]+)"',html):
        link=urlsplit(ref)
        if link.path.startswith('/share/') and link.hostname in (None,host):
            assert link.path in routes, (url,ref)
for kind in ['hadith','dua']:
    for item in json.loads((root/f'assets/data/{kind}.json').read_text()):
        for lang in ('bn','en'):
            assert (f'/share/{lang}/{kind}/{item["id"]}/' in routes)==item['verified']
if host=='preview.invalid':
    assert 'Disallow: /' in (site/'robots.txt').read_text()
print(len(routes),'unique locations, both language alternatives, store links, OG, internal paths OK')
