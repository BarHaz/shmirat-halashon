"""Merge the original text (data/source.json) with the short wordings (data/halachot_*.txt)."""
import json, re, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
src = dict(json.load(open(f'{R}/data/source.json', encoding='utf-8')))
def num(n):
    if n in (15, 16): return 'טו' if n == 15 else 'טז'
    return ('י' if n >= 10 else '') + ['', *'אבגדהוזחט'][n % 10]
def clean(s):
    s = re.sub(r'<br\s*/?>', '\n', s); s = re.sub(r'<[^>]+>', '', s)
    s = re.sub(r'\([א-ת]{1,2}\)\s*', '', s)          # footnote markers of Be'er Mayim Chaim
    return re.sub(r'[ \t]+', ' ', re.sub(r'\s*\n\s*', '\n', s)).strip()
PART = {'L': 'הלכות לשון הרע', 'R': 'הלכות רכילות'}
items = []
for f in ('a', 'b'):
    for line in open(f'{R}/data/halachot_{f}.txt', encoding='utf-8'):
        p = line.rstrip('\n').split('|')
        sid, flag, short, ex = p[:4]; note = p[4] if len(p) > 4 else ''
        part, k, s = sid[0], *map(int, sid[1:].split('.'))
        items.append(dict(id=sid, p=part, k=k, s=s, ref=f'{PART[part]}, כלל {num(k)}, סעיף {num(s)}',
                          short=short, ex=ex, note=note, rav=flag == 'R', src=clean(src[sid])))
REF = json.load(open(f'{R}/data/refs.json', encoding='utf-8')); REF.pop('_', None)
BI = json.load(open(f'{R}/data/biur.json', encoding='utf-8'))
want = [i for i in src if not i.endswith('.0')]
assert [i['id'] for i in items] == want, 'mismatch with source'
assert len({i['short'] for i in items}) == len(items), 'duplicate wording'
assert all(i['short'] and i['ex'] and i['src'] for i in items)
ids = [i['id'] for i in items]
for i in items:
    if i['id'] in REF: i['see'] = [ids.index(t) for t in REF[i['id']]]
    if i['id'] in BI: i['bi'] = BI[i['id']]
assert set(REF) <= set(ids) and set(BI) <= set(ids)
open(f'{R}/app/assets/data.js', 'w', encoding='utf-8').write('window.DATA=' + json.dumps(items, ensure_ascii=False, separators=(',', ':')))
T = json.load(open(f'{R}/data/tools.json', encoding='utf-8'))
for c in T['checks']: c['ref'] = ids.index(c['ref'])
for t in T['terms']: t[2] = ids.index(t[2])
open(f'{R}/app/assets/tools.js', 'w', encoding='utf-8').write('window.TOOLS=' + json.dumps(T, ensure_ascii=False, separators=(',', ':')))
print(len(items), 'halachot; longest short =', max(len(i['short']) for i in items), '; rav =', sum(i['rav'] for i in items), '; links =', sum('see' in i for i in items), '; biur =', sum('bi' in i for i in items))
