"""Generate a private preview by default. See docs/SHARING.md."""
import argparse, gzip, json, re, shutil
from pathlib import Path
from html import escape as e
from urllib.parse import quote
from check_noori_package import check, root

parser = argparse.ArgumentParser()
parser.add_argument('--host',default='preview.invalid')
parser.add_argument('--certificate')
parser.add_argument('--configure',action='store_true')
parser.add_argument('--firebase',action='store_true',help='Package the Noori production site with the Play Console declaration')
args=parser.parse_args()
if args.firebase:
    if args.host!='preview.invalid' or args.configure or args.certificate:
        parser.error('Use --firebase alone')
    args.host='noor-prayer-times-dua.web.app'
host=args.host
if not re.fullmatch(r'([a-z0-9][a-z0-9-]*\.)+[a-z]{2,}',host):
    parser.error('Expected a hostname without a URL path')
if args.certificate and not re.fullmatch(r'([A-F0-9]{2}:){31}[A-F0-9]{2}',args.certificate):
    parser.error('Expected the Play app signing certificate SHA-256 fingerprint')
live=args.firebase or bool(args.certificate and not host.endswith('.invalid'))
if args.configure and not live:
    parser.error('Supply the verified HTTPS host and Play signing fingerprint')
check()
data=root/'assets/data'
out=root/'build'/'noori-web'/host
if args.firebase:
    out=root/'build/noori-firebase/public'
    if out.is_symlink():raise ValueError('Unexpected symlink')
    if out.exists():shutil.rmtree(out)
out.mkdir(exist_ok=True,parents=True)
web={} if args.firebase else json.loads((root/'build/web_data.json').read_text())
shutil.copyfile(root/'assets/images/noor_emerald_mosque.webp',out/'banner.webp')
base='https://'+host
links=[]
pkg='com.azmain.islamic_app'
store='https://play.google.com/store/apps/details?id='+pkg
(out/'style.css').write_text("""
body{max-width:760px;margin:auto;background:#062e24;color:#fff6e0;font:1.1rem/1.7 system-ui;padding:18px}
main{padding-bottom:12px}h2{font-size:1.25rem}footer{position:sticky;bottom:0;background:#062e24ed;border-top:1px solid #ffda8166;padding:10px 0;display:flex;justify-content:center;font-size:.95rem}header{background:linear-gradient(90deg,#03291e,transparent),url(/banner.webp) center/cover;padding:20px;border-radius:18px}
h1{max-width:70%;font-size:1.45rem;overflow-wrap:anywhere}a,h2,summary{color:#ffda81}a{display:inline-block;padding:6px}
article{border-bottom:1px solid #46755d;padding:14px 0;overflow-wrap:anywhere}p[lang=ar]{font:2rem/2 serif}
nav{display:flex;flex-wrap:wrap;justify-content:space-between}footer{margin:24px 0}footer a{background:#ffda81;padding:9px 16px;border-radius:24px;color:#062e24;margin:4px}section{overflow:auto}td,th{padding:6px;white-space:nowrap}tr:nth-child(even){background:#114432}input{display:block;width:96%;font:inherit;color:#fff6e0;padding:10px 2%;background:#123e31;border:1px solid #ffda8199;border-radius:10px;margin:14px 0}.directory a{display:block;border-bottom:1px solid #ffffff33;text-decoration:none;color:#fff6e0}.directory a:hover{color:#ffda81}.directory a[hidden]{display:none}small{white-space:pre-line}
""")
(out/'campaign.js').write_text("""
const filter=document.getElementById('filter');
if(filter)filter.addEventListener('input',()=>{
 const q=filter.value.trim().toLowerCase();
 for(const link of document.querySelectorAll('.directory a'))link.hidden=!link.textContent.toLowerCase().includes(q);
});
const campaign=new URLSearchParams(location.search).get('campaign');
if(campaign && /^[A-Za-z0-9_-]{1,48}$/.test(campaign)){
 const play=document.getElementById('play'),url=new URL(play.href);
 url.searchParams.set('referrer','utm_source=noori&utm_campaign='+campaign);
 play.href=url.href;
 for(const a of document.querySelectorAll('a[href^="/share/"]')){
  const target=new URL(a.href);target.searchParams.set('campaign',campaign);a.href=target.href;
 }
}
const app=document.getElementById('open');
if(app){
 if(/Android/i.test(navigator.userAgent)){
 const target=new URL(app.href);
 app.href='intent://'+target.host+target.pathname+'#Intent;scheme=https;package=com.azmain.islamic_app;S.browser_fallback_url='+encodeURIComponent(document.getElementById('play').href)+';end';
 }else{app.remove();}
}
""")
def path(lang,key):
    return f'/share/{lang}/{key}/' if key else f'/share/{lang}/'
