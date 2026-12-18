"""Checks the Rust core inside a built APK.

Phones with 16 KB memory pages refuse a library whose parts are aligned to less, so every
loadable part of the 64-bit libraries must be aligned to at least 16384 bytes.

Usage: python3 tool/check_apk.py <app.apk>
"""

import struct
import sys
import zipfile

LIBRARY = "libfittin_ffi.so"
ABIS = {"arm64-v8a": 16384, "x86_64": 16384, "armeabi-v7a": 4096}
PT_LOAD = 1


def load_alignments(elf: bytes) -> list[int]:
    """The alignment of every loadable segment of an ELF file."""
    assert elf[:4] == b"\x7fELF", "not an ELF file"
    wide, little = elf[4] == 2, elf[5] == 1
    order = "<" if little else ">"
    if wide:
        offset, = struct.unpack_from(order + "Q", elf, 0x20)
        size, count = struct.unpack_from(order + "HH", elf, 0x36)
    else:
        offset, = struct.unpack_from(order + "I", elf, 0x1C)
        size, count = struct.unpack_from(order + "HH", elf, 0x2A)
    alignments = []
    for index in range(count):
        at = offset + index * size
        kind, = struct.unpack_from(order + "I", elf, at)
        if kind == PT_LOAD:
            # p_align is the last field of a program header in both layouts.
            fmt = "Q" if wide else "I"
            alignments.append(struct.unpack_from(order + fmt, elf, at + size - struct.calcsize(fmt))[0])
    return alignments


def check(apk_path: str) -> list[str]:
    problems = []
    with zipfile.ZipFile(apk_path) as apk:
        names = set(apk.namelist())
        for abi, needed in ABIS.items():
            name = f"lib/{abi}/{LIBRARY}"
            if name not in names:
                problems.append(f"{name} is missing")
                continue
            alignments = load_alignments(apk.read(name))
            if not alignments:
                problems.append(f"{name} has no loadable parts")
            elif min(alignments) < needed:
                problems.append(f"{name}: aligned to {min(alignments)} bytes, needs {needed}")
            else:
                print(f"- {name}: {len(alignments)} parts, aligned to {min(alignments)} bytes")
    return problems


if __name__ == "__main__":
    found = check(sys.argv[1])
    for problem in found:
        print(f"PROBLEM: {problem}", file=sys.stderr)
    sys.exit(1 if found else 0)
