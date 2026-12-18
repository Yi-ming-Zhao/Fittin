"""Tests for check_apk.py with hand-made libraries.

Run: python3 -m unittest discover -s tool -p "test_*.py"   (from next/app/)
"""

import struct
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_apk  # noqa: E402

PT_LOAD, PT_DYNAMIC = 1, 2


def elf64(segments: list[tuple[int, int]]) -> bytes:
    """A 64-bit little-endian ELF with only program headers of (type, alignment)."""
    header = bytearray(64)
    header[:6] = b"\x7fELF\x02\x01"
    struct.pack_into("<Q", header, 0x20, 64)
    struct.pack_into("<HH", header, 0x36, 56, len(segments))
    body = b"".join(struct.pack("<II6Q", kind, 0, 0, 0, 0, 0, 0, align) for kind, align in segments)
    return bytes(header) + body


def elf32(segments: list[tuple[int, int]]) -> bytes:
    header = bytearray(52)
    header[:6] = b"\x7fELF\x01\x01"
    struct.pack_into("<I", header, 0x1C, 52)
    struct.pack_into("<HH", header, 0x2A, 32, len(segments))
    body = b"".join(struct.pack("<8I", kind, 0, 0, 0, 0, 0, 0, align) for kind, align in segments)
    return bytes(header) + body


GOOD = {
    "arm64-v8a": elf64([(PT_LOAD, 0x4000), (PT_DYNAMIC, 8), (PT_LOAD, 0x4000)]),
    "x86_64": elf64([(PT_LOAD, 0x10000)]),
    "armeabi-v7a": elf32([(PT_LOAD, 0x1000), (PT_DYNAMIC, 4)]),
}


class CheckApk(unittest.TestCase):
    def problems(self, libraries: dict[str, bytes]) -> list[str]:
        with tempfile.TemporaryDirectory() as folder:
            apk = Path(folder) / "app.apk"
            with zipfile.ZipFile(apk, "w") as archive:
                for abi, data in libraries.items():
                    archive.writestr(f"lib/{abi}/libfittin_ffi.so", data)
            return check_apk.check(str(apk))

    def test_reads_only_loadable_parts_in_both_layouts(self) -> None:
        self.assertEqual(check_apk.load_alignments(GOOD["arm64-v8a"]), [0x4000, 0x4000])
        self.assertEqual(check_apk.load_alignments(GOOD["armeabi-v7a"]), [0x1000])

    def test_a_good_apk_has_no_problems(self) -> None:
        self.assertEqual(self.problems(GOOD), [])

    def test_one_part_aligned_to_4_kb_on_a_64_bit_phone_is_a_problem(self) -> None:
        bad = GOOD | {"arm64-v8a": elf64([(PT_LOAD, 0x4000), (PT_LOAD, 0x1000)])}
        self.assertEqual(self.problems(bad),
                         ["lib/arm64-v8a/libfittin_ffi.so: aligned to 4096 bytes, needs 16384"])
        bad = GOOD | {"x86_64": elf64([(PT_LOAD, 0x3FFF)])}
        self.assertEqual(len(self.problems(bad)), 1)

    def test_a_missing_or_empty_library_is_a_problem(self) -> None:
        missing = {abi: data for abi, data in GOOD.items() if abi != "armeabi-v7a"}
        self.assertEqual(self.problems(missing), ["lib/armeabi-v7a/libfittin_ffi.so is missing"])
        empty = GOOD | {"x86_64": elf64([(PT_DYNAMIC, 8)])}
        self.assertEqual(self.problems(empty), ["lib/x86_64/libfittin_ffi.so has no loadable parts"])

    def test_a_file_that_is_not_a_library_is_refused(self) -> None:
        with self.assertRaises(AssertionError):
            check_apk.load_alignments(b"not a library at all")


if __name__ == "__main__":
    unittest.main()
