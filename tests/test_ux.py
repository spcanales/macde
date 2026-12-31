from ast import literal_eval
from pathlib import Path
import runpy
import unittest
import xml.etree.ElementTree as ET


BASE = Path("pkg/macde-defaults")


class UX(unittest.TestCase):
    def test_dock_apps(self):
        defaults = (BASE / "etc/dconf/db/local.d/00-macde").read_text()
        line = next(s for s in defaults.splitlines() if s.startswith("favorite-apps="))
        favorites = literal_eval(line.split("=", 1)[1])
        self.assertEqual(len(favorites), len(set(favorites)))
        for name in ("Puerto", "local.musica.player", "suprime-text", "firefox-esr",
                     "org.gnome.Terminal", "vlc", "macde-control"):
            self.assertIn(name + ".desktop", favorites)

    def test_firmware_allowlist(self):
        candidates = runpy.run_path(str(BASE / "usr/local/bin/macde-drivers"))["candidates"]
        names = candidates("firmware-intel-graphics firmware-b43-installer firmware-b43legacy-installer "
                           "b43-fwcutter --force-yes ../firmware-bad firmware-intel-graphics")
        self.assertEqual(names, ["firmware-intel-graphics"])

    def test_installer_links(self):
        repo = "https://github.com/spcanales/macde"
        config = Path("live/config/includes.chroot/etc/calamares/branding/macde/branding.desc")
        links = dict(line.strip().split(": ", 1) for line in config.read_text().splitlines()
                     if "Url:" in line)
        for key, suffix in (("productUrl", ""), ("supportUrl", ""),
                            ("knownIssuesUrl", "/issues"), ("releaseNotesUrl", "/releases")):
            self.assertEqual(links[key].strip(), repo + suffix)

    def test_backgrounds(self):
        share = BASE / "usr/share"
        files = ET.parse(share / "gnome-background-properties/macde.xml").findall("wallpaper/filename")
        self.assertEqual(len(files), 3)
        for node in files:
            name = node.text.removeprefix("/usr/share/backgrounds/macde-")
            ET.parse(share / "macde/wallpapers" / name)
