#!/usr/bin/env python3
"""Explicit map migration: standardize gate and Mission Selector NPC regions. Run from server root."""
import argparse, math, shutil, datetime, xml.etree.ElementTree as ET
from pathlib import Path

def kind(o): return o.get('class') or o.get('type')
def prop(o,n):
    p=o.find(f'properties/property[@name="{n}"]')
    return None if p is None else p.get('value',p.text)
def setprop(o,n,t,v):
    ps=o.find('properties')
    if ps is None: ps=ET.Element('properties'); o.insert(0,ps)
    p=ps.find(f'property[@name="{n}"]')
    if p is None: p=ET.SubElement(ps,'property',name=n)
    p.set('type',t); p.set('value',str(v)); p.text=None

def migrate(path):
    parser=ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
    tree=ET.parse(path,parser=parser); root=tree.getroot()
    layers=root.findall('.//objectgroup'); objects={o.get('id'):(o,l) for l in layers for o in l.findall('object')}
    nextid=max(int(root.get('nextobjectid','1')),max((int(i) for i in objects),default=0)+1)
    targets=[]
    for o,l in objects.values():
        d=objects.get(prop(o,'First Dialogue'))
        if kind(o)=='Liberation Gate' or (kind(o)=='NPC' and d and prop(d[0],'Event Name')=='Liberation Mission Selector'):
            targets.append((o,l))
    if not targets: return None,[]
    if root.get('orientation')!='isometric' or root.get('infinite')=='1': raise ValueError(f'{path}: unsupported map geometry')
    unit=int(root.get('tileheight')); w=int(root.get('width')); h=int(root.get('height'))
    if min(w,h)<3: raise ValueError(f'{path}: map too small')
    report=[]; used=set()
    for o,l in targets:
        ref=prop(o,'Party Area Trigger'); existing=objects.get(ref)
        if ref and ref!='0' and (not existing or kind(existing[0])!='Party Area Trigger' or existing[1] is not l): raise ValueError(f'{path}: invalid region reference {ref}')
        if existing and ref in used: raise ValueError(f'{path}: shared region {ref}; resolve manually')
        if existing: r=existing[0]
        else:
            r=ET.Element('object',id=str(nextid),name=f'Party Area - {o.get("name") or kind(o)} ({o.get("id")})',type='Party Area Trigger'); nextid+=1
            l.insert(list(l).index(o)+1,r)
        used.add(r.get('id'))
        if any(r.find(s) is not None for s in ('ellipse','polygon','polyline','point','text')) or r.get('gid') or float(r.get('rotation','0')): raise ValueError(f'{path}: non-rectangle region')
        x=math.floor(float(o.get('x','0'))/unit); y=math.floor(float(o.get('y','0'))/unit)
        # Tile objects use a bottom anchor; gate baseline uses its authored tile coordinate.
        x=max(0,min(w-3,x-1)); y=max(0,min(h-3,y-1))
        for k,v in dict(x=x*unit,y=y*unit,width=3*unit,height=3*unit).items(): r.set(k,str(v))
        setprop(r,'Party Tile Prompt','bool','true'); setprop(o,'Party Area','bool','false'); setprop(o,'Party Area Trigger','object',r.get('id'))
        report.append((o.get('id'),r.get('id'),x,y))
    root.set('nextobjectid',str(nextid)); ET.indent(tree,space=' ')
    return ET.tostring(root,encoding='utf-8',xml_declaration=True),report

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--root',type=Path,default=Path.cwd()); ap.add_argument('--apply',action='store_true'); a=ap.parse_args()
    paths=sorted((a.root/'areas').rglob('*.tmx')); assert paths,'No maps found'
    changes=[]
    for p in paths:
        data,report=migrate(p)
        if report:
            print(p.name,report)
            if data!=p.read_bytes(): changes.append((p,data))
    if a.apply:
        backup=a.root/'.party-region-backups'/datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        for p,data in changes:
            dest=backup/p.relative_to(a.root); dest.parent.mkdir(parents=True,exist_ok=True); shutil.copy2(p,dest)
        for p,data in changes: p.write_bytes(data)
        print('Backup:',backup)
    print(f'{len(paths)} maps inspected; {len(changes)} maps to update' if not a.apply else f'{len(changes)} maps updated')
if __name__=='__main__': main()
