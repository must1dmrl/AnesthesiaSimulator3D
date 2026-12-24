#!/usr/bin/env python3
"""GLB optimiser for Anesthesia Simulator 3D.

Input GLBs carry POSITION only (no normals/UVs) and one mesh per tiny part. This tool
  * merges static parts into a few meshes (fewer draw calls on tablets),
  * keeps interactive/animated parts as separate, named meshes,
  * bakes crease-aware normals and welds vertices,
  * checks triangle winding (flips inside-out meshes),
  * optionally adds planar UVs to display surfaces (so a SubViewport can be shown on them),
  * moves the model so its lowest point sits on y = 0 (optional x/z centring),
  * optional uniform / per-axis scale, extra bridge boxes (to close gaps between parts),
  * default "stem merge": parts that share a name stem and material (e.g. Handle_Grip_Ring_01..12) become one mesh,
  * open (non-watertight) meshes with inverted winding are not flipped; their materials become double-sided.

Usage: optimize_glb.py in.glb out.glb --profile patient|workstation|monitor
Requires numpy only.
"""
import json, struct, re, sys, math, argparse, collections, copy
import numpy as np

# ---------------------------------------------------------------- GLB io
def read_glb(path):
    b = open(path, 'rb').read()
    off = 12; js = None; binc = None
    while off < len(b):
        cl, ct = struct.unpack('<II', b[off:off + 8])
        if ct == 0x4E4F534A: js = json.loads(b[off + 8:off + 8 + cl])
        elif ct == 0x004E4942: binc = b[off + 8:off + 8 + cl]
        off += 8 + cl
    return js, binc

def accessor(j, b, idx, dtype, comps):
    a = j['accessors'][idx]; v = j['bufferViews'][a['bufferView']]
    off = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    arr = np.frombuffer(b, dtype=dtype, count=a['count'] * comps, offset=off)
    return arr.reshape(-1, comps) if comps > 1 else arr

def read_parts(path):
    j, b = read_glb(path)
    parts = []
    for n in j['nodes']:
        if 'mesh' not in n: continue
        pr = j['meshes'][n['mesh']]['primitives'][0]
        pos = accessor(j, b, pr['attributes']['POSITION'], '<f4', 3).astype(np.float64)
        ia = j['accessors'][pr['indices']]
        idx = accessor(j, b, pr['indices'], '<u4' if ia['componentType'] == 5125 else '<u2', 1).astype(np.int64).reshape(-1, 3)
        parts.append({'name': n['name'], 'pos': pos, 'idx': idx, 'mat': pr['material']})
    return j, parts

# ---------------------------------------------------------------- geometry
def fix_winding(pos, idx):
    tri = pos[idx]
    vol = np.einsum('ij,ij->i', tri[:, 0], np.cross(tri[:, 1], tri[:, 2])).sum() / 6.0
    if vol < 0:
        return idx[:, [0, 2, 1]], True
    return idx, False

def is_closed(idx):
    e = np.sort(np.concatenate([idx[:, [0, 1]], idx[:, [1, 2]], idx[:, [2, 0]]]), axis=1)
    _, counts = np.unique(e, axis=0, return_counts=True)
    return bool((counts == 2).all())

def make_box(mn, mx):
    x0, y0, z0 = mn; x1, y1, z1 = mx
    pos = np.array([[x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0],
                    [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]], dtype=np.float64)
    idx = np.array([[0, 3, 2], [0, 2, 1], [4, 5, 6], [4, 6, 7], [0, 4, 7], [0, 7, 3],
                    [1, 2, 6], [1, 6, 5], [0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2]], dtype=np.int64)
    return pos, idx

def part_components(parts, tol=0.004):
    """Group parts whose bounding boxes touch (within tol). Returns lists of part indices, largest first."""
    bb = [(p['pos'].min(0), p['pos'].max(0)) for p in parts]
    n = len(parts); parent = list(range(n))
    def f(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]; i = parent[i]
        return i
    for i in range(n):
        for k in range(i + 1, n):
            a, b = bb[i], bb[k]
            if (a[0] - tol <= b[1]).all() and (b[0] - tol <= a[1]).all(): parent[f(i)] = f(k)
    comp = {}
    for i in range(n): comp.setdefault(f(i), []).append(i)
    return sorted(comp.values(), key=len, reverse=True), bb

