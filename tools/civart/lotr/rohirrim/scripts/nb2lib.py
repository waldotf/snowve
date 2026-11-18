"""Read Nexus Buddy NB2 and write BR2 (format of Deliverator's io_export_br2.py)."""
import math, shlex


def read_nb2(path):
    L = [l.rstrip('\n') for l in open(path, encoding='latin1')]
    i = [k for k, l in enumerate(L) if l.startswith('Meshes:')][0]
    nmesh = int(L[i].split()[1]); i += 1
    meshes = []
    for _ in range(nmesh):
        name = shlex.split(L[i])[0]; i += 1
        nv = int(L[i]); i += 1
        verts = []
        for l in L[i:i + nv]:
            p = l.split()
            bw = [(int(p[6 + 2 * k]), float(p[7 + 2 * k])) for k in range(4)]
            verts.append(dict(co=tuple(map(float, p[1:4])), uv=(float(p[4]), float(p[5])), bw=bw))
        i += nv
        nn = int(L[i]); i += 1
        norms = [tuple(map(float, l.split())) for l in L[i:i + nn]]; i += nn
        nt = int(L[i]); i += 1
        tris = []
        for l in L[i:i + nt]:
            p = list(map(int, l.split()))
            tris.append((p[1:4], p[4:7]))
        i += nt
        meshes.append(dict(name=name, verts=verts, norms=norms, tris=tris))
    i = [k for k, l in enumerate(L) if l.startswith('Bones:')][0]
    nb = int(L[i].split()[1]); i += 1
    bones = []
    for _ in range(nb):
        name = shlex.split(L[i])[0]; parent = shlex.split(L[i + 1])[0] if L[i + 1] != '""' else ''
        p = list(map(float, L[i + 2].split()))
        bones.append(dict(name=name, parent=parent, pos=tuple(p[1:4]), quat=tuple(p[4:8])))  # quat x y z w
        i += 5
    return meshes, bones


def qmat(q):
    x, y, z, w = q
    return [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]


def mat4(pos, q):
    r = qmat(q)
    return [r[0] + [pos[0]], r[1] + [pos[1]], r[2] + [pos[2]], [0, 0, 0, 1]]


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def inv_rigid(m):
    r = [[m[j][i] for j in range(3)] for i in range(3)]
    t = [-sum(r[i][k] * m[k][3] for k in range(3)) for i in range(3)]
    return [r[0] + [t[0]], r[1] + [t[1]], r[2] + [t[2]], [0, 0, 0, 1]]


def world_inverses(bones):
    idx = {b['name']: k for k, b in enumerate(bones)}
    world = {}
    def w(k):
        if k in world: return world[k]
        b = bones[k]
        m = mat4(b['pos'], b['quat'])
        if b['parent'] in idx: m = mul(w(idx[b['parent']]), m)
        world[k] = m
        return m
    # Granny stores InverseWorld4x4 row-major as transpose of column-vector matrix
    out = []
    for k in range(len(bones)):
        iw = inv_rigid(w(k))
        out.append([iw[j][i] for i in range(4) for j in range(4)])
    return out


def tangents(verts, tris):
    acc = [[0.0] * 6 for _ in verts]
    for t in tris:
        a, b, c = t
        p0, p1, p2 = (verts[a]['co'], verts[b]['co'], verts[c]['co'])
        u0, u1, u2 = (verts[a]['uv'], verts[b]['uv'], verts[c]['uv'])
        e1 = [p1[i] - p0[i] for i in range(3)]; e2 = [p2[i] - p0[i] for i in range(3)]
        du1, dv1 = u1[0] - u0[0], u1[1] - u0[1]; du2, dv2 = u2[0] - u0[0], u2[1] - u0[1]
        d = du1 * dv2 - du2 * dv1
        if abs(d) < 1e-12: continue
        r = 1.0 / d
        T = [(e1[i] * dv2 - e2[i] * dv1) * r for i in range(3)]
        B = [(e2[i] * du1 - e1[i] * du2) * r for i in range(3)]
        for v in t:
            for i in range(3): acc[v][i] += T[i]; acc[v][3 + i] += B[i]
    out = []
    for a in acc:
        def nz(v):
            l = math.sqrt(sum(x * x for x in v)) or 1.0
            return [x / l for x in v] if sum(x * x for x in v) > 0 else [1.0, 0.0, 0.0]
        out.append((nz(a[:3]), nz(a[3:])))
    return out


def write_br2(path, meshes, bones):
    """meshes: list of dict(name, verts[co, uv, bw, n], tris[(a,b,c)]); bone ids are indices into bones."""
    iw = world_inverses(bones)
    f = open(path, 'w', newline='\n')
    f.write('// Nexus Buddy BR2 - Exported from Blender for import to Nexus Buddy 2\nskeleton\n')
    for k, b in enumerate(bones):
        par = -1 if k == 0 else [x['name'] for x in bones].index(b['parent'])
        f.write('%d "%s" %d ' % (k, b['name'], par))
        f.write('%.8f %.8f %.8f ' % b['pos'])
        f.write('%.8f %.8f %.8f %.8f ' % b['quat'])
        f.write(' '.join('%.8f' % x for x in iw[k]) + '\n')
    f.write('meshes:%d\n' % len(meshes))
    for m in meshes:
        f.write('mesh:"%s"\nvertices\n' % m['name'])
        tb = tangents(m['verts'], m['tris'])
        for v, (T, B) in zip(m['verts'], tb):
            bw = sorted(v['bw'], key=lambda x: -x[1])[:4]
            while len(bw) < 4: bw.append((bw[0][0], 0.0))
            tot = sum(w for _, w in bw) or 1.0
            ws = [round(255 * w / tot) for _, w in bw]
            ws[0] += 255 - sum(ws)
            f.write('%.8f %.8f %.8f ' % v['co'])
            f.write('%.8f %.8f %.8f ' % v['n'])
            f.write('%.8f %.8f ' % (v['uv'][0], v['uv'][1]))
            f.write('%d %d %d %d ' % tuple(b for b, _ in bw))
            f.write('%d %d %d %d ' % tuple(ws))
            f.write('%.8f %.8f %.8f ' % tuple(T))
            f.write('%.8f %.8f %.8f\n' % tuple(B))
        f.write('triangles\n')
        for t in m['tris']:
            f.write('%d %d %d\n' % tuple(t))
    f.write('end')
    f.close()


def nb2_to_br2_meshes(meshes):
    """Flatten NB2 meshes (separate normal indices) into BR2 vertices."""
    out = []
    for m in meshes:
        verts, key, tris = [], {}, []
        for vt, nt in m['tris']:
            tri = []
            for v, n in zip(vt, nt):
                k = (v, n)
                if k not in key:
                    key[k] = len(verts)
                    src = m['verts'][v]
                    verts.append(dict(co=src['co'], uv=src['uv'], bw=src['bw'], n=m['norms'][n]))
                tri.append(key[k])
            tris.append(tri)
        out.append(dict(name=m['name'], verts=verts, tris=tris))
    return out
