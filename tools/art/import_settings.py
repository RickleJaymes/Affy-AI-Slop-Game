"""Writes Godot import settings for the baked textures: GPU-compressed with mipmaps."""
import pathlib

root = pathlib.Path(__file__).resolve().parents[2] / "assets/textures"
for f in sorted(root.rglob("*.jpg")) + sorted(root.glob("*.png")):
    side = pathlib.Path(str(f) + ".import")
    if side.exists():
        continue
    normal = "1" if "_normal" in f.name else "0"
    side.write_text(f"""[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/textures/{f.relative_to(root).as_posix()}"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map={normal}
mipmaps/generate=true
detect_3d/compress_to=0
""")
