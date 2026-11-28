import re,sys,struct
def load(path):
    txt=open(path,encoding='utf8').read()
    blocks=re.split(r'\n(?=\[)',txt)
    subs={};nodes=[]
    for b in blocks:
        h=b.split('\n',1)[0]
        m=re.match(r'\[sub_resource type="(\w+)" id="([^"]+)"\]',h)
        if m:
            subs[m.group(2)]=(m.group(1),b)
        m=re.match(r'\[node name="([^"]+)"(?: type="(\w+)")?(?: parent="([^"]*)")?',h)
        if m:
            nodes.append((m.group(1),m.group(2),m.group(3),b))
    return subs,nodes
def verts(block):
    out=[]
    for sm in re.finditer(r'"format": (\d+),.*?"vertex_count": (\d+),\s*"vertex_data": PackedByteArray\(([^)]*)\)',block,re.S):
        fmt=int(sm.group(1));n=int(sm.group(2))
        data=bytes(int(x) for x in sm.group(3).split(','))
        stride=len(data)//n
        vs=[struct.unpack_from('<3f',data,i*stride) for i in range(n)]
        out.append(vs)
    return out
if __name__=='__main__':
    subs,nodes=load(sys.argv[1])
    for n,t,p,b in nodes:
        body=b.split('\n',1)[1] if '\n' in b else ''
        keep=[l[:200] for l in body.split('\n') if l.strip() and not l.startswith('script') ]
        print(f'NODE {p}/{n} [{t}]')
        for l in keep[:12]: print('    ',l)
    for k,(t,b) in subs.items():
        if t in('BoxShape3D','ArrayMesh','Animation'):
            if t=='ArrayMesh':
                print('MESH',k,[re.sub(r'\s+',' ',a) for a in re.findall(r'"aabb": (AABB\([^)]*\))',b)], re.findall(r'resource_name = "([^"]*)"',b))
            elif t=='BoxShape3D': print('BOX',k,b.split('\n')[1:3])
