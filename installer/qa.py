"""Inspect the ISO in place and record operator-confirmed UEFI boot tests."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

ISO = Path(os.environ["ISO"]).resolve()
QA = Path("build/qa").resolve()


def read(*args):
    return subprocess.check_output(args, stderr=subprocess.STDOUT, text=True, errors="replace")


def digest():
    sha = hashlib.sha256()
    with ISO.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            sha.update(block)
    return sha.hexdigest()


def unattended():
    """Capture a cold boot. No keyboard, mouse or guest shell commands."""
    fw = Path(os.environ.get("QEMU_FW", "/opt/homebrew/share/qemu")).resolve()
    folder = QA / digest() / time.strftime("cold-%Y%m%d-%H%M%S")
    folder.mkdir(parents=True)
    print(folder, flush=True)
    args = ["qemu-system-x86_64", "-machine", "q35,accel=tcg", "-cpu", "max",
            "-smp", "4", "-m", "3584", "-vga", "std", "-display", "none",
            "-nic", "none", "-no-reboot", "-boot", "order=d", "-cdrom", str(ISO),
            "-device", "qemu-xhci", "-device", "usb-tablet", "-qmp", "stdio",
            "-drive", f"if=pflash,format=raw,readonly=on,file={fw / 'edk2-x86_64-code.fd'}",
            "-drive", f"if=pflash,format=raw,snapshot=on,file={fw / 'edk2-i386-vars.fd'}"]
    with subprocess.Popen(args, cwd=folder, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True) as vm:
        def execute(command, **kwargs):
            vm.stdin.write(json.dumps(dict(execute=command, arguments=kwargs)) + "\n")
            vm.stdin.flush()
            for line in vm.stdout:
                reply = json.loads(line)
                if "error" in reply:
                    raise RuntimeError(reply)
                if "return" in reply:
                    return
            raise RuntimeError("QEMU termino antes de la captura")

        try:
            execute("qmp_capabilities")
            start = time.monotonic()
            for seconds in [10, 45, 100, 160, 220, 280, 340, 400, 460, 520]:
                time.sleep(max(0, start + seconds - time.monotonic()))
                name = f"{seconds:03}.png"
                execute("screendump", filename=name, format="png")
                print(name, flush=True)
                if (folder / "stop").exists():
                    break
            execute("quit")
            vm.wait(timeout=20)
        finally:
            if vm.poll() is None:
                vm.kill()
    print("Revisar visualmente. Estas capturas no acreditan la instalacion.")


def verify():
    report = read("xorriso", "-indev", ISO, "-report_el_torito", "plain",
                  "-find", "/live/filesystem.squashfs", "-exec", "report_lba")
    match = re.search(r"File data lba:\s*0\s*,\s*(\d+)", report)
    if not match or not re.search(r"boot img.*UEFI\s+y", report):
        sys.exit("Falta SquashFS o entrada UEFI")
    offset = str(int(match[1]) * 2048)
    files = read("unsquashfs", "-o", offset, "-ls", ISO)
    status = read("unsquashfs", "-o", offset, "-cat", ISO, "var/lib/dpkg/status")
    packages = {p.splitlines()[0][9:] for p in status.split("\n\n")
                if p.startswith("Package: ") and "Status: install ok installed" in p}
    required = set(("gnome-shell gdm3 calamares macde-defaults broadcom-sta-dkms "
                    "smartmontools isenkram-cli gsmartcontrol gnome-shell-extension-dashtodock "
                    "gnome-shell-extension-desktop-icons-ng").split())
    errors = sorted(required - packages)
    if re.search(r"MACDE_011\.\d+\b", report):
        errors += sorted({"puerto", "musica", "openssh-client", "libsecret-tools",
                          "gnome-keyring", "ffmpeg", "nodejs"} - packages)
        defaults = read("unsquashfs", "-o", offset, "-cat", ISO,
                        "etc/dconf/db/local.d/00-macde")
        favorites = next((line for line in defaults.splitlines() if line.startswith("favorite-apps=")), "")
        for binary, launcher, icon in (
            ("puerto", "Puerto", "icons/hicolor/128x128/apps/puerto.png"),
            ("musica", "local.musica.player", "icons/hicolor/128x128/apps/local.musica.player.png"),
            ("suprime-text", "suprime-text", "pixmaps/suprime-text.png"),
        ):
            if favorites.count(f"'{launcher}.desktop'") != 1:
                errors.append("dock: " + launcher)
            for path in (f"usr/bin/{binary}", f"usr/share/applications/{launcher}.desktop",
                         f"usr/share/{icon}"):
                if f"squashfs-root/{path}\n" not in files:
                    errors.append(path)
    if "MACDE_011" in report:
        errors += sorted({"testdisk", "gddrescue", "gdisk", "smartmontools"} - packages)
        if "/usr/local/sbin/macde-rescue\n" not in files:
            errors.append("macde-rescue")
        paths = set(files.splitlines())
        for path in ("usr/local/sbin/macde-efi", "usr/local/bin/macde-repair",
                     "usr/share/macde/recovery.desktop", "usr/bin/grub-mkstandalone",
                     "usr/bin/grub-file", "usr/bin/grub-script-check", "usr/bin/suprime-text",
                     "usr/share/applications/suprime-text.desktop", "usr/share/doc/suprime-text/copyright"):
            if "squashfs-root/" + path not in paths:
                errors.append(path)
    if any(v in report for v in ("MACDE_010", "MACDE_011")):
        for path in ("usr/share/locale/es/LC_MESSAGES/gnome-shell.mo",
                     "usr/share/locale/es/LC_MESSAGES/gnome-control-center-2.0.mo",
                     "usr/share/locale/es/LC_MESSAGES/nautilus.mo",
                     "usr/share/X11/xkb/symbols/us", "usr/share/X11/xkb/symbols/es",
                     "usr/share/X11/xkb/symbols/latam"):
            if "squashfs-root/" + path + "\n" not in files:
                errors.append(path)
        panel = "usr/share/gnome-shell/extensions/panel@macde.local/"
        for name in ("extension.js", "metadata.json", "stylesheet.css"):
            if "squashfs-root/" + panel + name not in files.splitlines():
                errors.append(panel + name)
    if "MACDE_09" in report or any(v in report for v in ("MACDE_010", "MACDE_011")):
        errors += sorted({"gnome-firmware", "gnome-software", "gnome-software-plugin-deb",
                          "gnome-software-plugin-fwupd", "packagekit"} - packages)
        paths = set(files.splitlines())
        for path in ("usr/share/gdm/dconf/99-macde", "usr/share/plymouth/themes/macde/watermark.png",
                     "usr/share/gnome-background-properties/macde.xml",
                     "usr/share/backgrounds/macde-fjord.svg", "usr/share/backgrounds/macde-sunrise.svg",
                     "usr/local/bin/macde-drivers", "etc/calamares/modules/plymouthcfg.conf"):
            if "squashfs-root/" + path not in paths:
                errors.append(path)
        branding = read("unsquashfs", "-o", offset, "-cat", ISO,
                        "etc/calamares/branding/macde/branding.desc")
        for field in ("productUrl", "supportUrl"):
            if not re.search(rf"^\s*{field}:\s+https://github\.com/spcanales/macde$", branding, re.M):
                errors.append(field)
    if re.search(r"MACDE_0(8|9|10|11)\b", report):
        errors += sorted({"mbpfan", "brightnessctl", "power-profiles-daemon",
                          "lm-sensors", "zenity"} - packages)
        if "/usr/local/bin/macde-hardware\n" not in files:
            errors.append("macde-hardware")
        for module in ("hid-apple", "bcm5974", "applesmc", "coretemp", "i915",
                       "nouveau", "snd-hda-intel"):
            if "/" + module + ".ko" not in files:
                errors.append(module)
    if re.search(r"MACDE_0(7|8|9|10|11)\b", report):
        removal = read("unsquashfs", "-o", offset, "-cat", ISO,
                       "etc/calamares/modules/packages.conf")
        targets = set(re.findall(r"^\s+- '([^']+)'$", removal, re.M))
        errors += ["purga offline: " + name for name in sorted(targets - packages)]
        errors += sorted({"calamares", "calamares-settings-debian", "live-config"} - targets)
        errors += sorted({"cracklib-runtime", "wamerican", "e2fsprogs", "dosfstools",
                          "squashfs-tools", "gdisk", "grub2-common", "efibootmgr"} - packages)
        for ext in ("hwm", "pwd", "pwi"):
            if f"/var/cache/cracklib/cracklib_dict.{ext}\n" not in files:
                errors.append("diccionario de Calamares: " + ext)
        iso_tree = read("xorriso", "-indev", ISO, "-find", "/pool", "-type", "f")
        for package in ("grub-efi", "grub-efi-amd64", "grub-pc"):
            if "/" + package + "_" not in iso_tree:
                errors.append("offline " + package)
        paths = set(files.splitlines())
        if re.search(r"^squashfs-root/core(?:\..*)?$", files, re.M):
            errors.append("volcado de memoria en la raiz")
        for path in ("/.dockerenv", "/usr/sbin/policy-rc.d", "/project", "/var/lib/dkms/mok.key",
                     "/etc/dpkg/dpkg.cfg.d/docker", "/etc/apt/sources.list.d/debian.sources"):
            if "squashfs-root" + path in paths:
                errors.append("residuo: " + path)
        for path in ("/usr/sbin/mkfs.ext4", "/usr/sbin/mkfs.fat", "/usr/bin/unsquashfs",
                     "/usr/sbin/sgdisk", "/usr/sbin/grub-install", "/usr/bin/efibootmgr",
                     "/usr/local/bin/macde-control", "/usr/bin/calamares-install-debian",
                     "/usr/share/applications/macde-control.desktop",
                     "/etc/skel/.config/gnome-initial-setup-done",
                     "/usr/lib/systemd/user-environment-generators/80-macde-qemu"):
            if "squashfs-root" + path not in paths:
                errors.append(path)
        for path, expected in (("usr/lib/os-release", "VERSION_CODENAME=trixie"),
                               ("usr/share/applications/install-debian.desktop",
                                "Exec=calamares-install-debian")):
            if expected not in read("unsquashfs", "-o", offset, "-cat", ISO, path).splitlines():
                errors.append(path)
    errors += sorted(packages & {"systemsettings", "firmware-b43-installer", "b43-fwcutter"})
    kernels = re.findall(r"/boot/vmlinuz-([^\n]+)", files)
    if not kernels:
        errors.append("kernel")
    for kernel in kernels:
        if "/modules/" + kernel + "/updates/dkms/wl.ko" not in files:
            errors.append("wl " + kernel)
    for path in ("/usr/local/sbin/macde-check", "/isenkram-autoinstall-firmware",
                 "/macdepre/module.desc", "/macdepost/module.desc"):
        if path + "\n" not in files:
            errors.append(path)
    if errors:
        sys.exit("Revisar ISO: " + ", ".join(errors))
    print("UEFI, GNOME, Calamares y wl:", *kernels)


def boot(work, stage, code):
    args = ["qemu-system-x86_64", "-machine", "q35,accel=tcg", "-cpu", "max",
            "-smp", "4", "-m", "4096", "-no-reboot", "-vga", "std",
            "-device", "qemu-xhci", "-device", "usb-tablet", "-nic", "user",
            "-drive", f"if=pflash,format=raw,readonly=on,file={code}",
            "-drive", "if=pflash,format=raw,file=vars.fd",
            "-drive", "if=virtio,format=qcow2,file=test.qcow2", "-monitor", "stdio"]
    if stage == "live":
        args += ["-boot", "once=d", "-cdrom", str(ISO)]
    with subprocess.Popen(args, cwd=work, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                          text=True) as vm:
        try:
            if input(f"{stage}: cuando veas GNOME con dock, escribe GNOME: ") != "GNOME":
                sys.exit("Sin confirmacion visual")
            vm.stdin.write(f"screendump {stage}.ppm\n")
            vm.stdin.flush()
            capture = work / (stage + ".ppm")
            for _ in range(100):
                if capture.exists() and capture.stat().st_size > 10000:
                    break
                time.sleep(.1)
            else:
                sys.exit("No se pudo capturar la pantalla")
            if stage == "live":
                print("Instala con Calamares en el disco virtual y reinicia.", flush=True)
                vm.wait(timeout=7200)
            else:
                vm.stdin.write("quit\n")
                vm.stdin.flush()
                vm.wait(timeout=30)
            if vm.returncode:
                sys.exit("QEMU fallo")
        finally:
            if vm.poll() is None:
                vm.kill()


def vm_test():
    fw = Path(os.environ.get("QEMU_FW", "/opt/homebrew/share/qemu")).resolve()
    QA.mkdir(parents=True, exist_ok=True)
    free = shutil.disk_usage(QA).free / 2**30
    if free < 8:
        sys.exit(f"Instalacion cancelada: {free:.1f} GiB libres, se requieren al menos 8 GiB. "
                 "Usa make cold para comprobar solo el Live.")
    initial = digest()
    with tempfile.TemporaryDirectory(dir=QA) as tmp:
        work = Path(tmp)
        shutil.copyfile(fw / "edk2-i386-vars.fd", work / "vars.fd")
        subprocess.run(["qemu-img", "create", "-f", "qcow2", work / "test.qcow2", "32G"],
                       check=True)
        for stage in ("live", "installed"):
            boot(work, stage, fw / "edk2-x86_64-code.fd")
        if initial != digest():
            sys.exit("La ISO cambio durante la prueba")
        evidence = QA / initial
        evidence.mkdir(exist_ok=True)
        for capture in work.glob("*.ppm"):
            capture.replace(evidence / capture.name)
        print(evidence)


def release():
    sha = digest()
    for name in ("live.ppm", "installed.ppm"):
        capture = QA / sha / name
        if not capture.is_file() or capture.stat().st_size < 10000:
            sys.exit("Falta evidencia de make vm: " + name)
    ISO.with_suffix(".iso.sha256").write_text(f"{sha}  {ISO.name}\n")
    print(sha, ISO)


if __name__ == "__main__":
    if not ISO.is_file():
        sys.exit(f"No existe {ISO}")
    try:
        {"verify": verify, "vm": vm_test, "release": release, "cold": unattended}[sys.argv[1]]()
    except subprocess.CalledProcessError as error:
        sys.exit(error.output or str(error))
