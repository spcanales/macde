"""Guest-only destructive regression. Never packaged in MacDE."""
import os
from pathlib import Path
import runpy
import subprocess as sp
import sys

r = runpy.run_path("/usr/local/sbin/macde-rescue")
check = r["require"]
check(os.getuid() == 0 and "boot=live" in Path("/proc/cmdline").read_text().split(), "Not Live")
check("QEMU" in Path("/sys/class/dmi/id/sys_vendor").read_text(), "Not QEMU")
disks = r["disks"]()
check(len(disks) == 2, "Unexpected hardware")
target, fault = sorted(disks, key=lambda d: d["path"])
for d, serial, path in ((target, "MACDE-QA-011", "/dev/vda"), (fault, "MACDE-FAULT-011", "/dev/vdb")):
    check(d["serial"] == serial and d["path"] == path and d["size"] == 24 << 30
          and r["idle"](d), "Not the disposable QA disk")


def run(*args):
    return sp.check_output(args, text=True, stderr=sp.STDOUT).strip()


def test():
    try:
        with open(fault["path"], "r+b", buffering=0) as bad:
            bad.write(bytes(4096))
            os.fsync(bad.fileno())
    except OSError as exc:
        check(exc.errno == 5, str(exc))
    else:
        sys.exit("Missing simulated EIO")
    try:
        r["guard"](fault["path"])
    except ValueError as exc:
        check("I/O" in str(exc), str(exc))
        print("PASS write EIO blocked", flush=True)
    else:
        sys.exit("EIO not detected")
    original = r["tables"](target)
    check(all(original), "Expected intact GPT")
    r["guard"](target["path"])
    with open(target["path"], "r+b", buffering=0) as disk:
        disk.seek(512)
        disk.write(b"BAD GPT!")
        os.fsync(disk.fileno())
    check(r["tables"](target) == [None, original[1]], "Fault failed")
    r["rebuild"](target, Path("/tmp"))
    check(r["tables"](target) == original, "GPT mismatch")
    print("PASS GPT reconstructed", flush=True)
    run("udevadm", "settle")
    efi = "/usr/local/sbin/macde-efi"
    label = run(efi, "scan")
    check(label.startswith("/dev/vda2 + /dev/vda1"), "No EFI: " + label)
    run("mount", "/dev/vda1", "/mnt")
    try:
        for file in Path("/mnt/EFI").rglob("*"):
            if file.name.lower() in ("bootx64.efi", "grubx64.efi"):
                print("Remove test loader", file, flush=True)
                file.unlink()
        check(not list(Path("/mnt/EFI").rglob("*.[eE][fF][iI]")), "Unexpected loaders")
    finally:
        run("umount", "/mnt")
    print("EFI missing, repairing", flush=True)
    print(run(efi, "repair", label))
    print("PASS both EFI loaders verified; boot disk without ISO", flush=True)


try:
    test()
except sp.CalledProcessError as exc:
    print(exc.output)
    raise
