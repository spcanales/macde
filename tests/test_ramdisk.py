import io
import struct
import unittest
from unittest.mock import Mock

from installer.ramdisk import BLOCK, Disk, SIZE, serve


class RamDiskTests(unittest.TestCase):
    def test_sparse_partial(self):
        disk = Disk()
        disk.transfer(BLOCK - 1, 3, memoryview(b"abc"))
        disk.transfer(BLOCK, 1, b"x")
        self.assertEqual(disk.transfer(BLOCK - 2, 5), b"\0axc\0")
        disk.transfer(BLOCK - 1, 3, bytes(3))
        self.assertEqual(disk.used, 0)
        with self.assertRaises(ValueError):
            disk.transfer(SIZE, 512)

    def test_reconnect(self):
        disk = Disk()
        for op in (1, 0):
            conn = Mock()
            request = struct.pack(">IIQQI", 0x25609513, op, 99, 512, 512)
            conn.makefile.return_value = io.BytesIO(request + b"x" * (512 * op))
            serve(conn, disk)
            response = struct.pack(">IIQ", 0x67446698, 0, 99)
            conn.sendall.assert_called_with(response + b"x" * (512 if not op else 0))
