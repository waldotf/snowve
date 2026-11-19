"""Convert Chuggi's Civ4 Rohan heavy cavalry onto the Civ5 knight skeleton.

Run: blender -b cavalry.blend --python rohirrim.py -- <scratch dir>
Writes rohirrim.br2 (knight bone ids), Rohirrim_DIFF/SREF.dds and preview.blend.
"""
import bpy, sys, os, math, struct
from mathutils import Vector, Matrix
import numpy as np

S = sys.argv[sys.argv.index('--') + 1]
sys.path.insert(0, S)
import nb2lib as n

kmeshes, kbones = n.read_nb2(os.path.join(S, 'knight.nb2'))
KB = {b['name']: i for i, b in enumerate(kbones)}
kflat = n.nb2_to_br2_meshes(kmeshes)


def grp(name):
    if name.startswith('Horse') or name.startswith('Strap'): return 'horse'
    if name.startswith('Base Human') or name in ('CHARACTER_REORIENT', 'LINKER Hips', 'Base Human'): return 'human'
    return name


kverts = {'horse': [], 'human': []}
for m in kflat:
    for v in m['verts']:
        g = grp(kbones[max(v['bw'], key=lambda t: t[1])[0]]['name'])
        if g in kverts: kverts[g].append(v)


def bbox(pts):
    a = np.array(pts); return a.min(0), a.max(0)


# ---------- Rohan geometry ----------
dg = bpy.context.evaluated_depsgraph_get()
obj = bpy.data.objects


def posed(o):
    e = o.evaluated_get(dg); me = e.to_mesh()
    p = np.array([tuple(e.matrix_world @ v.co) for v in me.vertices]); e.to_mesh_clear(); return p


def raw(o):
    return np.array([tuple(v.co) for v in o.data.vertices])


def kabsch(P, Q):
    """Rigid transform (R, t) with R @ p + t ~ q."""
    cp, cq = P.mean(0), Q.mean(0)
    H = (P - cp).T @ (Q - cq)
    U, _, Vt = np.linalg.svd(H)
    d = np.sign(np.linalg.det(Vt.T @ U.T))
    R = Vt.T @ np.diag([1, 1, d]) @ U.T
    return R, cq - R @ cp


rider = obj['HeavyCavalry']
rider_bind = raw(rider) @ np.array(rider.matrix_world)[:3, :3].T + np.array(rider.matrix_world)[:3, 3]
rider_pose = posed(rider)


def to_bind(o, k=30):
    """Move a rigid part from posed space to the rider's bind space."""
    P = posed(o)
    c = P.mean(0)
    idx = np.argsort(((rider_pose - c) ** 2).sum(1))[:k]
    R, t = kabsch(rider_pose[idx], rider_bind[idx])
    return P @ R.T + t


def part(o, pts):
    me = o.data
    me.calc_normals_split()
    uvl = [tuple(d.uv) for d in me.uv_layers.active.data]
    tex = None
    for s in o.material_slots:
        if s.material and s.material.use_nodes:
            for nd in s.material.node_tree.nodes:
                if nd.type == 'TEX_IMAGE' and nd.image and 'gloss' not in nd.image.name.lower() and 'Environment' not in nd.image.name:
                    tex = nd.image
    rot = np.array(o.matrix_world)[:3, :3]
    verts, tris = [], []
    for poly in me.polygons:
        ids = []
        for li in poly.loop_indices:
            lp = me.loops[li]
            nrm = rot @ np.array(lp.normal); nrm /= (np.linalg.norm(nrm) or 1)
            verts.append(dict(co=tuple(pts[lp.vertex_index]), n=tuple(nrm), uv=uvl[li]))
            ids.append(len(verts) - 1)
        for k in range(1, len(ids) - 1):
            tris.append([ids[0], ids[k], ids[k + 1]])
    return dict(name=o.name, verts=verts, tris=tris, tex=tex)


horse = obj['Heavy_CavalryHorse']; armor = obj['Heavy_CavalryHorse_Armor']
P_horse = raw(horse) @ np.array(horse.matrix_world)[:3, :3].T + np.array(horse.matrix_world)[:3, 3]
P_armor = raw(armor) @ np.array(armor.matrix_world)[:3, :3].T + np.array(armor.matrix_world)[:3, 3]
parts = {
    'rider': [part(rider, rider_bind), part(obj['Object03636'], to_bind(obj['Object03636'])),
              part(obj['Sphere01'], to_bind(obj['Sphere01']))],
    'horse': [part(horse, P_horse), part(armor, P_armor)],
    'lance': [part(obj['Editable Poly@#0'], posed(obj['Editable Poly@#0'])),
              part(obj['Editable Poly@#0.001'], posed(obj['Editable Poly@#0.001']))],
}

