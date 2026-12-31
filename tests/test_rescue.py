import runpy
import shutil
import subprocess
import tempfile
import struct
import zlib
import unittest
from pathlib import Path
from unittest.mock import patch

r = runpy.run_path("pkg/macde-defaults/usr/local/sbin/macde-rescue")


class Rescue(unittest.TestCase):
    def test_io(self):
        disk = dict(path="/dev/vda", ro=False, mountpoints=[None])
        for status in ((True, ["I/O error"]), (False, [])):
            with patch.dict(r["guard"].__globals__, disks=lambda: [disk], health=lambda dev: status):
                with self.assertRaises(ValueError):
                    r["guard"](disk["path"])

    @unittest.skipUnless(shutil.which("sgdisk"), "requires gdisk")
    def test_gpt(self):
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        path = folder / "disk.raw"
        with path.open("wb") as f:
            f.truncate(64 << 20)
        subprocess.run(["sgdisk", "-o", "-n", "1:2048:0", path], check=True)
        # Calamares reserves a full MiB at the beginning, unlike sgdisk.
        with path.open("r+b") as f:
            for offset in (512, path.stat().st_size - 512):
                f.seek(offset)
                header = bytearray(f.read(512))
                struct.pack_into("<Q", header, 40, 2048)
                struct.pack_into("<I", header, 16, 0)
                struct.pack_into("<I", header, 16, zlib.crc32(header[:92]))
                f.seek(offset)
                f.write(header)
        d = {"path": str(path), "serial": "TEST", "size": path.stat().st_size, "log-sec": 512}
        initial = r["tables"](d)
        for offset in (512, -512, 1024, -1024):
            with path.open("r+b") as f:
                f.seek(offset, 0 if offset > 0 else 2)
                f.write(b"corrupt!")
            self.assertEqual(r["tables"](d).count(None), 1)
            with patch.dict(r["rebuild"].__globals__, guard=lambda dev: None):
                r["rebuild"](d, folder)
            self.assertEqual(initial, r["tables"](d))
        with path.open("r+b") as f:
            f.seek(512)
            f.write(b"corrupt!")
            f.seek(-512, 2)
            f.write(b"corrupt!")
        with self.assertRaises(ValueError):
            r["tables"](d)
