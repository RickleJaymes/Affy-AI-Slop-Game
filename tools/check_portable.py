"""Checks that an exported .exe is portable: game data embedded, only Windows' own DLLs needed, a sensible size,
and the right icon in it. Usage: python3 tools/check_portable.py <file.exe> <icon.ico>"""
import pathlib
import struct
import sys

# Libraries that ship with every Windows 10/11 installation.
SYSTEM = {
    "advapi32", "avrt", "bcrypt", "comctl32", "comdlg32", "crypt32", "d3d9", "d3d11", "d3d12", "dbghelp", "dinput8",
    "dnsapi", "dwmapi", "dwrite", "dxgi", "gdi32", "hid", "imm32", "iphlpapi", "kernel32", "mf", "mfplat", "mfreadwrite",
    "msvcrt", "ncrypt", "ntdll", "ole32", "oleaut32", "opengl32", "propsys", "rpcrt4", "sapi", "secur32", "setupapi",
    "shell32", "shlwapi", "synchronization", "ucrtbase", "user32", "userenv", "uxtheme", "version", "wbemuuid",
    "combase", "shcore", "uiautomationcore", "winmm", "winspool", "wldap32", "ws2_32", "wsock32", "xinput1_4", "d2d1", "cfgmgr32", "dcomp", "wtsapi32",
}


def imports(data):
    pe = struct.unpack_from("<I", data, 60)[0]
    count, = struct.unpack_from("<H", data, pe + 6)
    opt_size, = struct.unpack_from("<H", data, pe + 20)
    sections = []
    for i in range(count):
        at = pe + 24 + opt_size + i * 40
        sections.append(struct.unpack_from("<IIII", data, at + 8))

    def offset(rva):
        for vsize, va, raw_size, raw in sections:
            if va <= rva < va + max(vsize, raw_size):
                return raw + rva - va
        raise ValueError("bad address")

    names = []
    for directory, step, name_at in ((1, 20, 12), (13, 32, 4)):   # normal and delay-loaded imports
        rva, = struct.unpack_from("<I", data, pe + 24 + 112 + directory * 8)
        at = offset(rva) if rva else None
        while at:
            name_rva, = struct.unpack_from("<I", data, at + name_at)
            if name_rva == 0:
                break
            start = offset(name_rva)
            names.append(data[start:data.index(b"\0", start)].decode().lower())
            at += step
    return names


def main():
    exe = pathlib.Path(sys.argv[1])
    data = exe.read_bytes()
    problems = []
    if data[-4:] != b"GDPC":
        problems.append("the game data is not embedded")
    if not 80e6 < len(data) < 400e6:
        problems.append("odd size")
    if len(sys.argv) > 2:
        ico = pathlib.Path(sys.argv[2]).read_bytes()
        missing = 0
        for i in range(struct.unpack_from("<H", ico, 4)[0]):
            size, at = struct.unpack_from("<II", ico, 6 + i * 16 + 8)
            missing += ico[at:at + size] not in data
        if missing:
            problems.append("%d sizes of the icon are missing" % missing)
    others = [p.name for p in exe.parent.iterdir() if p != exe]
    if others:
        problems.append("other files next to it: %s" % others)
    dlls = imports(data)
    foreign = [d for d in dlls if d.rsplit(".", 1)[0] not in SYSTEM and not d.startswith("api-ms-win-")]
    if foreign:
        problems.append("needs extra libraries: %s" % foreign)
    print("%s: %.1f MB, %d system libraries" % (exe.name, len(data) / 1e6, len(dlls)))
    print("NOT PORTABLE: " + "; ".join(problems) if problems else "PORTABLE: one file, nothing to install")
    return 1 if problems else 0


sys.exit(main())