def auto_bridge(parts, tol=0.004, max_gap=0.12, min_extent=0.02, post=0.03):
    """Join floating groups to the main body with small stub boxes (a post/stem across the gap)."""
    comps, bb = part_components(parts, tol)
    out = []
    for c in comps[1:]:
        cmin = np.min([bb[i][0] for i in c], axis=0); cmax = np.max([bb[i][1] for i in c], axis=0)
        if (cmax - cmin).max() < min_extent: continue          # tiny decorative part: not bridged
        best = None
        for i in c:
            for k in comps[0]:
                A, B = bb[i], bb[k]
                d = np.maximum(0, np.maximum(A[0] - B[1], B[0] - A[1])); dist = float(np.linalg.norm(d))
                if best is None or dist < best[0]: best = (dist, i, k, d)
        dist, i, k, d = best
        if dist > max_gap or dist <= tol: continue
        A, B = bb[i], bb[k]; axis = int(np.argmax(d))
        if A[1][axis] < B[0][axis]: lo, hi = A[1][axis] - 0.003, B[0][axis] + 0.003
        else: lo, hi = B[1][axis] - 0.003, A[0][axis] + 0.003
        bmin = np.zeros(3); bmax = np.zeros(3); bmin[axis] = lo; bmax[axis] = hi
        for ax in range(3):
            if ax == axis: continue
            ov_lo = max(A[0][ax], B[0][ax]); ov_hi = min(A[1][ax], B[1][ax])
            if ov_hi > ov_lo:
                c0 = (ov_lo + ov_hi) / 2; half = min((ov_hi - ov_lo) / 2, post / 2)
            else:
                c0 = (min(A[1][ax], B[1][ax]) + max(A[0][ax], B[0][ax])) / 2; half = post / 2
            bmin[ax] = c0 - half; bmax[ax] = c0 + half
        bp, bi = make_box(bmin, bmax)
        out.append({'name': f"Bridge_{len(out) + 1}", 'pos': bp, 'idx': bi, 'mat': parts[k]['mat'], 'bridge_to': parts[k]['name']})
    return out

def stem_of(name):
    return re.sub(r'[_\-\d\.]+$', '', name)

def bake_normals(pos, idx, crease_deg=40.0):
    """Return corner-expanded arrays welded back to an indexed mesh (pos, nrm, uvkey)."""
    tri = pos[idx]
    fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = np.linalg.norm(fn, axis=1)
    ok = area > 1e-12
    idx = idx[ok]; fn = fn[ok]; area = area[ok]
    fnu = fn / area[:, None]
    F = len(idx)
    key = np.round(pos / 1e-5).astype(np.int64)
    _, vid = np.unique(key, axis=0, return_inverse=True)
    vid = vid.reshape(-1)
    corners = idx.reshape(-1)
    vid_c = vid[corners]
    face_of_corner = np.repeat(np.arange(F), 3)
    order = np.argsort(vid_c, kind='stable')
    sv = vid_c[order]
    starts = np.flatnonzero(np.r_[True, sv[1:] != sv[:-1]])
    ends = np.r_[starts[1:], len(sv)]
    cos_t = math.cos(math.radians(crease_deg))
    cn = np.zeros((3 * F, 3))
    for s, e in zip(starts, ends):
        cs = order[s:e]; fs = face_of_corner[cs]
        f_n = fnu[fs]; w = f_n * area[fs][:, None]
        mask = (f_n @ f_n.T) > cos_t
        sums = mask.astype(np.float64) @ w
        ln = np.linalg.norm(sums, axis=1, keepdims=True); ln[ln == 0] = 1
        cn[cs] = sums / ln
    cpos = pos[corners]
    return cpos, cn

