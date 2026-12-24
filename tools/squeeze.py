"""Makes the copy of the project that gets exported smaller, so that the zip stays under 100 MB. Never run it on the project itself.
Usage: python3 tools/squeeze.py <copy of the project> <cache folder> <basisu>     (GODOT = the engine, default "godot")

Everything keeps its full resolution. What gets smaller:
- Colours, and the relief of walls and floors: the graphics-card formats DXT1 and RGTC hardly compress. Basis Universal (ETC1S) needs a
  third of the space, and the engine turns it back into such a format while loading. Godot's own importer only knows the bigger UASTC kind.
- Relief and surface of the painted people: Basis is too coarse for those (faces and white suits get blotches). They stay what they are, but
  parts of the sheet that no triangle uses are emptied, and blocks that look the same are made the same (tools/squeeze_blocks.py).
- Portraits, icons and the town map: high quality WebP instead of lossless.
- Models: precision nobody can see is rounded away (tools/squeeze_models.gd). Then models and scenes are compressed as one block each
  instead of 4 KB at a time; the engine reads it just the same.
"""
import hashlib
import io
import os
import pathlib
import re
import struct
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

import zstandard
from PIL import Image

import squeeze_blocks

DXT1, RGTC_RG = 17, 21
BASIS, RGBA8 = 3, 4              # how the .ctex says it
AS_RG, AS_RGB = 0, 1             # what Godot turns it into (BasisDecompressFormat), plus a flag for KTX2
KTX2 = 0x80000000
WEBP = 2
PICTURES = ("assets/ui/characters/", "assets/town/map.png", "assets/ui/icons/")

stage, cache, basisu = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve(), os.path.abspath(sys.argv[3])
if (stage / ".git").exists():
    sys.exit("this is the project itself, not a copy")
cache.mkdir(parents=True, exist_ok=True)


def options(name, normal, person):
    if normal:
        return ["-q", "255", "-normal_map", "-separate_rg_to_color_alpha", "-mip_renorm"]
    return ["-q", "255" if person else "160"]   # tiled colours look the same either way


def textures():
    """(source, .ctex, kind of data, size, mipmaps, format) of every imported picture"""
    for imported in sorted((stage / "assets").rglob("*.import")):
        found = re.search(r'path(?:\.s3tc)?="res://(.+?\.ctex)"', imported.read_text())
        if found and (stage / found[1]).exists():
            yield (imported.with_suffix(""), stage / found[1], *struct.unpack("<4I", (stage / found[1]).read_bytes()[36:52]))


def replace(source, ctex, new):
    ctex.write_bytes(new)
    # Godot imports a file again when its result isn't the one it remembers
    note = next(ctex.parent.glob(source.name + "-" + ctex.name.split("-")[-1].split(".")[0] + ".md5"))
    note.write_text(re.sub(r'dest_md5="\w+"', 'dest_md5="%s"' % hashlib.md5(new).hexdigest(), note.read_text()))


def cached(ending, make, *what):
    """The result of make(file), kept under a name that depends on everything in `what`."""
    file = cache / (hashlib.md5(b"".join(what)).hexdigest() + ending)
    if not file.exists():
        fresh = file.with_suffix(".new")
        make(fresh)
        fresh.rename(file)
    return file.read_bytes()


def basis(texture):
    source, ctex, _, size, mips, fmt = texture
    how = options(source.stem, fmt == RGTC_RG, source.parent.name == "characters")
    ktx = cached(".ktx2", lambda out: subprocess.run([basisu, str(source), "-ktx2", "-mipmap", *how, "-no_multithreading", "-output_file", str(out)],
                                                     check=True, stdout=subprocess.DEVNULL), source.read_bytes(), " ".join(how).encode())
    assert struct.unpack("<2I", ktx[20:28]) == (size & 0xffff, size >> 16), source
    assert struct.unpack("<I", ktx[40:44])[0] == mips + 1, source
    replace(source, ctex, ctex.read_bytes()[:36] + struct.pack("<6I", BASIS, size, mips, RGBA8, len(ktx) + 4, KTX2 | (AS_RG if fmt == RGTC_RG else AS_RGB)) + ktx)


