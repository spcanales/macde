import contextlib
import io
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

live = Path("live/config/includes.chroot")
check = runpy.run_path(str(live / "usr/local/sbin/macde-check"))
disk = {"type": "disk", "name": "sda"}


class Checks(unittest.TestCase):
    def scan(self, health=None, log="", node=disk):
        with contextlib.redirect_stdout(io.StringIO()):
            return list(check["diagnostics"]([node], log, lambda dev: health))

    def test_io(self):
        self.assertTrue(self.scan(True, "Buffer I/O error on dev sda2"))
        self.assertFalse(self.scan(True, "I/O error, dev sdaa"))

    def test_smart(self):
        self.assertTrue(self.scan(False))
        self.assertFalse(self.scan())

    def test_live(self):
        usb = dict(disk, children=[{"mountpoints": ["/run/live/medium"]}])
        self.assertFalse(self.scan(False, node=usb))

    def test_efi(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(Path, "exists", return_value=True):
            root = Path(tmp)
            with patch.dict(check["installed"].__globals__, {"output": lambda *a: "gpt"}):
                self.assertEqual(len(list(check["installed"](root))), 3)
                for file in ("boot/grub/grub.cfg", "etc/fstab", "boot/efi/EFI/debian/grubx64.efi"):
                    (root / file).parent.mkdir(parents=True, exist_ok=True)
                    (root / file).write_text("test")
                self.assertFalse(list(check["installed"](root)))

    def test_sequence(self):
        sequence = (live / "etc/calamares/settings.conf").read_text().split("- exec:")[1]
        self.assertLess(sequence.index("macdepre"), sequence.index("partition"))
        self.assertLess(sequence.index("bootloader"), sequence.index("macdepost"))
        self.assertLess(sequence.index("macdepost"), sequence.index("umount"))
        self.assertNotIn("unsafe-io", sequence)
        self.assertLess(sequence.index("luksbootkeyfile"), sequence.index("fstab"))

    def test_desktop_launcher(self):
        hook = Path("live/config/hooks/live/030-calamares.hook.chroot").read_text()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            apps = root / "usr/share/applications"
            apps.mkdir(parents=True)
            (root / "usr/bin").mkdir()
            entry = apps / "install-debian.desktop"
            shutil.copy(live / "usr/share/applications/install-debian.desktop", entry)
            (apps / "calamares-install-debian.desktop").write_text("[Desktop Entry]\n")
            hook = hook.replace("/usr/", tmp + "/usr/")
            for command in ("install-debian", "calamares-install-debian"):
                exe = root / "usr/bin" / command
                exe.touch(mode=0o755)
                for _ in range(2):
                    subprocess.run(["sh", "-c", hook], check=True)
                self.assertIn("Exec=" + command, entry.read_text().splitlines())
            duplicate = apps / "calamares-install-debian.desktop"
            self.assertEqual(duplicate.read_text().count("NoDisplay=true"), 1)


class Builder(unittest.TestCase):
    def test_invalidation(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for folder in ("installer", "pkg", "live"):
                shutil.copytree(folder, root / folder)
            commands = {
                "lb": """echo "$1" >> "$LOG"
case "$1" in
  bootstrap) mkdir -p chroot/tmp chroot/boot ;;
  binary) echo iso > macde-live-amd64-amd64.hybrid.iso ;;
esac""",
                "curl": 'echo cache > "$4"',
                "chroot": 'echo "$2" >> "$LOG"',
                "dpkg-deb": 'echo deb > "$3"',
                "findmnt": "echo /",
                "cp": 'if [ "$2" = --reflink=auto ]; then shift 2; set -- -a "$@"; fi\n/bin/cp "$@"',
                "find": """case "$*" in
  *-printf*) exit 0 ;;
  *) /usr/bin/find "$@" ;;
esac""",
            }
            for cmd, body in commands.items():
                (root / cmd).write_text("#!/bin/sh\n" + body + "\n")
                (root / cmd).chmod(0o755)
            log = root / "log"
            env = dict(PATH=tmp + ":" + os.environ["PATH"], LOG=str(log), HOME=tmp)
            for file in (None, "pkg/macde-defaults/theme", "live/packages"):
                if file:
                    (root / file).write_text("changed")
                result = subprocess.run(["bash", "installer/build-live.sh"], env=env,
                                        cwd=root, capture_output=True, text=True)
                self.assertEqual(result.returncode, 0, result.stderr)
            stages = log.read_text().splitlines()
            self.assertEqual(stages.count("bootstrap"), 2)
            self.assertEqual(stages.count("dpkg"), 1)
            self.assertEqual(stages.count("binary"), 3)