def weld(cpos, cn, cuv=None):
    cols = [np.round(cpos / 1e-6).astype(np.int64), np.round(cn * 1000).astype(np.int64)]
    if cuv is not None: cols.append(np.round(cuv * 10000).astype(np.int64))
    k = np.concatenate(cols, axis=1)
    _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1)
    pos = cpos[first].astype(np.float32); nrm = cn[first].astype(np.float32)
    uv = cuv[first].astype(np.float32) if cuv is not None else None
    return pos, nrm, uv, inv.reshape(-1, 3).astype(np.uint32)

def planar_uv(pos, face_dir=-1):
    mn = pos.min(0); mx = pos.max(0)
    w = max(mx[0] - mn[0], 1e-9); h = max(mx[1] - mn[1], 1e-9)
    u = (mx[0] - pos[:, 0]) / w if face_dir < 0 else (pos[:, 0] - mn[0]) / w   # viewed from -Z, +X is on the left
    v = (mx[1] - pos[:, 1]) / h
    return np.stack([u, v], axis=1)

# ---------------------------------------------------------------- profiles
PROFILES = {
  'patient': {
    'rules': [
      (r'^Tooth_U_\d+$', 'Teeth_Upper'), (r'^Tooth_L_\d+$', 'Teeth_Lower'),
      (r'^(Finger_R_\d|Thumb_R|Hand_R)$', 'Hand_R'), (r'^(Finger_L_\d|Thumb_L|Hand_L)$', 'Hand_L'),
      (r'^ECG_Electrode.*$', 'ECG_Electrodes'), (r'^Eyebrow_[RL]$', 'Eyebrows'),
      (r'^Closed_Eyelid_[RL]$', 'Eyelids'), (r'^Ear_[RL]$', 'Ears'),
    ],
    'uv': {}, 'ground': 'y', 'center_xz': False,
  },
  'workstation': {
    'rules': [
      (r'^(Absorbent_.*|Rear_Vent_Slat.*|Panel_Screw.*|Chassis_Seam.*|Castor_.*|Side_Hose_Hook.*|Top_Handle_.*|'
       r'Base_Chassis|Base_Front_Bumper|Vertical_Support_Column|Front_Service_Panel|Upper_Workstation_Housing|'
       r'Upper_Front_Bezel|Display_Bezel|Display_Glass_Surface|Flowmeter_Housing_\d|Flowmeter_Tube_\d|'
       r'Bellows_Chamber_Frame|Bellows_Inner_Core|Absorber_Top_Cap|Absorber_Bottom_Cap|APL_Valve_Base)$', 'Static'),
      (r'^Display_Softkey_\d$', 'Display_Softkeys'),
      (r'^Drawer_(\d)_(Front|Handle)$', r'Drawer_\1'),
      (r'^Rotary_Control(_Cap)?_(\d)$', r'Rotary_Control_\2'),
      (r'^(Breathing_Circuit_Port|Port_Inner_Ring)_(\d)$', r'Breathing_Circuit_Port_\2'),
    ],
    'uv': {'Display_Black_Panel': -1}, 'ground': 'y', 'center_xz': False,
    'drop': [r'^Panel_Screw.*$'],                 # decorative screws floated 3 cm in front of the housing
    'auto_bridge': {'max_gap': 0.12, 'min_extent': 0.02, 'post': 0.03},
  },
  'monitor': {
    'rules': [
      (r'^(Rear_Vent_Slot_\d+|Housing_Screw_.*|VESA_Mount_Boss_.*|Stand_Rubber_Foot_.*|Monitor_Rear_Mount_Plate|'
       r'Monitor_Stand_.*|Monitor_Main_Housing|Monitor_Front_Bezel)$', 'Static'),
      (r'^Monitor_Softkey_\d$', 'Monitor_Softkeys'), (r'^Monitor_Encoder_(Base|Cap)$', 'Monitor_Encoder'),
    ],
    'uv': {'Monitor_Display_Flat_Surface': -1}, 'ground': 'y', 'center_xz': False,
    # The stand socket ends 4.3 cm below the rear mount plate: bridge the gap so the monitor is attached.
    'add_boxes': [('Monitor_Stand_Neck', (-0.024, 0.055, 0.044), (0.024, 0.112, 0.072), 'Monitor_Stand_Socket')],
    'drop': [r'^Monitor_Display_Glass$'],   # opaque glass in front of the display would hide the texture
  },
}

