import runpy
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

efi = runpy.run_path("pkg/macde-defaults/usr/local/sbin/macde-efi")


class Recovery(unittest.TestCase):
    def test_loader_preloads_gpt(self):
        loader = efi["loader"]
        with patch.dict(loader.__globals__, run=lambda *args: None):
            loader(self.base, "abcd")
        config = (self.base / "grub.cfg").read_text()
        self.assertLess(config.index("insmod part_gpt"), config.index("search "))
        self.assertIn("set prefix=($root)/boot/grub", config)

    def setUp(self):
        self.base = Path(self.enterContext(tempfile.TemporaryDirectory())).resolve()
        self.part = dict(type="part", fstype="ext4", uuid="aa", parttype="linux",
                         ro=False, mountpoints=[None])
        self.esp = dict(self.part, fstype="vfat", uuid="AB-CD", parttype=efi["ESP"])
        self.disk = dict(type="disk", pttype="gpt", ro=False, mountpoints=[None],
                         children=[self.part, self.esp])

    def test_filter(self):
        pairs = efi["pairs"]
        self.assertEqual(list(pairs([self.disk])), [(self.part, self.esp)])
        self.assertFalse(list(pairs([self.disk, self.disk])))
        for change in [dict(ro=True), dict(mountpoints=["/run/live/medium"]),
                       dict(pttype="dos"), dict(children=[self.part])]:
            self.assertFalse(list(pairs([dict(self.disk, **change)])))
        self.esp["mountpoints"] = ["/mnt"]
        self.assertFalse(list(pairs([self.disk])))

    def test_fstab(self):
        for rel in ("usr/local/bin/macde-control", "boot/grub/grub.cfg", "etc/fstab"):
            path = self.base / rel
            path.parent.mkdir(parents=True)
            path.write_text("test")
        validate = efi["validate"]
        with patch.dict(validate.__globals__, run=lambda *args: None):
            path.write_text("UUID=aa / ext4 defaults 0 1\nUUID=AB-CD /boot/efi vfat defaults 0 2\n")
            validate(self.base, self.part, self.esp)
            with self.assertRaises(ValueError):
                validate(self.base, self.part, dict(self.esp, uuid="EF-01"))
            path.unlink()
            path.symlink_to(self.base / "boot/grub/grub.cfg")
            with self.assertRaises(ValueError):
                validate(self.base, self.part, self.esp)

    def test_backup_and_deploy(self):
        src = self.base / "source"
        src.write_bytes(b"original")
        with patch.object(efi["os"], "sync", create=True):
            saved = efi["backup"](src, self.base, 8)
            self.assertEqual((self.base / saved.lstrip("/")).read_bytes(), b"original")
            with self.assertRaises(ValueError):
                efi["backup"](src, self.base, 12)
            efi["deploy"](self.base, src)
            src.write_bytes(b"new")
            efi["deploy"](self.base, src)
            for filename in efi["LOADERS"]:
                self.assertEqual((self.base / filename).read_bytes(), b"new")

    def test_foreign_efi_untouched(self):
        boot = self.base / "EFI/BOOT/BOOTX64.EFI"
        boot.parent.mkdir(parents=True)
        boot.write_bytes(b"foreign")
        with self.assertRaises(ValueError):
            efi["dedicated"](self.base)
        self.assertEqual(boot.read_bytes(), b"foreign")
        boot.unlink()
        (self.base / "EFI/Apple").mkdir()
        with self.assertRaises(ValueError):
            efi["dedicated"](self.base)