def anchor(lang,key,title):
    return f'<a href="{path(lang,key)}">{e(title)}</a>'
def page(lang,key,title,body,summary='',app=True):
    relative=path(lang,key)
    url=base+relative
    other='en' if lang=='bn' else 'bn'
    folder=out/relative.lstrip('/')
    folder.mkdir(exist_ok=True,parents=True)
    links.append(url)
    meta=''.join(f'<link rel="alternate" hreflang="{l}" href="{base}{path(l,key)}">' for l in ['bn','en'])
    label='নূরীতে খুলুন' if lang=='bn' else 'Open in Noori'
    openbtn=f'<a id="open" href="{url}">{label}</a>' if app else ''
    title=e(title)
    desc=e(summary if summary and len(summary)<=170 else title)
    (folder/'index.html').write_text(f"""<!doctype html><html lang="{lang}"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>{title} | Noori</title>
<link rel="canonical" href="{url}">{meta}<meta name="description" content="{desc}">
<meta property="og:title" content="{title} | Noori"><meta property="og:description" content="{desc}">
<meta property="og:image" content="{base}/banner.webp"><meta property="og:url" content="{url}">
<link rel="stylesheet" href="/style.css"><nav>{anchor(lang,'','نُورِي · Noori')}{anchor(other,key,'বাংলা' if other=='bn' else 'English')}</nav>
<header><h1>{title}</h1></header><main>{body}</main>
<footer>{openbtn}<a id="play" href="{store}&amp;referrer={quote('utm_source=noori&utm_campaign=share',safe='')}">Google Play</a></footer>
<script src="/campaign.js"></script></html>""")
chapters={}
for file in data.glob('mushaf_*.json.gz'):
    chapters.update(json.load(gzip.open(file)))
