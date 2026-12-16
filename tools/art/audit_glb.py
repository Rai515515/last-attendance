# Lists every .glb: triangles, largest texture, and the files that reference it. Writes AUDIT_ASSETS.csv.
import json, struct, glob, os, re, csv
def parse(p):
    d=open(p,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[20+n+8:]
    acc=j.get('accessors',[]); tris=0
    for m in j.get('meshes',[]):
        for pr in m['primitives']:
            i=pr.get('indices'); tris+=(acc[i]['count'] if i is not None else acc[pr['attributes']['POSITION']]['count'])//3
    tex=0
    for im in j.get('images',[]):
        if 'bufferView' not in im: continue
        v=j['bufferViews'][im['bufferView']]; x=b[v.get('byteOffset',0):][:v['byteLength']]
        if x[:8]==b'\x89PNG\r\n\x1a\n': tex=max(tex,struct.unpack('>I',x[16:20])[0])
        elif x[:2]==b'\xff\xd8':
            k=2
            while k<len(x)-9:
                mk=x[k+1]
                if mk in (0xc0,0xc2): tex=max(tex,struct.unpack('>H',x[k+7:k+9])[0]); break
                k+=2+struct.unpack('>H',x[k+2:k+4])[0]
    return tris,tex,len(j.get('materials',[]))
code=''; files=[f for e in ('gd','tscn','json') for f in glob.glob('**/*.'+e,recursive=True) if not f.startswith(('_','development','build'))]
texts={f:open(f,errors='ignore').read() for f in files}
rows=[]
for p in sorted(glob.glob('assets/**/*.glb',recursive=True)):
    name=os.path.splitext(os.path.basename(p))[0]
    used=[os.path.basename(f) for f,t in texts.items() if re.search(r'["/]'+re.escape(name)+r'(\.glb)?"',t)]
    tris,tex,mats=parse(p)
    rows.append([p,tris,tex,mats,';'.join(used[:4])])
with open('AUDIT_ASSETS.csv','w') as f: csv.writer(f).writerows([['file','tris','tex_px','materials','used_in']]+rows)
for r in rows: print(r[0].replace('assets/',''),r[1],r[2],r[3],r[4] or '-')