# ---------- fit into knight space ----------
def fit_axes(src_pts, dst_pts, axes_uniform=None):
    smn, smx = bbox(src_pts); dmn, dmx = bbox(dst_pts)
    scale = (dmx - dmn) / np.maximum(smx - smn, 1e-6)
    if axes_uniform is not None:
        scale[:] = scale[axes_uniform]
    return lambda p: (np.asarray(p) - smn) * scale + dmn + ((dmx - dmn) - (smx - smn) * scale) / 2 * 0


# rider: per-axis bbox fit of body+head onto the knight human
rider_all = np.concatenate([[v['co'] for v in p['verts']] for p in parts['rider'][:2]])
fr = fit_axes(rider_all, [v['co'] for v in kverts['human']])
# horse: per-axis bbox fit of the horse body onto the knight horse
fh = fit_axes([v['co'] for v in parts['horse'][0]['verts']], [v['co'] for v in kverts['horse']])

# lance: Rohan lance lies along -y (tip at min y); knight lance stands along +z
lance_pts = np.concatenate([[v['co'] for v in p['verts']] for p in parts['lance']])
lmn, lmx = bbox(lance_pts)
klance = np.array([v['co'] for m in kflat for v in m['verts'] if kbones[max(v['bw'], key=lambda t: t[1])[0]]['name'] in ('Lance', 'Lance Tip')])
kmn, kmx = bbox(klance)
ls = (kmx[2] - kmn[2]) / (lmx[1] - lmn[1])
lc = (lmn + lmx) / 2; kc = (kmn + kmx) / 2


def fl(p):
    p = np.asarray(p)
    return np.array([kc[0] + (p[0] - lc[0]) * ls, kc[1] + (p[2] - lc[2]) * ls, kmn[2] + (lmx[1] - p[1]) * ls])


def fl_n(nv):
    return (nv[0], nv[2], -nv[1])


# ---------- weights ----------
def nearest_weights(pts, src):
    S_ = np.array([v['co'] for v in src])
    mn, mx = S_.min(0), S_.max(0)
    Sn = (S_ - mn) / (mx - mn)
    out = []
    for p in pts:
        q = (np.asarray(p) - mn) / (mx - mn)
        d = ((Sn - q) ** 2).sum(1)
        idx = np.argsort(d)[:3]
        acc = {}
        for i in idx:
            w0 = 1.0 / (math.sqrt(d[i]) + 1e-4)
            for b, w in src[i]['bw']:
                if w > 0: acc[b] = acc.get(b, 0) + w * w0
        tot = sum(acc.values())
        out.append(sorted(((b, w / tot) for b, w in acc.items()), key=lambda t: -t[1])[:4])
    return out


# ---------- atlas ----------
ATLAS = 512
slots = {}
layout = [(0, 0, 256), (256, 0, 256), (0, 256, 256), (256, 256, 128), (384, 256, 128), (256, 384, 128), (384, 384, 128)]
used = []
prio = ['HeavyCavalry_128.dds', 'HeavyCavalry_Horse_128.dds', 'RohanSoldier_256.dds']
alltex = {p['tex'].name: p['tex'] for g in parts for p in parts[g] if p['tex']}
for name in prio + sorted(k for k in alltex if k not in prio):
    if name in alltex:
        slots[name] = layout[len(slots)]
        used.append(alltex[name])
print('atlas slots', {k: v for k, v in slots.items()})


def remap_uv(p, uv):
    x, y, s = slots[p['tex'].name]
    u, v = uv
    # atlas in image space (top-left origin); blender uv origin bottom-left
    return ((x + u * s) / ATLAS, (y + (1 - v) * s) / ATLAS)