for lang in ['bn','en']:
    bn=lang=='bn'
    hint='নাম, শহর বা রেফারেন্স খুঁজুন' if bn else 'Filter by name, city or reference'
    home=[f'<input type="search" aria-label="{hint}" placeholder="{hint}" id="filter"><div class="directory"><h2>{"কুরআন" if bn else "Quran"}</h2>']
    for n in range(1,115):
        chapter=chapters[str(n)]
        key=f'quran/{n}'
        title=f'{n}. '+(chapter['name_bn'] if bn else 'Surah '+chapter['name_ar'])
        home.append(anchor(lang,key,title))
        body=[]
        for v in chapter['verses']:
            a=v['number']
            verse=f'{key}/{a}'
            suffix='' if bn else '_en'
            text=v['translation'+suffix]
            notes=v.get('translation_notes'+suffix) or ''
            notes=e(notes)
            credit='ড. আবূ বকর মুহাম্মাদ যাকারিয়া · v1.1.1' if bn else 'Saheeh International · Noor International Center · v1.1.2'
            src='bengali_zakaria' if bn else 'english_saheeh'
            block=f"""<article><p lang="ar" dir="rtl">{e(v['arabic'])}</p><p>{e(text)}</p><small>{notes}</small>
<a href="https://quranenc.com/en/browse/{src}/{n}">QuranEnc · {credit}</a></article>"""
            page(lang,verse,f'{title} · {n}:{a}',block+anchor(lang,key,title),text)
            body.append(anchor(lang,verse,f'{n}:{a}')+block)
        page(lang,key,title,''.join(body))
    for kind in ['dua','hadith']:
        home.append('<h2>'+({'hadith':'হাদিস','dua':'দোয়া'}[kind] if bn else kind.title())+'</h2>')
        for r in json.loads((data/(kind+'.json')).read_text()):
            if r.get('verified') is not True:continue
            if not re.fullmatch('[a-z0-9-]+',r['id']):raise ValueError(r['id'])
            key=kind+'/'+r['id']
            title=(r.get('title_'+lang) or kind.title())+' · '+r['reference']
            meaning=r['bangla_translation' if bn else 'english_translation']
            body=f"""<article><p dir="rtl" lang="ar">{e(r['arabic_text'])}</p>
<p>{e(meaning)}</p><small>{e(r['source'])} · {e(r['reference'])} · {e(r.get('grade',''))}
{e(r.get('translation_source',''))} {e(r.get('recitation_note',''))}</small></article>"""
            if not r.get('license_note'):
                # Show the full cited Quran verse instead of an unattributed translation.
                _,chapter,ayah=r['id'].split('-')
                v=chapters[chapter]['verses'][int(ayah)-1]
                assert v['number']==int(ayah)
                meaning=v['translation'+suffix]
                label='সম্পূর্ণ আয়াত' if bn else 'Full verse'
                body=f'<article><p dir="rtl" lang="ar">{e(v["arabic"])}</p><p>{e(meaning)}</p><small>{e(v.get("translation_notes"+suffix) or "")}</small><a href="https://quranenc.com/en/browse/{src}/{chapter}">QuranEnc · {credit}</a></article>'+anchor(lang,f'quran/{chapter}/{ayah}',label)
            elif r['id'].startswith('deenone-'):
                # Publish a source reference until the upstream notice is available.
                title=('দোয়া' if bn else 'Dua')+' · '+r['reference']
                meaning='সম্পূর্ণ দোয়া নূরীতে পড়ুন।' if bn else 'Read the full dua in Noori.'
                body=f'<article>{e(r["source"])} · {e(r["reference"])}<p>{meaning}</p></article>'
            home.append(anchor(lang,key,title))
            page(lang,key,title,body,meaning)
    draft=root/'build/ramadan1448.json'
    if draft.exists() and not live and not args.firebase:
        district_links=[]
        name='রমজান ১৪৪৮' if bn else 'Ramadan 1448'
        for ident,district in json.loads(draft.read_text()).items():
            assert re.fullmatch('[a-z0-9_-]+',ident)
            title=district[lang]+' · '+name
            key='ramadan/'+ident
            district_links.append(anchor(lang,key,title))
            headers=['তারিখ','সেহরি শেষ','ইফতার'] if bn else ['Date','Suhoor ends','Iftar']
            note='খসড়া। স্থানীয় সময়সূচি ও চাঁদ দেখার ঘোষণা যাচাই করুন।' if bn else 'Draft. Check local timings and moon sighting.'
            table='<tr>'+''.join(f'<th>{v}</th>' for v in headers)+'</tr>'
            for row in district['rows']:
                table+='<tr>'+''.join(f'<td>{e(v)}</td>' for v in row)+'</tr>'
            page(lang,key,title,f'<p>{note}</p><p>Karachi · Asia/Dhaka · 24h</p><table>{table}</table>'+anchor(lang,'ramadan',name),app=False)
        page(lang,'ramadan',name,'<div class="directory">'+''.join(district_links)+'</div>',app=False)
        home.append(anchor(lang,'ramadan',name))
    if args.firebase:
        name='রমজানে নূরী' if bn else 'Ramadan with Noori'
        intro=('হোমে নিজের শহর বেছে নিন। আরও থেকে রমজান কর্নার খুলুন। সেহরি ও ইফতারের সময় স্থানীয় সময়সূচির সঙ্গে এবং তারিখ চাঁদ দেখার ঘোষণার সঙ্গে মিলিয়ে নিন।' if bn else 'Select your city on Home and open Ramadan Corner from More. Check times against your local calendar and dates against the moon sighting announcement.')
        reading='আজকের পাঠ' if bn else 'Reading for today'
        body=f'<p>{intro}</p><h2>{reading}</h2>'+anchor(lang,'quran/2/185','২:১৮৫' if bn else '2:185')+anchor(lang,'quran/97','সূরা আল-কদর' if bn else 'Al-Qadr')
        page(lang,'ramadan',name,body,intro,app=False)
        home.insert(1,anchor(lang,'ramadan',name))
        page(lang,'','নূরী' if bn else 'Noori',' '.join(home)+'</div>',app=False)
        continue
    home.append('<h2>'+('শিক্ষা' if bn else 'Guides')+'</h2>')
    for name,g in web['guides'].items():
        key='guide/'+name
        home.append(anchor(lang,key,g[lang]))
        entries=[]
        for row in g['entries']:
            heading,text=row[lang]
            src=''.join(f'<a href="{e(u)}">{e(t)}</a>' for t,u in row['sources'] if u.startswith('https://'))
            entries.append(f'<article><h2>{e(heading)}</h2>{e(text)}<br>{src}</article>')
        page(lang,key,g[lang],''.join(entries),app=False)
    home.append('<h2>'+('নামাজের সময়' if bn else 'Prayer times')+'</h2>')
    for ident,c in web['cities'].items():
        key='times/'+ident
        title=c[lang]+(' · নামাজের সময়' if bn else ' · Prayer times')
        home.append(anchor(lang,key,title))
        names=('তারিখ ফজর সূর্যোদয় যোহর আসর মাগরিব এশা' if bn else 'Date Fajr Sunrise Dhuhr Asr Maghrib Isha').split()
        table='<tr>'+''.join(f'<th>{x}</th>' for x in names)+'</tr>'
        for row in c['rows']:
            table+='<tr>'+''.join(f'<td>{e(v)}</td>' for v in row)+'</tr>'
        page(lang,key,title,f"""<p>{c['country']} · {e(c['zone'])} · {c['method']} · Asr {'Hanafi' if c['hanafi'] else 'standard'}</p>
<section><table>{table}</table></section><small>GeoNames CC BY 4.0 · <a href="https://www.geonames.org/">GeoNames</a></small>""",app=False)
    page(lang,'','নূরী' if bn else 'Noori',' '.join(home)+'</div>',app=False)
