import subprocess
import libcalamares


def run():
    args = ["python3", "/usr/local/sbin/macde-check"]
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode:
        return "MacDE: instalacion detenida antes de particionar", result.stdout[-1800:]
    return None
