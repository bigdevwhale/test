"""Assemble the game's own JPEG stills into a small, random-access album.

Use off-screen 'shots=...start,N' or 'shots=...map,select' and a scene label.
Each name is taken from the game log to avoid depending on the order of the
list in the next edition. This tool copies each file without re-encoding.
"""
from pathlib import Path
import struct
import argparse
import re
import json

root=Path(__file__).resolve().parents[1]
folder=root/'build'

def package(prefixes,extras=None):
    files={}
    for prefix in prefixes:
        if not re.fullmatch('[a-zA-Z0-9_]+',prefix):raise ValueError(prefix)
        log=(folder/(prefix+'.log')).read_text(encoding='utf-8-sig')
        for number,title in re.findall(r'(?m)^entry (\d+) (.+?) shift ',log):
            image=folder/f'{prefix}_view{number}.jpg'
            if image.exists():files[title]=image
    for title,name in (extras or {}).items():
        if not re.fullmatch('[a-zA-Z0-9_]+',name):raise ValueError(name)
        files[title]=folder/(name+'.jpg')
    assert len(files)>=109,len(files)
    raw=bytearray()
    index={}
    for title,image in sorted(files.items()):
        jpeg=image.read_bytes()
        assert jpeg[:2]==b'\xff\xd8' and jpeg[-2:]==b'\xff\xd9',image
        index[title]=[len(raw),len(jpeg)]
        raw.extend(jpeg)
    manifest=json.dumps(index,ensure_ascii=False,separators=(',',':')).encode('utf-8')
    fn=root/'data/views.bin'
    with fn.with_suffix('.next').open('wb')as f:
        f.write(struct.pack('<4sI',b'VUE1',len(manifest)))
        f.write(manifest)
        f.write(raw)
    fn.with_suffix('.next').replace(fn)
    print('Packed',len(files),'views',{k:v for k,v in index.items()if k in ('Двор на Осипенко','Маяк')},len(raw),'bytes')

if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('prefix',nargs='+')
    args.add_argument('--other',type=Path)
    opt=args.parse_args()
    package(opt.prefix,json.loads(opt.other.read_bytes())if opt.other else None)
