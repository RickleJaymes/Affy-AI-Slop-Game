"""Packs files into one folder of a zip and reads it back.
Usage: python3 tools/make_zip.py <out.zip> <folder> <files...>   (.txt files get Windows line ends)"""
import pathlib
import sys
import zipfile

out, folder, files = sys.argv[1], sys.argv[2], [pathlib.Path(f) for f in sys.argv[3:]]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for f in files:
        if f.suffix == ".txt":
            z.writestr("%s/%s" % (folder, f.name), "\r\n".join(f.read_text().splitlines()) + "\r\n", zipfile.ZIP_DEFLATED)
        else:
            z.write(f, "%s/%s" % (folder, f.name))
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None, "the zip is damaged"
    print("%s: %.1f MB, %s" % (out, pathlib.Path(out).stat().st_size / 1e6, z.namelist()))
