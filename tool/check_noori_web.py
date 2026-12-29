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
if host=='--firebase':
    host='noor-prayer-times-dua.web.app'
    site=root/'build/noori-firebase/public'
    conf=json.loads((site.parent/'firebase.json').read_text())['hosting']
    assert conf['site']+'.web.app'==host and conf['public']=='public'
    association=json.loads((site/'.well-known/assetlinks.json').read_text())
    assert len(association)==1 and association[0]['relation']==['delegate_permission/common.handle_all_urls']
    target=association[0]['target']
    assert target['namespace']=='android_app' and target['package_name']=='com.azmain.islamic_app'
    certs=target['sha256_cert_fingerprints']
    assert len(set(certs))==len(certs)==6 and all(re.fullmatch('(?:[0-9A-F]{2}:){31}[0-9A-F]{2}',c) for c in certs)
    manifest=ElementTree.parse(root/'android/app/src/main/AndroidManifest.xml')
    ns='{http://schemas.android.com/apk/res/android}'
    filters=manifest.findall('.//activity/intent-filter[@'+ns+'autoVerify="true"]/data')
    assert {(f.get(ns+'host'),f.get(ns+'scheme'),f.get(ns+'pathPrefix')) for f in filters}=={(host,'https',f'/share/{l}/{k}/') for l in ['bn','en'] for k in ['quran','hadith','dua']}
    assert f"const nooriHost = '{host}'" in (root/'lib/core/services/content_links.dart').read_text()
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
