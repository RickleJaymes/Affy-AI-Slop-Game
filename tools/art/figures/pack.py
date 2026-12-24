"""Packs the parts of MakeHuman's base mesh that the figures need into human.npz: one human, the ways its body and face can change, bone weights.
All of it was released as CC0 (see ASSETS_LICENSES.md). Usage: python3 pack.py <checkout of github.com/makehumancommunity/makehuman>"""
import json
import pathlib
import sys

import numpy as np

data = pathlib.Path(sys.argv[1]) / "makehuman/data"
verts, uvs, faces, fuv, groups, names = [], [], [], [], [], []
for line in open(data / "3dobjs/base.obj"):
    q = line.split()
    if not q:
        continue
    if q[0] == "v":
        verts.append([float(c) for c in q[1:4]])
    elif q[0] == "vt":
        uvs.append([float(c) for c in q[1:3]])
    elif q[0] == "g":
        if q[1] not in names:
            names.append(q[1])
        now = names.index(q[1])
    elif q[0] == "f":
        c = [t.split("/") for t in q[1:]]
        c += [c[-1]] * (4 - len(c))
        faces.append([int(t[0]) - 1 for t in c])
        fuv.append([int(t[1]) - 1 for t in c])
        groups.append(now)
skel = json.load(open(data / "rigs/default.mhskel"))
joints = {}
for bone, b in skel["bones"].items():
    joints[bone] = [skel["joints"][b["head"]], skel["joints"][b["tail"]]]
w = json.load(open(data / "rigs/default_weights.mhw"))["weights"]

targets = {}
def add(name, path):
    i, d = targets.setdefault(name, ([], []))
    for line in open(path):
        q = line.split()
        if len(q) == 4 and q[0] != "#":
            i.append(int(q[0]))
            d.append([float(c) for c in q[1:]])

T = data / "targets"
for part in "head forehead eyebrows neck eyes nose mouth ears chin cheek torso hip stomach buttocks armslegs breast".split():
    for f in sorted((T / part).glob("*.target")):
        n = f.stem
        if part == "breast" and ("young" not in n or "average" not in n.split("weight")[0]) and not n.startswith("breast-"):
            continue
        add(n[2:] if n[:2] in ("l-", "r-") else n, f)                    # both sides together
for f in sorted((T / "macrodetails").rglob("*.target")):
    n = f.stem
    if "baby" in n or "child" in n:
        continue
    add(n, f)
for f in sorted((T / "expression/units/caucasian").glob("*.target")):
    add("x-" + f.stem, f)

out = {"verts": np.array(verts, np.float32), "uvs": np.array(uvs, np.float32), "faces": np.array(faces, np.int32), "fuv": np.array(fuv, np.int32), "groups": np.array(groups, np.int16)}
names_t, start, idx, val = [], [0], [], []
for n, (i, d) in targets.items():
    if i:
        names_t.append(n)
        idx += i
        val += d
        start.append(len(idx))
out |= {"t_start": np.array(start, np.int32), "t_index": np.array(idx, np.uint16), "t_delta": np.array(val, np.float16)}
bones = [b for b in w if w[b]]
bi, bv, bw = [], [], []
for k, b in enumerate(bones):
    for i, x in w[b]:
        bi.append(k), bv.append(i), bw.append(x)
out |= {"w_bone": np.array(bi, np.uint8), "w_vert": np.array(bv, np.uint16), "w_value": np.array(bw, np.float32)}
out["names"] = np.frombuffer(json.dumps({"groups": names, "targets": names_t, "bones": bones, "joints": joints}).encode(), np.uint8)
np.savez_compressed(pathlib.Path(__file__).with_name("human.npz"), **out)
print(len(names_t), "targets", len(idx), "moves", len(bones), "bones")
