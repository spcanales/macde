"""Disposable, compressed NBD disk for local QEMU install/reboot tests only."""
import os
import socket
import struct
import sys
import zlib
from pathlib import Path

BLOCK = 65536
SIZE = 24 << 30
LIMIT = 3 << 30
ZERO = bytes(BLOCK)


class Disk:
    def __init__(self):
        self.blocks = {}
        self.used = 0

    def transfer(self, offset, length, data=None):
        if offset < 0 or offset + length > SIZE or length > 32 << 20:
            raise ValueError("invalid request")
        result = bytearray()
        while length:
            index, start = divmod(offset, BLOCK)
            count = min(BLOCK - start, length)
            old = self.blocks.get(index, b"")
            page = zlib.decompress(old) if old else ZERO
            if data is None:
                result.extend(page[start:start + count])
            else:
                page = page[:start] + data[:count] + page[start + count:]
                data = data[count:]
                new = zlib.compress(page, 3) if page != ZERO else b""
                total = self.used + len(new) - len(old)
                if total > LIMIT:
                    raise MemoryError
                if new:
                    self.blocks[index] = new
                else:
                    self.blocks.pop(index, None)
                if total >> 27 != self.used >> 27:
                    print("MiB:", total >> 20, flush=True)
                self.used = total
            offset += count
            length -= count
        return result


def serve(conn, disk, fail_writes=False):
    with conn.makefile("rb") as stream:
        # NBD oldstyle: one anonymous export, flush supported, no write cache.
        conn.sendall(struct.pack(">8sQQI124x", b"NBDMAGIC", 0x420281861253, SIZE, 5))
        while header := stream.read(28):
            magic, op, cookie, offset, length = struct.unpack(">IIQQI", header)
            if magic != 0x25609513 or op == 2 or length > 32 << 20:
                return
            reply = b""
            error = 0
            try:
                if op == 0:
                    reply = disk.transfer(offset, length)
                elif op == 1:
                    data = stream.read(length)
                    if len(data) != length:
                        return
                    if fail_writes:
                        error = 5  # EIO on this disposable NBD export only.
                    else:
                        disk.transfer(offset, length, memoryview(data))
                elif op != 3:
                    error = 22
            except ValueError:
                error = 22
            except MemoryError:
                error = 28
            conn.sendall(struct.pack(">IIQ", 0x67446698, error, cookie) + reply)


if __name__ == "__main__":
    os.umask(0o077)
    path = Path(sys.argv[1])
    disk = Disk()
    with socket.socket(socket.AF_UNIX) as server:
        server.bind(str(path))
        server.listen(1)
        try:
            while True:
                conn, _ = server.accept()
                with conn:
                    try:
                        serve(conn, disk, sys.argv[2:] == ["--fail-writes"])
                    except (ConnectionError, struct.error):
                        pass
                print("Disconnected, MiB:", disk.used >> 20, flush=True)
        except KeyboardInterrupt:
            pass
        finally:
            path.unlink()