def _p(rules=None, scale=1.0, ground='y', stem=True):
    return {'rules': rules or [], 'uv': {}, 'ground': ground, 'center_xz': False, 'scale': scale, 'stem': stem}

def _ab(profile, **kw):
    profile['auto_bridge'] = dict({'max_gap': 0.12, 'min_extent': 0.02, 'post': 0.03}, **kw)
    return profile

PROFILES.update({
    'laryngoscope': _p([(r'^Handle_Base_(Cap|Seam)$', 'Handle_Base'), (r'^Blade_Scoop_Plate_\d$', 'Blade_Scoop'),
                        (r'^Blade_(Mount_Collar|Locking_Stud)$', 'Blade_Mount_Collar')], scale=0.5, ground='none'),
    'ett': _p([(r'^ETT_Cuff_(Proximal|Distal)_Seam$', 'ETT_Cuff_Inflatable'), (r'^ETT_Pilot_(Line|Valve)$', 'ETT_Pilot_Balloon'),
               (r'^ETT_(15mm_Connector|Connector_Rim)$', 'ETT_15mm_Connector'), (r'^ETT_CM_Mark_\d+$', 'ETT_CM_Marks')],
              scale=(1.0, 1.0, 0.5), ground='none'),
    'table': _p([(r'^Table_Caster_.*$', 'Table_Casters'), (r'^(Side_Rail_|Rail_Clamp_).*$', 'Table_Side_Rails'),
                 (r'^Table_(Top_Main|Head_Segment|Leg_Segment)$', 'Table_Segments'),
                 (r'^(Lift_Column|Hydraulic_Cover|Base_Foot)$', 'Table_Base')]),
    'light': dict(_p([(r'^.*$', 'Static')], ground='none', stem=False),
                  # Original has only the right-hand arm; mirror it so the left head is carried too.
                  add_boxes=[('Arm_A_L', (-0.367, -0.444, -0.025), (0.007, -0.296, 0.025), 'Arm_A'),
                             ('Arm_Joint_A_L', (-0.405, -0.465, -0.045), (-0.315, -0.375, 0.045), 'Arm_Joint_A'),
                             ('Arm_B_L', (-0.629, -0.55, -0.022), (-0.351, -0.4, 0.022), 'Arm_B')],
                  auto_bridge={'max_gap': 0.15, 'min_extent': 0.02, 'post': 0.03}),
    'shell': _p([], ground='none', stem=False),
    'trolley': _p([(r'^Trolley_(Base|Cabinet)$', 'Trolley_Body'), (r'^Push_Handle_.*$', 'Trolley_Push_Handle'),
                   (r'^Drawer_(\d)_(Front|Handle)$', r'Drawer_\1')]),
    'mayo': _p([(r'^(Mayo_Tray|Tray_Rim_.*)$', 'Mayo_Tray'), (r'^Mayo_(Base_Hub|Base_Leg_\d|Caster_\d)$', 'Mayo_Base'),
                (r'^Mayo_(Column|Height_Collar)$', 'Mayo_Column')]),
    'ivstand': _p([(r'^IV_(Base_Hub|Base_Leg_\d|Caster_\d)$', 'IV_Base'), (r'^IV_Hook_.*$', 'IV_Hooks'),
                   (r'^IV_Bag_(Body|Label|Port)$', 'IV_Bag')]),
    'suction': _p([(r'^Suction_(Base|Front_Panel)$', 'Suction_Base'), (r'^Canister_(Lid|Port_\d)$', 'Canister_Lid')]),
    'gas': _p([(r'^(Oxygen|Medical_Air|Vacuum)_(Socket_Rim|Color_Ring|Socket_Opening|Label)$', r'\1_Outlet')], ground='none'),
    'cylinder': _p([(r'^(Oxygen_Cylinder_Body|Cylinder_Shoulder|Cylinder_Neck)$', 'Cylinder_Body'),
                    (r'^(Cylinder_Valve_Block|Valve_Stem|Valve_Handwheel)$', 'Cylinder_Valve'),
                    (r'^Regulator_.*$', 'Regulator')]),
    'prop': _p([], ground='none'),
    'propground': _p([], ground='y'),
})

