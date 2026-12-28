"""Write the human and machine readable provenance of the current grounds.

Invoke after building the city, so the counts reflect clipped driving surfaces
and not an overlay that was dropped in favour of newer, on-site photographs.
"""
from pathlib import Path
from collections import Counter
import json
from urllib.parse import urlparse
import math
import re
import sys
import argparse

P=Path(__file__).resolve().parent
D=P.parent/'data'
ORIGIN=(54.6066,52.4459)

FRONT='https://commons.wikimedia.org/wiki/File:Лениногорск,_жилой_дом_-_улица_Осипенко,_5_(1).jpg'
WALL='https://commons.wikimedia.org/wiki/File:Лениногорск,_жилой_дом_-_улица_Осипенко,_5_(2).jpg'
PLATE='https://commons.wikimedia.org/wiki/File:Лениногорск,_жилой_дом_-_улица_Осипенко,_5_(4).jpg'
LINK_NAMES={'dvor.tatar':'Наш двор','www.google.com':'сверху','www.arcgis.com':'ортофото',
            'www.openstreetmap.org':'карта','yandex.com':'с улицы'}
ALLOWED=set(LINK_NAMES)|{'storage.yandexcloud.net','commons.wikimedia.org'}

def sources(key,row):
    links={}
    extra=[]
    for url in row['refs']:
        u=urlparse(url)
        if u.hostname in ('mt1.google.com','server.arcgisonline.com'):continue
        assert u.hostname in ALLOWED and u.scheme=='https' and u.username is None, (key,u.hostname)
        assert not re.search(r'signature|apikey|access_token|x-amz-|auth|/private|[\r\n<>]',url,re.I),key
        if u.hostname=='storage.yandexcloud.net':
            assert not u.query and u.path.endswith(('.pdf','.PDF','.html')),(key,u.path)
            extra.append(url.replace('.net:443/','.net/'))
            continue
        label=LINK_NAMES[u.hostname]
        n=1
        while label in links:
            n+=1
            label=f'{LINK_NAMES[u.hostname]} {n}'
        links[label]=url
    if row['year']:
        assert str(row['code']) in links['Наш двор'] and len(extra)==2,key
        links['план'],links['перечень']=extra
    if 'сверху' not in links:
        xx,zz=zip(*row['boundary'])
        lat=ORIGIN[0]-sum(zz)/len(zz)/111200
        lon=ORIGIN[1]+sum(xx)/len(xx)/111320/math.cos(math.radians(ORIGIN[0]))
        links['сверху']=f'https://www.google.com/maps/@{lat:.6f},{lon:.6f},19z/data=!3m1!1e3'
    if key=='8587':
        links.update({'подъезд':FRONT,'торец':WALL,'панно':PLATE})
    order=['Наш двор','план','перечень']
    return dict(sorted(links.items(),key=lambda p: order.index(p[0]) if p[0] in order else len(order)))

def summary(row,key):
    if key=='8587':
        return ('Конфигурация площадки, детские качели и вход в дом № 5 взяты с фотографий 2026 года. '
                'На плане 2020 года площадки и лавочки расположены иначе. '
                'Для домов Шашина, 4 и Куйбышева, 7 использованы проезды с плана и расположение машин со снимка сверху. '
                'Угловой дом имеет два адреса в поиске, Шашина, 2 и Осипенко, 9.')
    s=row.get('note','').strip()
    s=re.sub(r'[\t\n\r|]+',' ',s).replace(';',',').replace(': ',' — ')
    return s

def doc():
    items=json.loads((D/'yards.json').read_bytes())
    totals=Counter(s[-1] for s in items['slots'])
    fixtures=Counter(s[-1] for s in items['items'])
    sites={}
    for path in sorted(P.glob('yards_*.json')):
        for k,r in json.loads(path.read_bytes()).items():
            assert k not in sites and k in items['ids'],k
            sites[k]={'project':str(r['code']) if r['year'] else None,
                      'address':re.sub(r'\s*;\s*',' · ',r['address'].strip()),
                      'year':int(r['year']) or None,'anchors':r.get('anchors',[]),
                      'fittings':fixtures[k],'parking':totals[k],'note':summary(r,k),'sources':sources(k,r)}
    assert set(sites)==set(items['ids'])
    ordered=sorted(sites.items(),key=lambda p: p[1]['address'].replace('ё','е').casefold())
    data=json.dumps(dict(ordered),ensure_ascii=False,indent=2)+'\n'
    docs=sum(x['year'] is not None for x in sites.values())
    years=[q['year'] for q in sites.values()if q['year']]
    lines=['# Дворы Лениногорска','',
        f'Проверено {len(sites)} участков. Для {docs} использованы материалы программы '
        f'[«Наш двор»](https://dvor.tatar/map/) за {min(years)}–{max(years)} годы. '
        'Площадку у Энгельса, 5А восстановили отдельно по четырём уличным кадрам и снимку сверху.','',
        'Схемы совмещены с контурами домов. По ним проложены тротуары и подъезды для машин, '
        'выделены газоны и игровые зоны. В описании каждого участка указано, что видно на снимках. '
        'Ссылка «сверху» открывает место на карте. Дата доступного на ней снимка может измениться.','',
        '**Проект и состояние на местности могут различаться.** Точные цвета, износ оборудования и высота растений '
        'в большей части дворов оценены приблизительно. Даже на хорошем снимке сверху не видно, '
        'куда развёрнута скамья под деревом. Направление выбрано так, чтобы перед сиденьем было место для прохода.','',
        f'В подготовленных схемах {sum(totals.values())} мест для машин и {sum(fixtures.values())} объектов. '
        'В таблице учтены скамейки, фонари, урны, горки и другое дворовое оборудование после привязки и обрезки плана. '
        'Зелёные насаждения, ограды и штучные модели Осипенко сюда не входят. '
        'При сборке игры дубли и препятствия на пути персонажа дополнительно отбрасываются. '
        'Занята только часть парковочных мест.','',
        '## Осипенко, 5','',
        f'На [снимке дома со двора](<{FRONT}>) видна красная антенна МТС на стене. '
        'Она закреплена выше козырька. Объявления приклеены на левом откосе входа. '
        'Положение дверной ручки и небольшой таблички восстановлено приблизительно. '
        'Фотографии здесь служат для сверки. В игру входят трёхмерные модели и материалы.','',
        '## Источники и расхождения по адресам','',
        '| Адреса участка | Год проекта | Объекты | Машино-места | Основание | Что удалось проверить |',
        '| --- | --- | ---: | ---: | --- | --- |']
    for key,r in ordered:
        links=' · '.join(f'[{label}](<{url}>)'for label,url in r['sources'].items())
        lines.append(' | '.join(['',r['address'],str(r['year'] or '—'),str(r['fittings']),
                                 str(r['parking']),links,r['note'],'']).strip())
    return [(P.parent/'docs/yards.md','\n'.join(lines)+'\n'),(D/'src/yard_sources.json',data)]


if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('--update',action='store_true')
    write=args.parse_args().update
    for target,contents in doc():
        if write:target.write_text(contents,encoding='utf8',newline='\n')
        elif not target.exists()or target.read_text('utf8')!=contents:
            sys.exit(f'{target.name} requires --update')
        print('Checked',target.name,len(contents))
