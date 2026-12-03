"""Paint the Via Appia ground decals (road with polygonal basalt paving) as RGBA PNGs.

Runs inside Blender for numpy:  blender -b -P make_road_decal.py -- <out_dir>
The road is laid out in world space (straight west-east, like vanilla wonders face the
camera) and mapped through the template's slightly rotated ground quad.
Writes via_appia_ground.png (finished) and via_appia_ground_hb.png (under construction).
"""
import sys
from pathlib import Path

import bpy
import numpy as np

N = 512
rng = np.random.default_rng(1312)


def smooth_noise(scale, octaves=4):
    out = np.zeros((N, N))
    amp = 1.0
    for o in range(octaves):
        cells = max(2, int(N / scale * 2 ** o))
        g = rng.random((cells + 1, cells + 1))
        y = np.linspace(0, cells, N, endpoint=False)
        y0 = y.astype(int); t = y - y0
        t = t * t * (3 - 2 * t)
        a = g[y0][:, y0] * (1 - t)[None, :] + g[y0][:, y0 + 1] * t[None, :]
        b = g[y0 + 1][:, y0] * (1 - t)[None, :] + g[y0 + 1][:, y0 + 1] * t[None, :]
        out += amp * (a * (1 - t)[:, None] + b * t[:, None])
        amp *= 0.5
    return out / out.max()


# Ground quad of the template (mesh units) at UV (0,0), (1,0), (0,1); fScale 0.165.
P00 = np.array([-79.09343, -55.38182]); P10 = np.array([55.38182, -79.09343]); P01 = np.array([-55.38182, 79.09343])
WORLD = 0.165
PX = N / (np.hypot(*(P10 - P00)) * WORLD)          # texture pixels per world unit (~19.6)
ROAD_Y = -2.0                                       # road centre line, world units north of centre


def road_coords():
    """Road runs straight west-east in world space; returns (along, across, edge) in pixels."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    u = (xx + 0.5) / N
    v = (N - 0.5 - yy) / N                          # image rows go down, V up
    w = (P00[None, None] + u[..., None] * (P10 - P00) + v[..., None] * (P01 - P00)) * WORLD
    along = w[..., 0] * PX
    across = (w[..., 1] - ROAD_Y) * PX
    edge = np.minimum.reduce([u, 1 - u, v, 1 - v])  # distance to the quad border in UV
    return along, across, edge


def voronoi_paving(along, across, cell=13.0):
    """Polygonal stones: distance to nearest and second-nearest jittered seed."""
    gi = np.floor(along / cell).astype(int); gj = np.floor(across / cell).astype(int)
    best = np.full(along.shape, 1e9); second = np.full(along.shape, 1e9); ident = np.zeros(along.shape)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            ci, cj = gi + di, gj + dj
            h = (ci * 73856093 ^ cj * 19349663) & 0xFFFFFF
            jx = ((h % 1000) / 1000.0) * 0.8 + 0.1
            jy = (((h // 1000) % 1000) / 1000.0) * 0.8 + 0.1
            px = (ci + jx) * cell; py = (cj + jy) * cell
            dist = np.hypot(along - px, across - py)
            closer = dist < best
            second = np.where(closer, best, np.minimum(second, dist))
            ident = np.where(closer, h, ident)
            best = np.where(closer, dist, best)
    edge = second - best                                     # small near the joints
    return edge, ident


def paint(hb=False):
    along, across, border = road_coords()
    half = 34.0            # paved half width in px (~1.7 world units)
    curb = 7.0
    verge = 26.0
    rgb = np.zeros((N, N, 3)); alpha = np.zeros((N, N))
    dust = smooth_noise(64)
    fine = smooth_noise(12)

    # dusty verge / roadbed, frayed edge
    width = half + curb + verge * (0.55 + 0.6 * dust)
    a_verge = np.clip((width - np.abs(across)) / 10.0, 0, 1)
    sand = np.array([0.74, 0.65, 0.49])
    rgb[:] = sand * (0.85 + 0.25 * fine[..., None])
    alpha = a_verge * 0.9

    edge, ident = voronoi_paving(along, across)
    tone = ((ident % 997) / 997.0)
    basalt = np.stack([0.36 + 0.10 * tone, 0.37 + 0.10 * tone, 0.40 + 0.10 * tone], -1)
    # slight bevel: stones darker at their rims, mortar sandy
    stone = basalt * (0.75 + 0.35 * np.clip(edge / 5.0, 0, 1))[..., None] * (0.9 + 0.2 * fine[..., None])
    mortar = np.array([0.62, 0.56, 0.45])
    paved = np.where((edge < 1.3)[..., None], mortar, stone)
    in_road = np.abs(across) <= half

    curb_zone = (np.abs(across) > half) & (np.abs(across) <= half + curb)
    blocks = (np.floor(along / 16.0).astype(int) % 2)
    curb_col = np.array([0.86, 0.82, 0.72]) * (0.88 + 0.12 * blocks[..., None]) * (0.92 + 0.12 * fine[..., None])
    curb_joint = (np.abs(along % 16.0) < 1.0)

    if hb:
        done = along < -40            # south-western part already paved
        bed = np.array([0.52, 0.42, 0.30]) * (0.8 + 0.35 * fine[..., None])
        rgb = np.where((in_road & done)[..., None], paved, rgb)
        rgb = np.where((in_road & ~done)[..., None], bed, rgb)
        rgb = np.where((curb_zone & (along < 60))[..., None], curb_col, rgb)
        # stacked stones waiting beside the road
        piles = (np.hypot(along - 80, across - (half + curb + 14)) < 10) | (np.hypot(along - 130, across + (half + curb + 14)) < 9)
        rgb = np.where(piles[..., None], basalt * 0.9, rgb)
        alpha = np.maximum(alpha, piles * 1.0)
    else:
        rgb = np.where(in_road[..., None], paved, rgb)
        rgb = np.where(curb_zone[..., None], np.where(curb_joint[..., None], curb_col * 0.7, curb_col), rgb)
    alpha = np.maximum(alpha, (np.abs(across) <= half + curb) * 1.0)

    # fade out before the quad border, frayed by the dust noise
    fade = np.clip((border - 0.005 - 0.03 * dust) / 0.06, 0, 1) ** 0.8
    alpha *= fade * (0.75 + 0.25 * dust + 0.25 * (np.abs(across) <= half + curb))
    alpha = np.clip(alpha, 0, 1)
    return rgb, alpha


def save(rgb, alpha, path):
    img = bpy.data.images.new(path.stem, N, N, alpha=True)
    px = np.dstack([np.clip(rgb, 0, 1), alpha])[::-1]      # Blender pixels start bottom-left
    img.pixels = px.astype(np.float32).ravel()
    img.filepath_raw = str(path)
    img.file_format = 'PNG'
    img.save()


out = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
out.mkdir(parents=True, exist_ok=True)
for hb, name in ((False, 'via_appia_ground.png'), (True, 'via_appia_ground_hb.png')):
    save(*paint(hb), out / name)
    print('DECAL', out / name)