def build_atlas(gloss):
    px = np.zeros((ATLAS, ATLAS, 4), dtype=np.float32); px[..., 3] = 1
    if gloss: px[..., :3] = 0.25
    for img in used:
        src = img
        if gloss:
            gp = img.filepath.replace('.dds', '_gloss.dds').replace('.DDS', '_gloss.dds')
            cand = [i for i in bpy.data.images if i.name.lower() == os.path.basename(gp).lower()]
            if not cand: continue
            src = cand[0]
        x, y, s = slots[img.name]
        w, h = src.size
        a = np.array(src.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]  # top-left origin
        yi = (np.arange(s) * h / s).astype(int); xi = (np.arange(s) * w / s).astype(int)
        px[y:y + s, x:x + s] = a[yi][:, xi]
    if gloss:
        lum = px[..., :3].mean(2)
        px[..., :3] *= 0.35
        px[..., 3] = lum * 0.5
    else:
        px[..., 3] = 1.0  # no team colour areas
    return px


def write_dds(px, path):
    h, w = px.shape[:2]
    b = (np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)
    bgra = b[..., [2, 1, 0, 3]].tobytes()
    header = struct.pack("<4s7I44x2I4s5I4I4x", b"DDS ", 124, 0x2100F, h, w, w * 4, 0, 1,
                         32, 0x41, b"\0\0\0\0", 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000, 0x1000, 0, 0, 0)
    open(path, 'wb').write(header + bgra)


diff_px = build_atlas(False)
write_dds(diff_px, os.path.join(S, 'Rohirrim_DIFF.dds'))
pimg = bpy.data.images.new('atlas_png', ATLAS, ATLAS, alpha=True)
pimg.pixels = diff_px[::-1].ravel()
pimg.filepath_raw = os.path.join(S, 'atlas.png'); pimg.file_format = 'PNG'; pimg.save()
write_dds(build_atlas(True), os.path.join(S, 'Rohirrim_SREF.dds'))

# ---------- assemble meshes ----------
lance_bone = KB['Lance']; lpalm = KB['Base HumanLPalm']; neck2 = KB['Base HumanNeck2']
out_meshes = []
for mname, groups in (('Rohirrim Horse', ['horse', 'lance']), ('Rohirrim Rider', ['rider'])):
    verts, tris = [], []
    for g in groups:
        for pi, p in enumerate(parts[g]):
            base = len(verts)
            if g == 'rider':
                pts = [fr(v['co']) for v in p['verts']]
                if pi == 0:
                    ws = nearest_weights(pts, kverts['human'])
                elif pi == 1:
                    ws = [[(neck2, 1.0)]] * len(pts)
                else:
                    ws = [[(lpalm, 1.0)]] * len(pts)
                nrm = [v['n'] for v in p['verts']]
            elif g == 'horse':
                pts = [fh(v['co']) for v in p['verts']]
                ws = nearest_weights(pts, kverts['horse'])
                nrm = [v['n'] for v in p['verts']]
            else:
                pts = [fl(v['co']) for v in p['verts']]
                ws = [[(lance_bone, 1.0)]] * len(pts)
                nrm = [fl_n(v['n']) for v in p['verts']]
            for v, q, w, nv in zip(p['verts'], pts, ws, nrm):
                verts.append(dict(co=tuple(float(c) for c in q), n=tuple(float(c) for c in nv), uv=remap_uv(p, v['uv']), bw=w))
            tris += [[a + base, b + base, c + base] for a, b, c in p['tris']]
    bones_used = sorted({b for v in verts for b, w in v['bw']})
    print(mname, len(verts), 'verts', len(tris), 'tris', len(bones_used), 'bones')
    out_meshes.append(dict(name=mname, verts=verts, tris=tris))

n.write_br2(os.path.join(S, 'rohirrim.br2'), out_meshes, kbones)

# ---------- preview scene ----------
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
img = bpy.data.images.load(os.path.join(S, 'atlas.png'))
mat = bpy.data.materials.new('atlas'); mat.use_nodes = True
tn = mat.node_tree.nodes.new('ShaderNodeTexImage'); tn.image = img
mat.node_tree.links.new(tn.outputs[0], mat.node_tree.nodes['Principled BSDF'].inputs[0])
for m in out_meshes:
    me = bpy.data.meshes.new(m['name']); me.from_pydata([v['co'] for v in m['verts']], [], m['tris'])
    uv = me.uv_layers.new()
    for poly in me.polygons:
        for li in poly.loop_indices:
            u, v = m['verts'][me.loops[li].vertex_index]['uv']
            uv.data[li].uv = (u, 1 - v)
    me.materials.append(mat)
    o = bpy.data.objects.new(m['name'], me); bpy.context.scene.collection.objects.link(o)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(S, 'preview.blend'))
