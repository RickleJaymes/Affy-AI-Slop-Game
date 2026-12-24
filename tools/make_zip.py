"""Packs files into one folder of a zip and reads it back.
Usage: python3 tools/make_zip.py <out.zip> <folder> <files...>   (.txt files get Windows line ends)
The zip is plain Deflate, which every Windows opens by itself; libdeflate (pip install deflate) just does it more thoroughly."""
import os
import pathlib
import sys
import zipfile

LIMIT = float(os.environ.get("ZIP_LIMIT", "inf"))      # bytes; tools/export_windows.sh sets it for the small version

try:
    import deflate

    class Thorough:
        """Collects everything and compresses it in one go."""
        def __init__(self):
            self.parts = []

        def compress(self, data):
            self.parts.append(bytes(data))
            return b""

        def flush(self):
            return bytes(deflate.deflate_compress(b"".join(self.parts), 12))

    zipfile._get_compressor = lambda kind, level=None: Thorough()
except ImportError:
    print("module 'deflate' is missing, the zip gets about 2 MB bigger")

out, folder, files = sys.argv[1], sys.argv[2], [pathlib.Path(f) for f in sys.argv[3:]]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for f in files:
        if f.suffix == ".txt":
            z.writestr("%s/%s" % (folder, f.name), "\r\n".join(f.read_text().splitlines()) + "\r\n", zipfile.ZIP_DEFLATED)
        else:
            z.write(f, "%s/%s" % (folder, f.name))
size = pathlib.Path(out).stat().st_size
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None, "the zip is damaged"
    print("%s: %.1f MB, %s" % (out, size / 1e6, z.namelist()))
if size >= LIMIT:
    sys.exit("the zip is bigger than %d MB" % (LIMIT / 1e6))
