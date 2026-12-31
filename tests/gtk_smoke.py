"""Run inside Debian 13 on a disposable X display with dbus-run-session."""
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile

os.environ["GSETTINGS_BACKEND"] = "memory"
base = Path("pkg/macde-defaults/usr/local/bin")
control = runpy.run_path(str(base / "macde-control"))
Adw, Gio, Gtk = (control[name] for name in ("Adw", "Gio", "Gtk"))


def walk(widget):
    yield widget
    child = widget.get_first_child()
    while child:
        yield from walk(child)
        child = child.get_next_sibling()


with tempfile.TemporaryDirectory() as folder:
    os.environ["XDG_STATE_HOME"] = folder
    app = Adw.Application(application_id="org.macde.Test")
    app.register()
    sys.argv.append("--welcome")
    stack = control["activate"](app)
    assert stack.get_visible_child_name() == "welcome"
    for tab in ("system", "desktop"):
        stack.set_visible_child_name(tab)
        assert stack.get_visible_child_name() == tab
    dock = Gio.Settings.new("org.gnome.shell.extensions.dash-to-dock")
    spins = [w for w in walk(stack) if isinstance(w, Adw.SpinRow)]
    assert len(spins) == 2
    for row in spins:
        row.set_value(52 if row.get_digits() == 0 else 0.65)
    assert dock.get_int("dash-max-icon-size") == 52
    assert abs(dock.get_double("background-opacity") - 0.65) < 0.001
    stack.set_visible_child_name("welcome")
    button = next(w for w in walk(stack) if isinstance(w, Gtk.Button)
                  and w.get_label() == control["tr"]("Finalizar configuración", "Finish setup"))
    button.emit("clicked")
    assert (Path(folder) / "macde/welcome.done").is_file()
    subprocess.run(["sh", base / "macde-firstboot.sh"], check=True, timeout=10)
    print("GTK: navegación, preferencias del dock y bienvenida de una sola ejecución OK")
