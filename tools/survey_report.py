"""Audit building joins and produce the street-by-street source index.
The shipped file contains public map views only, never raw image query strings.
"""
from pathlib import Path
from collections import Counter, defaultdict
from urllib.parse import urlparse
import json
import re
import sys
import numpy as np
from shapely import Polygon, STRtree, area, intersection, make_valid

import street_survey as survey
from geodesy import LAT, LON, KX, KZ

ROOT=Path(__file__).resolve().parents[1]
PAN=ROOT/'build/refs/pan'
NAME={'300-летия Кузбаса':'улица 300-летия Кузбасса'}
KUZBASS='https://kuzbass85.ru/wp-content/uploads/2021/06/kuzbass-17-iyunya-2021.pdf#page=3'


def source_list(row):
    refs=list(row.get('refs',[]))
    for b in row.get('buildings',{}).values():
        if b.get('ref'):refs.append(b['ref'])
    if row['name'] in NAME:refs.append(KUZBASS)
    return list(dict.fromkeys(refs))


def links(rows):
    by_key=json.loads(survey.LINKS.read_bytes()) if survey.LINKS.exists() else {}
    output={}
    for row in rows.values():
        for key in source_list(row):
            if key in output or not key.startswith('pan:'):continue
            if not re.fullmatch(r'pan:[a-zA-Z0-9а-яА-ЯёЁ._-]+',key):raise ValueError(key)
            ref=by_key.get(key)
            path=PAN/(key[4:]+'.json')
            if path.exists():
                obj=json.loads(path.read_bytes())
                ref=obj.get('view')
            if not (ref and survey.direct(ref)):raise ValueError(('no public view',key))
            parsed=urlparse(ref)
            if (parsed.scheme!='https' or parsed.netloc not in ('yandex.com','yandex.ru') or
                not parsed.path.startswith('/maps/') or 'panorama' not in parsed.query):
                raise ValueError(('unexpected address',key))
            output[key]=ref
    packed=json.dumps(output,indent=2,ensure_ascii=False,sort_keys=True)+'\n'
    if '--update' in sys.argv:survey.LINKS.write_text(packed,encoding='utf-8')
    elif output!=by_key:raise ValueError('Run survey_report.py --update with local view metadata')
    return output


def audit(houses):
    keys=[h['id'] for h in houses]
    if len(set(keys))!=len(keys):raise ValueError('Duplicate building IDs')
    if any(not np.isfinite(h['y']) or min(h['rect'][2:4])<=0 for h in houses):
        raise ValueError('Invalid building height or footprint')
    shapes=make_valid(np.array([Polygon(survey.footprint(h)) for h in houses]))
    added=np.flatnonzero(np.asarray(keys)<0)
    a,b=STRtree(shapes).query(shapes[added],predicate='intersects')
    a=added[a]
    both=(a!=b)
    a,b=a[both],b[both]
    sizes=area(intersection(shapes[a],shapes[b]))
    overlap=[(keys[i],keys[j],float(n)) for i,j,n in zip(a,b,sizes) if n>.1]
    if overlap:raise ValueError(('Overlapping added footprints in square metres',overlap[:16]))
    print(len(keys),'buildings,',len(added),'infill,',len(overlap),'conflicts')
    return len(added)


def title(row):
    return NAME.get(row['name'],row['name'])


def field(s):
    return ' '.join(s.split()).replace('|','&#124;')


def citation(key,urls,index):
    host=urlparse(key).netloc
    if key.startswith("pan:"):label="Панорама"
    elif "arcgis" in host or "google" in host:label="Снимок сверху"
    elif host.startswith("yandex."):label="Карта"
    elif key==KUZBASS:label='Название'
    else:label=host.removeprefix('www.')
    num=index[label]+1
    index[label]=num
    return f'[{label} {num}](<{urls.get(key,key)}>)'


# Keep a short work list alongside the reference index. An area with one
# photo can still have an entire side of the street hidden from view.
PRIORITY = ('s1064','s1171','s1199','s1200','s1118','s1156','s1139',
            's1104','s1060','s1042','s1172','s1188','s1086','s1157')


def work_list(rows,views,method):
    def photos(i):
        return len({views[k] for k in source_list(rows[i]) if k in views})

    def key(i):
        # Show long streets with sparse coverage first within each group.
        n=survey.AREAS[i]['addresses']
        return (-(n/max(photos(i),1)), -n, title(rows[i]).casefold())

    first=[i for i in PRIORITY if i in rows and rows[i]['source']=='photo']
    other=[i for i in rows if i not in first]
    top=sorted((i for i in other if rows[i]['source']=='aerial'),key=key)
    remaining=sorted((i for i in other if i not in top),key=key)
    assert len(set(first+top+remaining))==len(first+top+remaining)==len(rows)
    out=['# Какие улицы проверять дальше','',
         'Откройте название, чтобы перейти к наблюдениям и источникам в [указателе улиц](streets.md). '
         'Код соответствует ключу в файле `tools/survey_<группа>.json` и записи в `data/src/street_areas.json`. '
         'Группа обозначает набор файлов.','',
         'Вначале идут знакомые места, центр и подходы к паркам. '
         'В других разделах выше стоят улицы с большим числом адресов на один известный ракурс. '
         'Если ракурсов нет, для сортировки учитывается только число адресов.','',
         'Адреса взяты из исходной описи и могут отличаться от поиска в игре. '
         'Ракурсы учитывают разные ссылки на панорамы из индекса. Другие фотографии в эту колонку не входят. '
         'Ноль возможен и при наличии наземных фотографий. '
         'Для части зданий параметры заданы отдельно, в том числе по снимкам крыш. '
         'В графе «По улице» показана застройка с общими настройками. '
         'Отдельно смоделированные фасады и памятники в обе графы не входят. '
         'Ни один из этих счётчиков не измеряет процент готовности.','']
    for heading,ids in [('Приоритетные участки',first),
                        ('Есть преимущественно вид сверху',top),
                        ('Остальные участки для сверки',remaining)]:
        out.extend([f'## {heading} ({len(ids)})','',
                    '| Улица и источники | Код | Группа | Адреса | Ракурсы | По объекту | По улице |',
                    '| --- | --- | --- | ---: | ---: | ---: | ---: |'])
        for i in ids:
            a=survey.AREAS[i]
            m=method[i]
            out.append(f"| [{field(title(rows[i]))}](streets.md#{i}) | {i} | {a['owner']} | {a['addresses']} | {photos(i)} | {m['point']} | {m['street']+m['near']} |")
        out.append('')
    return '\n'.join(out)