def blocks(texture):
    source, ctex, _, size, _, fmt = texture
    old, triangles = ctex.read_bytes(), (cache / (source.stem.rsplit("_", 1)[0] + ".uv"))
    triangles = triangles.read_bytes() if source.parent.name == "characters" else None
    code = pathlib.Path(squeeze_blocks.__file__).read_bytes()
    replace(source, ctex, cached(".blocks", lambda out: out.write_bytes(squeeze_blocks.squeeze(old, size & 0xffff, fmt == RGTC_RG, triangles)), old, triangles or b"", code))


def picture(texture):
    source, ctex, _, size, mips, fmt = texture
    out = io.BytesIO()
    Image.open(source).save(out, "WEBP", quality=93, method=6, alpha_quality=100)
    if mips == 0 and out.tell() < ctex.stat().st_size:
        replace(source, ctex, ctex.read_bytes()[:36] + struct.pack("<5I", WEBP, size, 0, fmt, out.tell()) + out.getvalue())


def repack(path):
    """RSCC is Godot's container: magic, mode (2 = zstd), block size, full size, size of every block, blocks, magic. Nothing is lost."""
    data = path.read_bytes()
    if data[:4] != b"RSCC":
        return 0, 0
    mode, block, full = struct.unpack("<3I", data[4:16])
    if mode != 2:
        return 0, 0
    count = full // block + 1
    sizes = struct.unpack("<%dI" % count, data[16:16 + 4 * count])
    at, out, z = 16 + 4 * count, bytearray(), zstandard.ZstdDecompressor()
    for i, size in enumerate(sizes):
        want = block if i < count - 1 else full % block
        if want:
            out += z.decompress(data[at:at + size], max_output_size=want)
        at += size
    assert len(out) == full and data[at:at + 4] == b"RSCC", path
    whole = zstandard.ZstdCompressor(level=22).compress(bytes(out))
    new = b"RSCC" + struct.pack("<4I", 2, full + 1, full, len(whole)) + whole + b"RSCC"
    if len(new) >= len(data):
        return 0, 0
    path.write_bytes(new)
    return len(data), len(new)


def weight():
    return sum(t[1].stat().st_size for t in textures()) / 1e6


if __name__ == "__main__":
    before = weight()
    models = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", str(stage), "--script", "res://tools/squeeze_models.gd", "--", str(cache)],
                            capture_output=True, text=True)
    if models.returncode or "ERROR" in models.stdout + models.stderr:
        sys.exit("squeeze_models.gd failed:\n" + models.stdout + models.stderr)
    same, others, pictures = [], [], []
    for t in textures():
        source, _, kind, _, _, fmt = t
        if str(source.relative_to(stage)).startswith(PICTURES):
            pictures.append(t)
        elif kind == 0 and fmt in (DXT1, RGTC_RG) and source.suffix == ".jpg":
            unpainted = not (cache / (source.stem.rsplit("_", 1)[0] + ".uv")).exists() or source.parent.name != "characters"
            if source.stem.endswith("_albedo") or (unpainted and fmt == RGTC_RG):
                others.append(t)
            else:
                same.append(t)
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(basis, others))
        list(pool.map(picture, pictures))
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(blocks, same))
    print("textures: %.1f MB -> %.1f MB (%d as Basis, %d with repeated blocks, %d pictures)" % (before, weight(), len(others), len(same), len(pictures)))
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        files = [f for place in ("assets", "scenes", "resources") for f in (stage / place).rglob("*") if f.suffix in (".res", ".scn")]
        sizes = list(pool.map(repack, files))
    print("models and scenes: %.1f MB -> %.1f MB, %d of them" % (sum(s[0] for s in sizes) / 1e6, sum(s[1] for s in sizes) / 1e6, sum(s[1] > 0 for s in sizes)))
