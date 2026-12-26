"""Migrate legacy ONB station objects. Preview by default. No external packages."""
import argparse
import datetime
import math
from pathlib import Path
import os
import shutil
import tempfile
import xml.etree.ElementTree as ET
from xml.parsers import expat

def kind(o):
    return o.get("class") or o.get("type")

def get(o, key, default=""):
    p = o.find(f'properties/property[@name="{key}"]')
    return p.get("value", p.text or "") if p is not None else default

def put(o, key, value, typ="string", enum=None):
    props = o.find("properties")
    if props is None:
        props = ET.Element("properties")
        o.insert(0, props)
    p = props.find(f'property[@name="{key}"]')
    if p is None:
        p = ET.SubElement(props, "property")
    p.clear()
    p.attrib.update(name=key, value=str(value))
    if typ != "string":
        p.set("type",typ)
    if enum:
        p.set("propertytype",enum)

def bounds(raw, root):
    # Edit only the changed elements, leaving unrelated map bytes untouched.
    parser = expat.ParserCreate()
    elements = iter(root.iter())
    spans, stack = {}, []
    def start(tag, attrs):
        e = next(elements)
        if e.tag != tag:
            raise ValueError("unsupported XML")
        start = parser.CurrentByteIndex
        stack.append((e,start))
    def end(tag):
        e,start = stack.pop()
        pos = parser.CurrentByteIndex
        empty = raw[pos-2:pos] == b"/>" and raw[start:pos].count(b"<")==1
        spans[e] = (start,pos,pos if empty else raw.index(b">",pos)+1,empty)
    parser.StartElementHandler,parser.EndElementHandler = start,end
    parser.Parse(raw,True)
    return spans