def report():
    rows,points=survey.profiles()
    if set(rows)!=set(survey.AREAS):raise ValueError(('Incomplete review',set(survey.AREAS)-set(rows)))
    views=links(rows)
    houses=[]
    for part in ('world','city'):
        houses.extend(json.loads((survey.DATA/(part+'.json')).read_bytes())['houses'])
    extra=audit(houses)
    counts=Counter(r['source'] for r in rows.values())
    method=defaultdict(Counter)
    refs=set()
    ids={b['id'] for b in houses}
    if any(k not in ids for k in points if k<0):
        raise ValueError('Missing infill in city.json. Rebuild before updating the index.')
    for b in houses:
        row=b.get('survey')
        if not row:continue
        if 'area' in row and survey.designed(b):raise ValueError(('survey masks handcrafted model',b['id']))
        # Homes built from street photographs carry colours but no survey street.
        if 'area' in row:method[row['area']][row['match']]+=1
    by_type=sum(method.values(),Counter())
    for row in rows.values():
        refs.update(views.get(s,s)for s in source_list(row))
    print('areas',dict(counts),'placements',dict(by_type),'sources',len(refs),'panoramas',len(set(views.values())))
    paragraphs=[
        '# Лениногорск. На чём основана модель улиц',
        f"В перечне {len(rows)} названий из городской выгрузки и адресного указателя. Для {counts['photo']} из них найдены уличные фотографии или виды с проезжей части. Для {counts['aerial']} доступны в основном снимки сверху. Некоторые снимки показывают только угол квартала или въезд.",
        f'Объектов застройки в модели города — {len(houses)}. Для {extra} из них контуры добавлены по снимкам крыш. Число разных публичных ссылок в списке составляет {len(refs)}. По ним можно открыть панорамы с {len(set(views.values()))} разных ракурсов. Фотографии и панорамы не входят в игровые файлы.',
        '[Очередь проверки улиц по участкам и источникам](street_queue.md)',
        '## Как читать список',
        'Снимки сверху помогли оценить размеры крыши, разворот и отступ от проезжей части. На них нельзя надёжно определить цвет стены, отделку окон, точное число этажей или место двери. Такие детали могут отличаться от действительности. Фотографии сделаны в разные годы.',
        f"В графе «По объекту» учитываются дома с индивидуальными параметрами ({by_type['point']}). Сюда входят и крыши, размеченные на спутниковой съёмке. Графа «По улице» объединяет дома с известным названием улицы ({by_type['street']}) и дома, отнесённые к ближайшей улице по положению ({by_type['near']}). Для них использованы местная палитра и тип застройки.",
        'Достопримечательности и фасады с отдельной геометрией учитываются в общем числе зданий и имеют приоритет. Они не входят в две графы с параметрами типовых домов. Подробные описания собраны в [указателе мест](locations.md).',
        'Координаты улиц и основная часть контуров взяты из [OpenStreetMap](https://www.openstreetmap.org/copyright). Нажатие на название в таблице открывает ориентир. Данные могут содержать старые названия и адреса.',
        '## Улицы, проспекты и переулки']
    table=['| Ориентир | Что видно | По объекту | По улице | Наблюдения и источники |',
           '| --- | --- | ---: | ---: | --- |']
    for i,r in sorted(rows.items(),key=lambda x:title(x[1]).lower()):
        x,z,*_=survey.AREAS[i]['pose']
        lat,lon=LAT-z/KZ,LON+x/KX
        url=f'https://www.openstreetmap.org/#map=18/{lat:.6f}/{lon:.6f}'
        labels=Counter()
        links_=' · '.join(citation(key,views,labels)for key in source_list(r))
        detail=method[i]['point']
        area_count=method[i]['near']+method[i]['street']
        table.append(f'| <a id="{i}"></a>[{field(title(r))}]({url}) | {survey.SOURCES[r["source"]]} | {detail} | {area_count} | {field(r["note"])} {links_} |')
    paragraphs.append('\n'.join(table))
    doc='\n\n'.join(paragraphs)+'\n'
    (ROOT/'docs/streets.md').write_text(doc,encoding='utf-8',newline='\n')
    (ROOT/'docs/street_queue.md').write_text(work_list(rows,views,method),encoding='utf-8',newline='\n')


if __name__=='__main__':report()
