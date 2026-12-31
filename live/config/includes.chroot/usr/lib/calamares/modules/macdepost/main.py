import subprocess
import libcalamares


def run():
    args = ["python3", "/usr/local/sbin/macde-check"]
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root or root == "/":
        return "MacDE", "Destino no disponible"
    args.append(root)
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode:
        return "MacDE: no se pudo validar el sistema instalado", result.stdout[-1800:]
    return None