if len(set(links))!=len(links):raise ValueError('Duplicate page')
(out/'index.html').write_text('<meta charset="utf-8"><link rel="stylesheet" href="/style.css"><h1>Noori</h1>'+anchor('bn','','বাংলা')+anchor('en','','English'))
(out/'sitemap.xml').write_text('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'+''.join(f'<url><loc>{u}</loc></url>' for u in links)+'</urlset>')
(out/'robots.txt').write_text('User-agent: *\n'+('Allow: /\nSitemap: '+base+'/sitemap.xml' if live else 'Disallow: /'))
if args.firebase:
    cfg=root/'hosting'
    shutil.copyfile(cfg/'firebase.json',out.parent/'firebase.json')
    shutil.copyfile(cfg/'index.html',out/'index.html')
    shutil.copyfile(out/'banner.webp',out/'cover.webp')
    (out/'.well-known').mkdir()
    shutil.copyfile(cfg/'assetlinks.json',out/'.well-known/assetlinks.json')
elif live:
    (out/'.well-known').mkdir(exist_ok=True)
    (out/'.well-known/assetlinks.json').write_text(json.dumps([{'relation':['delegate_permission/common.handle_all_urls'],'target':{'namespace':'android_app','package_name':pkg,'sha256_cert_fingerprints':[args.certificate]}}]))
if args.configure:
    manifest=root/'android/app/src/main/AndroidManifest.xml'
    dart=root/'lib/core/services/content_links.dart'
    original=manifest.read_text()
    if 'flutter_deeplinking_enabled' in original or "const nooriHost = '';" not in dart.read_text():
        parser.error('Existing configuration. Review before replacing.')
    filters='<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />'
    for lang in ['bn','en']:
        for kind in ['quran','dua','hadith']:
            filters+=f"""
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="{host}" android:pathPrefix="/share/{lang}/{kind}/" />
            </intent-filter>"""
    manifest.write_text(original.replace('</activity>',filters+'\n        </activity>',1))
    dart.write_text(dart.read_text().replace("const nooriHost = '';",f"const nooriHost = '{host}';"))
print(len(links),'pages in',out)
