"""Run with Python 3.10+. The cache contains only public, hash-pinned inputs."""
from pathlib import Path
from collections import Counter
import json, hashlib, re, zipfile, urllib.request, unicodedata

root = Path(__file__).resolve().parent
cache = root / 'cache'
cache.mkdir(exist_ok=True)
rev = '0d1d3410bec90bd4098a7c72de820543cb4f707c'
version = '3.6.2%2B20261215195728'
levels = ['N1','N2','N3']
hashes = ['09325eb676ec26044e9019afb5ddd460a394a0d8cb51b0b34d30d03124c131ff',
          '4c7053d1b61f71ca4004252cafdf89439c65531900e7bab6c53078802acf3c5b',
          '17ca6bcbba9d212c3c9d38c38cecc2adef0fd8718cb7157bb48dd9d3a1724948']

def source(name, url, digest):
    p = cache / name
    if not p.exists():
        urllib.request.urlretrieve(url, p)
    if hashlib.sha256(p.read_bytes()).hexdigest() != digest:
        raise ValueError(name)
    return p

def save(path, value):
    path.write_text(value + '\n', encoding='utf8', newline='\n')

def dump(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':'))

def han(s):
    return any(unicodedata.name(c,'').startswith(('CJK UNIFIED IDEOGRAPH','CJK COMPATIBILITY IDEOGRAPH')) for c in s)

def applies(item, key, value):
    return '*' in item[key] or value in item[key]

stats = {l:Counter() for l in levels}
items, rejected, pending = {}, [], []
for level, digest in reversed(list(zip(levels,hashes))):
    name = level.lower()+'.json'
    path = source(name, f'https://raw.githubusercontent.com/evanclan/OpenJLPT/{rev}/data/json/vocab/{name}', digest)
    for r in json.loads(path.read_bytes()):
        assert r['level'] == level
        count = stats[level]
        count['raw'] += 1
        key = tuple(unicodedata.normalize('NFC',r[k].strip()) for k in ('word','reading'))
        if not han(key[0]):
            count['kana'] += 1
            rejected.append([level,*key,'no Han'])
        elif key in items:
            count['dup'] += 1
            rejected.append([level,*key,'duplicate of '+items[key]['level']])
        else:
            items[key] = r

ids = {str(r.get('jmdict_id')) for r in items.values()}
jm = source('jm.zip', f'https://github.com/scriptin/jmdict-simplified/releases/download/{version}/jmdict-eng-{version}.json.zip',
            '33e3d534d8d00eb3fafc3092c42d6fc89007ab6c7fc1d287e951bea7e2692ce2')
entries = {}
with zipfile.ZipFile(jm).open('jmdict-eng-3.6.2.json') as f:
    for line in f:
        if line.startswith(b'{"id"') and line.split(b'"',4)[3].decode() in ids:
            e = json.loads(line.rstrip(b',\r\n '))
            entries[e['id']] = e

valid = {}
for (w,k),r in items.items():
    level = r['level']
    jid = str(r.get('jmdict_id'))
    e = entries.get(jid)
    reason = None
    if not e or not any(x['text']==w for x in e['kanji']):
        reason = 'ID/字形未匹配'
    elif not any(x['text']==k and applies(x,'appliesToKanji',w) for x in e['kana']):
        reason = '读音未匹配'
    else:
        senses = [(s['partOfSpeech'],[g['text'] for g in s['gloss']]) for s in e['sense']
                  if applies(s,'appliesToKanji',w) and applies(s,'appliesToKana',k)
                  and s['gloss'] and set(s['partOfSpeech']).intersection(r.get('pos',[]))]
        if senses:
            valid[w,k] = (level,jid,senses)
            stats[level]['valid'] += 1
        else:
            reason = '词性或义项待核'
    if reason:
        pending.append([level,w,k,jid,reason])

pairs = []
used = set()
for line in (root/'phrases.txt').read_text('utf8').splitlines():
    if not line.strip() or line.startswith('#'):
        continue
    w,k,zh,phrase,reading,translation,gloss = line.split()
    if (w,k) not in valid:
        raise ValueError((w,k))
    level,jid,senses = valid[w,k]
    matches = [(p,g) for p,g in senses if any(gloss.lower() in t.lower() for t in g)]
    if not matches:
        raise ValueError((w,k,gloss))
    assert phrase.count('*') == reading.count('*') == 1 and (w,k) not in used
    for part, sound in zip(phrase.split('*'), reading.split('*')):
        pattern = ''.join('[ぁ-ゖー]+' if han(c) else chr(ord(c)-96) if 'ァ'<=c<='ヶ' else re.escape(c) for c in part)
        assert re.fullmatch(pattern, sound), (part,sound)
    phrase, reading = phrase.replace('*',w), reading.replace('*',k)
    assert len(phrase)>len(w) and re.fullmatch('[ぁ-ゖー]+',reading)
    assert len(phrase)<=15 and len(reading)<=24
    used.add((w,k))
    uid = 'ja:'+w+':'+k
    def card(suffix,category,text,kana,meaning):
        return dict(id=uid+suffix,category=category,text=text,reading=kana,meaning=meaning)
    pairs.append(dict(id=uid,level=level,word=card('','kanji',w,k,zh),
                      phrase=card('/p','phrase',phrase,reading,translation),
                      pos=matches[0][0],sense=matches[0][1],wordSource='OpenJLPT/JMdict:'+jid,
                      phraseSource='user+Codex' if w in '把握 負担 促す 補う 著しい 伴う'.split() else 'Codex',
                      status='dictionary-matched/AI-reviewed'))
    stats[level]['pairs'] += 1
for (w,k),(level,jid,_) in valid.items():
    if (w,k) not in used:
        pending.append([level,w,k,jid,'搭配及中译待复核'])
for level in levels:
    c = stats[level]
    c['cards'] = c['pairs']*2
    c['pending'] = sum(r[0]==level for r in pending)
    assert c['raw']==c['dup']+c['kana']+c['pending']+c['pairs']
assert len({p['phrase']['text'] for p in pairs}) == len(pairs)
assert len({p[k]['id'] for p in pairs for k in ('word','phrase')}) == 2*len(pairs)
print(stats)
assert len({p['id'] for p in pairs}) == len(pairs)
save(root/'pending.jsonl','\n'.join(map(dump,sorted(pending))))
save(root/'excluded.jsonl','\n'.join(map(dump,sorted(rejected))))
save(root.parent/'pairs.json','[\n'+',\n'.join(map(dump,pairs))+'\n]')
rows = ['| 统计项目 | N1 | N2 | N3 | 合计 |','|---|---:|---:|---:|---:|']
for label,key in zip('原始词汇 排除非汉字 重复 有效汉字词 有效搭配 正式学习组 正式卡片 待复核'.split(),
                     'raw kana dup valid pairs pairs cards pending'.split()):
    nums = [stats[l][key] for l in levels]
    rows.append('| '+' | '.join(map(str,[label,*nums,sum(nums)]))+' |')
save(root/'counts.md','\n'.join(rows))
