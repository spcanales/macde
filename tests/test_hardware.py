import runpy
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path


report = runpy.run_path("pkg/macde-defaults/usr/local/bin/macde-hardware")["report"]


class Hardware(unittest.TestCase):
    def setUp(self):
        self.enterContext(patch.dict("os.environ", LANGUAGE="es"))
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def put(self, path, value):
        file = self.root / path
        file.parent.mkdir(exist_ok=True, parents=True)
        file.write_text(value)

    def test_missing_devices(self):
        self.put("bus/pci/devices/0/class", "0x028000")
        result = report(self.root)
        self.assertIn("Red inalámbrica PCI: sin controlador", result)
        self.assertIn("Batería: sin datos", result)
        self.assertIn("Ventiladores: sin datos", result)
        with patch.dict("os.environ", LANGUAGE="en"):
            self.assertIn("PCI wireless: no driver", report(self.root))

    def test_bound_driver_and_sensors(self):
        self.put("class/dmi/id/product_name", "MacBookPro8,1")
        self.put("class/net/wlp2s0/operstate", "up")
        self.put("class/net/wlp2s0/address", "private")
        self.put("bus/pci/devices/0/class", "0x028000")
        device = self.root / "bus/pci/devices/0"
        (device / "driver").symlink_to("/sys/bus/pci/drivers/wl")
        (self.root / "class/net/wlp2s0/device").symlink_to(device)
        self.put("class/hwmon/hwmon0/name", "coretemp")
        self.put("class/hwmon/hwmon0/temp1_input", "43000")
        self.put("class/hwmon/hwmon0/temp2_input", "55500")
        self.put("class/hwmon/hwmon1/fan1_input", "2200")
        result = report(self.root)
        for field in ("MacBookPro8,1", "PCI: wl", "wlp2s0: wl (up)", "55.5 °C", "2200 RPM"):
            self.assertIn(field, result)
        self.assertNotIn("private", result)