def migrate(path,raw):
    if b"Passenger Train" not in raw and b"Cargo Train" not in raw:
        return
    root = ET.fromstring(raw)
    legacy = ("Passenger Train","Cargo Train")
    if not any(kind(o) in legacy for o in root.iter("object")):
        return
    if root.get("orientation")!="isometric" or root.find("group") is not None:
        raise ValueError("requires an isometric map with ungrouped layers")
    unit = int(root.get("tileheight"))
    z = -1
    layers,objects = {},[]
    for group in root:
        if group.tag=="layer":
            z += 1
        elif group.tag=="objectgroup":
            layers.setdefault(z,group)
            objects.extend((o,z) for o in group.findall("object"))
    spans = bounds(raw,root)
    nextid = max(int(root.get("nextobjectid",1)),1+max(int(o.get("id")) for o in root.iter("object")))
    trains,points,changed = {},{},[]
    newline = b"\r\n" if b"\r\n" in raw else b"\n"
    def render(o,level):
        ET.indent(o,space=" ",level=level)
        return ET.tostring(o,encoding="utf-8").replace(b"\n",newline)
    def replace(o):
        a,_,b,_ = spans[o]
        changed.append((a,b,render(o,2)))
    for o,level in objects:
        if kind(o) not in legacy:
            continue
        name = get(o,"Train ID") or o.get("name")
        if not name or name in trains or any(kind(v)=="Train Config" and
                (get(v,"Train ID") or v.get("name"))==name for v,_ in objects):
            raise ValueError("missing or duplicate train ID")
        trains[name] = o.get("id")
        passenger = kind(o)=="Passenger Train"
        height = float(get(o,"Track Z") or get(o,"Train Z",level))
        if height==-1:
            height=level
        if height not in layers:
            raise ValueError(f"{name} has no object layer at Z {height}")
        layer = layers[height]
        keys = ["Start","Stop","End"] if passenger else ["Start","End"]
        coords = {}
        for k in keys:
            if get(o,k+" Point") not in ("","0"):
                raise ValueError(f"{name} already has a {k} Point")
            x,y = map(float,get(o,k).split(","))
            if not all(map(math.isfinite,(x,y))):
                raise ValueError("invalid coordinates")
            coords[k]=(x,y)
        dx,dy = (b-a for a,b in zip(coords["Start"],coords["End"]))
        if (dx==0)==(dy==0):
            raise ValueError("expected a straight track")
        direction = "Down Right" if dx>0 else "Up Left" if dx<0 else "Down Left" if dy>0 else "Up Right"
        if get(o,"Direction").lower() not in ("","auto",direction.lower(),"".join(w[0] for w in direction.split()).lower()):
            raise ValueError("conflicting direction")
        if passenger:
            i=0 if dx else 1
            a,b,c=(coords[k] for k in keys)
            if b[1-i]!=a[1-i] or not min(a[i],c[i])<b[i]<max(a[i],c[i]):
                raise ValueError("invalid stop")
        for k,(x,y) in coords.items():
            point=ET.Element("object",id=str(nextid),name=f"{name} {k}",type="Train "+k,
                             x=format(x*unit,".15g"),y=format(y*unit,".15g"))
            ET.SubElement(point,"point")
            points.setdefault(layer,[]).append(point)
            put(o,k+" Point",nextid,"object")
            nextid+=1
        props=o.find("properties")
        for p in list(props):
            if p.get("name") in keys+["Direction","Track Z","Train Z"]:
                props.remove(p)
        o.set("class" if o.get("class") else "type","Train Config")
        put(o,"Train Type","Passenger" if passenger else "Cargo",enum="IndyTrainKind")
        speed=float(get(o,"Speed","1"))
        if not math.isfinite(speed) or speed<=0:
            raise ValueError("invalid speed")
        put(o,"Speed",speed,"float")
        color=get(o,"Color","Orange").capitalize()
        if color not in ("Blue","Cyan","Green","Gray","Red","Orange"):
            raise ValueError("unknown color "+color)
        put(o,"Color",color,enum="IndyTrainColor")
        if get(o,"Platform Z"):
            put(o,"Platform Z",float(get(o,"Platform Z")),"float")
        replace(o)
    for o,_ in objects:
        if kind(o)=="Conductor" and get(o,"Train") in trains:
            put(o,"Train",trains[get(o,"Train")],"object")
            if get(o,"1 Type"):
                put(o,"1 Type",get(o,"1 Type").capitalize(),enum="IndyDestination")
            replace(o)
    for layer,items in points.items():
        start,pos,_,empty=spans[layer]
        body=b"".join(b"  "+render(item,2)+newline for item in items)
        if empty:
            changed.append((pos-2,pos,b">"+newline+body+b" </objectgroup>"))
        else:
            changed.append((pos,pos,newline+body+b" "))
    import re
    start=spans[root][0]
    stop=raw.index(b">",start)
    attr=re.search(rb'\bnextobjectid\s*=\s*["\x27](\d+)',raw[start:stop])
    if attr:
        changed.append((start+attr.start(1),start+attr.end(1),str(nextid).encode()))
    else:
        changed.append((stop,stop,f' nextobjectid="{nextid}"'.encode()))
    for a,b,data in sorted(changed,reverse=True):
        raw=raw[:a]+data+raw[b:]
    check=ET.fromstring(raw)
    ids=[o.get("id") for o in check.iter("object")]
    if len(set(ids))!=len(ids) or max(map(int,ids))>=nextid:
        raise ValueError("invalid object IDs")
    return raw

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--areas",type=Path,default=Path("areas"))
    ap.add_argument("--apply",action="store_true")
    args=ap.parse_args()
    if not args.areas.is_dir():
        ap.error("areas directory missing")
    edits=[]
    for path in sorted(args.areas.rglob("*.tmx")):
        before=path.read_bytes()
        try:
            after=migrate(path,before)
        except Exception as exc:
            raise SystemExit(f"{path}: {exc}. No files changed.") from exc
        if after:
            print(path)
            edits.append((path,before,after))
    print(f"{len(edits)} map(s) to migrate")
    if not edits or not args.apply:
        return
    backup=args.areas.parent/("indy-backup-"+datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f"))
    print("Backup:",backup)
    for path,before,_ in edits:
        dest=backup/path.relative_to(args.areas)
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(path,dest)
        if dest.read_bytes()!=before:
            raise SystemExit(f"{path} changed during migration. No files changed.")
    for path,before,after in edits:
        with tempfile.NamedTemporaryFile(delete=False,dir=path.parent) as f:
            temp=Path(f.name)
            f.write(after)
        try:
            shutil.copymode(path,temp)
            if path.read_bytes()!=before:
                raise SystemExit(f"Stopped because {path} changed. Original files in {backup}")
            os.replace(temp,path)
        finally:
            temp.unlink(missing_ok=True)
if __name__=="__main__":
    main()