def process(src, dst, profile_name):
    prof = PROFILES[profile_name]
    j, parts = read_parts(src)
    mat_names = [m['name'] for m in j['materials']]
    drops = [re.compile(p) for p in prof.get('drop', [])]
    parts = [p for p in parts if not any(d.match(p['name']) for d in drops)]
    sc = np.array(prof.get('scale', 1.0), dtype=np.float64)
    for p in parts: p['pos'] = p['pos'] * sc
    for (bname, bmn, bmx, like) in prof.get('add_boxes', []):
        bp, bi = make_box(bmn, bmx)
        src_mat = [q['mat'] for q in parts if q['name'] == like][0]
        parts.append({'name': bname, 'pos': bp, 'idx': bi, 'mat': src_mat})
    comps_before = len(part_components(parts)[0])
    if prof.get('auto_bridge'):
        parts.extend(auto_bridge(parts, **prof['auto_bridge']))
    comps_after = len(part_components(parts)[0])
    flipped = 0; open_inverted = 0; double_sided = set()
    for p in parts:
        tri = p['pos'][p['idx']]
        vol = np.einsum('ij,ij->i', tri[:, 0], np.cross(tri[:, 1], tri[:, 2])).sum() / 6.0
        if vol < 0:
            if is_closed(p['idx']):
                p['idx'] = p['idx'][:, [0, 2, 1]]; flipped += 1
            else:
                open_inverted += 1; double_sided.add(p['mat'])
    # offset: lowest point to y = 0
    allp = np.concatenate([p['pos'] for p in parts])
    off = np.zeros(3)
    if prof['ground'] == 'y': off[1] = -allp[:, 1].min()
    if prof['center_xz']:
        off[0] = -(allp[:, 0].min() + allp[:, 0].max()) / 2; off[2] = -(allp[:, 2].min() + allp[:, 2].max()) / 2
    for p in parts: p['pos'] = p['pos'] + off
    # grouping
    groups = {}
    stem_count = collections.Counter(stem_of(p['name']) for p in parts if 'bridge_to' not in p) if prof.get('stem') else {}
    group_of = {}
    for p in parts:
        if 'bridge_to' in p: continue
        gname = p['name']
        for pat, tmpl in prof['rules']:
            m = re.match(pat, p['name'])
            if m:
                gname = m.expand(tmpl) if '\\' in tmpl else tmpl; break
        else:
            if prof.get('stem') and stem_count.get(stem_of(p['name']), 0) > 1 and stem_of(p['name']): gname = stem_of(p['name'])
        group_of[p['name']] = gname
    for p in parts:
        if 'bridge_to' in p:
            key = (group_of.get(p['bridge_to'], p['bridge_to']), p['mat'])
            groups.setdefault(key, []).append((p, True)); continue
        gname = p['name']; merged = False
        for pat, tmpl in prof['rules']:
            m = re.match(pat, p['name'])
            if m:
                gname = m.expand(tmpl) if '\\' in tmpl else tmpl; merged = True; break
        if not merged and prof.get('stem') and stem_count.get(stem_of(p['name']), 0) > 1 and stem_of(p['name']):
            gname = stem_of(p['name']); merged = True
        if p['name'] in prof['uv']: gname = p['name']; merged = False
        key = (gname, p['mat'])
        groups.setdefault(key, []).append((p, merged))
    per_group_mats = {}
    for (g, mt) in groups: per_group_mats.setdefault(g, set()).add(mt)
    out = []
    tri_in = sum(len(p['idx']) for p in parts)
    for (g, mt), items in groups.items():
        pos_list = []; idx_list = []; base = 0
        for p, _ in items:
            pos_list.append(p['pos']); idx_list.append(p['idx'] + base); base += len(p['pos'])
        pos = np.concatenate(pos_list); idx = np.concatenate(idx_list)
        name = g if len(per_group_mats[g]) == 1 else f"{g}__{mat_names[mt]}"
        cpos, cn = bake_normals(pos, idx)
        cuv = None
        if g in prof['uv']:
            cuv = planar_uv(cpos, prof['uv'][g])
        P, N, UV, I = weld(cpos, cn, cuv)
        out.append({'name': name, 'pos': P, 'nrm': N, 'uv': UV, 'idx': I, 'mat': mt})
    # ---- write
    bin_chunks = []; views = []; accs = []; meshes = []; nodes = [{'name': 'world', 'children': []}]
    def add_view(arr, target):
        data = arr.tobytes(); pad = (-len(data)) % 4
        off_ = sum(len(c) for c in bin_chunks)
        bin_chunks.append(data + b'\x00' * pad)
        views.append({'buffer': 0, 'byteOffset': off_, 'byteLength': len(data), 'target': target})
        return len(views) - 1
    for o in out:
        attrs = {}
        v = add_view(o['pos'], 34962)
        accs.append({'bufferView': v, 'componentType': 5126, 'count': len(o['pos']), 'type': 'VEC3',
                     'min': [float(x) for x in o['pos'].min(0)], 'max': [float(x) for x in o['pos'].max(0)]})
        attrs['POSITION'] = len(accs) - 1
        v = add_view(o['nrm'], 34962)
        accs.append({'bufferView': v, 'componentType': 5126, 'count': len(o['nrm']), 'type': 'VEC3'})
        attrs['NORMAL'] = len(accs) - 1
        if o['uv'] is not None:
            v = add_view(o['uv'], 34962)
            accs.append({'bufferView': v, 'componentType': 5126, 'count': len(o['uv']), 'type': 'VEC2'})
            attrs['TEXCOORD_0'] = len(accs) - 1
        v = add_view(o['idx'].reshape(-1), 34963)
        accs.append({'bufferView': v, 'componentType': 5125, 'count': int(o['idx'].size), 'type': 'SCALAR'})
        meshes.append({'name': o['name'], 'primitives': [{'attributes': attrs, 'indices': len(accs) - 1, 'material': o['mat']}]})
        nodes.append({'name': o['name'], 'mesh': len(meshes) - 1})
        nodes[0]['children'].append(len(nodes) - 1)
    binary = b''.join(bin_chunks)
    materials = copy.deepcopy(j['materials'])
    for mi in double_sided: materials[mi]['doubleSided'] = True
    doc = {'asset': {'version': '2.0', 'generator': 'optimize_glb.py (Anesthesia Simulator 3D)'},
           'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': nodes, 'meshes': meshes,
           'materials': materials, 'accessors': accs, 'bufferViews': views,
           'buffers': [{'byteLength': len(binary)}]}
    jb = json.dumps(doc, separators=(',', ':')).encode(); jb += b' ' * ((-len(jb)) % 4)
    total = 12 + 8 + len(jb) + 8 + len(binary)
    with open(dst, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, total))
        f.write(struct.pack('<II', len(jb), 0x4E4F534A)); f.write(jb)
        f.write(struct.pack('<II', len(binary), 0x004E4942)); f.write(binary)
    tri_out = sum(len(o['idx']) for o in out)
    return {'meshes_in': len(parts), 'meshes_out': len(out), 'tris_in': tri_in, 'tris_out': tri_out,
            'verts_out': sum(len(o['pos']) for o in out), 'flipped': flipped, 'open_inverted': open_inverted,
            'double_sided_materials': len(double_sided), 'components_before': comps_before, 'components_after': comps_after, 'offset': off.tolist(),
            'bytes': total}

# Floating-part fixes for props (applied after PROFILES is complete).
for _name in ('trolley', 'mayo', 'suction'):
    _ab(PROFILES[_name])
PROFILES['monitor']['auto_bridge'] = {'max_gap': 0.06, 'min_extent': 0.02, 'post': 0.03}
PROFILES['patient']['auto_bridge'] = {'max_gap': 0.06, 'min_extent': 0.05, 'post': 0.08}

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('src'); ap.add_argument('dst'); ap.add_argument('--profile', required=True, choices=PROFILES)
    a = ap.parse_args()
    print(json.dumps(process(a.src, a.dst, a.profile)))


