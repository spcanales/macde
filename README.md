# MacDE 0.7 | Debian 13 con GNOME

ISO Live `amd64` para MacBook Intel 2011-2012. Permite probar GNOME desde USB antes de instalar con Calamares. **Versión candidata:** la instalación completa pasó en QEMU, pero falta validar los equipos físicos.

## Descargar MacDE 0.7

[Descargar ISO amd64 (1,33 GiB)](https://github.com/spcanales/macde/releases/download/v0.7/macde-0.7-amd64.iso) · [Descargar SHA-256](https://github.com/spcanales/macde/releases/download/v0.7/macde-0.7-amd64.iso.sha256) · [Notas de la versión](https://github.com/spcanales/macde/releases/tag/v0.7)

Para verificar la ISO en macOS, descarga ambos archivos en la misma carpeta y ejecuta allí:

```bash
shasum -a 256 -c macde-0.7-amd64.iso.sha256
```

## MacDE en imágenes

Capturas de la instalación de MacDE 0.7 en QEMU con arranque UEFI.

**Escritorio GNOME tras reiniciar sin la ISO**

![Escritorio de MacDE con fondo de montañas, barra superior y dock inferior centrado](docs/screenshots/macde-0.7-desktop.png)

**Instalación desde la sesión Live**

![Calamares muestra el progreso de la instalación de MacDE en el disco virtual](docs/screenshots/macde-0.7-calamares.png)

## Novedades de la 0.7

- Debian 13 Trixie con GNOME Core, dock inferior, botones de ventana a la izquierda y DING para los iconos del escritorio.
- MacDE Control Center permite fijar el dock, ajustar animaciones, mostrar la batería y configurar gestos básicos del trackpad. Incluye accesos al asistente de firmware y a la salud de los discos.
- Calamares incluye las dependencias Qt 6 de la presentación y los paquetes GRUB para instalar sin conexión. Se corrigió la eliminación de paquetes Live al finalizar.
- Broadcom STA (`wl`) compilado con DKMS, microcódigo Intel, perfiles de energía y control de ventiladores con `mbpfan` en equipos Apple compatibles.
- Firefox ESR, GNOME Notes, LibreOffice, VLC y Synaptic. La lista de paquetes está en [trixie.packages](installer/profiles/trixie.packages).

## Validación de la ISO

Imagen probada: `macde-0.7-amd64.iso` (1,3 GiB). SHA-256:

```text
c7d165038dceb86143ce04e210e94c672a13a2126536da13f68b0feec0a13fa1
```

En QEMU x86_64 con UEFI y sin red se comprobó el escritorio Live, la instalación con Calamares sobre un disco virtual vacío de 24 GiB y el arranque posterior **sin la ISO**. GNOME, el dock y MacDE Control Center abrieron desde el sistema instalado. Se verificaron la partición EFI en `/boot/efi`, la raíz ext4, la swap y el módulo `wl` para el kernel `6.12.123+deb13-amd64`. No hubo unidades systemd fallidas ni incidencias en `dpkg --audit`. Pasaron las 9 pruebas automatizadas.

QEMU no prueba la conexión Wi-Fi Broadcom real. Antes de instalar en un MacBook, probar en Live la estabilidad del Wi-Fi, temperatura, suspensión y reanudación, brillo, sonido y trackpad. Hacer una copia de seguridad antes de particionar.

## Construir y probar la 0.7

Se necesita Docker con emulación amd64, `xorriso` en el host y 2100 MiB temporales en RAM dentro de la VM de Docker. El contenedor persistente `macde-trixie-amd64` conserva la instalación de paquetes. El contenedor `macde-media-13` usa memoria temporal para comprimir.

Conserva `build/images/live/macde-boot-amd64.iso` (18 MiB). Es una plantilla híbrida BIOS/UEFI, no una ISO Live para grabar. Si falta, `make trixie` la crea a partir de una copia validada de `macde-0.7-amd64.iso` en esa misma carpeta. Para crear solo la plantilla, ejecuta `bash installer/trixie-boot.sh`. Una vez creada, el empaquetador no necesita ninguna ISO Live anterior. La plantilla no se incluye en Git.

```bash
make test
make trixie
export ISO=build/images/live/macde-0.7-amd64.iso
make cold
make vm
make release
```

`cold` arranca sin teclado ni ratón, sin red y sin disco de destino. Revisar las capturas en `build/qa/<sha256>/cold-*/`. Deben mostrar GNOME, el dock y exactamente un instalador. `vm` es una prueba diferente: requiere instalar manualmente en el disco temporal y confirmar el arranque posterior sin ISO. No ejecutar si no hay espacio para el sistema instalado.

`make release` exige las capturas Live e instalada para el mismo SHA-256 y genera el archivo `.iso.sha256`. No publica la ISO en GitHub. La verificación requiere Python 3, `xorriso` y `unsquashfs`.

Para incorporar cambios del repositorio, repetir `make trixie`. Para **solo reempaquetar** el contenedor ya preparado, usar `bash installer/trixie-build.sh --pack`. Esta opción no sincroniza archivos ni instala paquetes.

### Prueba temporal con poco espacio

Alternativa para un Mac con memoria suficiente. No usa discos físicos. En una terminal, desde la raíz del proyecto:

```bash
mkdir -p build/qa
python3 installer/ramdisk.py build/qa/test.sock
```

En otra terminal, desde la misma carpeta, con Bash o zsh y QEMU de Homebrew:

```bash
fw=/opt/homebrew/share/qemu
vars=$(mktemp build/qa/vars.XXXXXXXX)
cp "$fw/edk2-i386-vars.fd" "$vars"
vm=(qemu-system-x86_64 -machine q35,accel=tcg -cpu max -smp 4 -m 2816 -vga std -nic none -no-reboot -device qemu-xhci -device usb-tablet
    -drive "if=pflash,format=raw,readonly=on,file=$fw/edk2-x86_64-code.fd"
    -drive "if=pflash,format=raw,file=$vars"
    -drive if=virtio,format=raw,file=nbd:unix:build/qa/test.sock)
"${vm[@]}" -boot order=d -cdrom build/images/live/macde-0.7-amd64.iso
# Tras completar la instalación y cerrar QEMU, arrancar sin ISO:
"${vm[@]}" -boot order=c
```

El proceso de la primera terminal mantiene el disco entre arranques. No usar datos reales. Los 24 GiB virtuales tienen un límite de 2 GiB comprimidos y necesitan memoria adicional para QEMU. Si se supera el límite se produce un error de escritura simulado. Cerrar QEMU y después pulsar Ctrl+C en la primera terminal descarta la instalación.

## Referencia histórica: Debian 12 (0.3 y 0.4)

Las secciones siguientes documentan el flujo anterior de Debian 12. Para generar la 0.7 usa [Construir y probar la 0.7](#construir-y-probar-la-07), no `make iso`.

- 0.3: Calamares pide confirmación y antes de particionar revisa SMART y el registro de E/S del arranque. Como todavía no conoce el destino, un fallo en cualquier disco salvo el medio Live detiene la instalación. SMART no disponible no equivale a fallo ni garantiza un disco sano.
- Diagnóstico manual sin escribir en los discos examinados: `sudo python3 /usr/local/sbin/macde-check`. Registro temporal en `/var/log/macde-check.log` del Live.
- Antes de desmontar se comprueban fstab y grub.cfg. En UEFI se exige una ESP montada en /boot/efi sobre GPT con ejecutable EFI. No sustituye la prueba de arranque.
- 0.4: arranque Live UEFI comprobado en QEMU con escritorio GNOME, dock e instalador. No equivale a una instalación validada.

### Escritorio de la 0.4

- Escritorio: GNOME (`gdm3`, `gnome-shell`, `gnome-control-center`, `task-gnome-desktop`).
- Sesión gráfica por defecto: Xorg (`WaylandEnable=false` en GDM para estabilidad en hardware/vm antiguos).
- Look base: Adwaita + dock inferior (`dash-to-dock`) + DING + wallpaper Mountain.
- WhiteSur: opcional (no forzado en build).
- Apps incluidas: Firefox, GNOME Notes (`bijiben`), VLC, LibreOffice, Synaptic.
- Instalador: Calamares con branding MacDE GNOME, links de soporte al repo y acceso directo en escritorio live (trusted).

## Política Wi-Fi Broadcom

- Driver objetivo: `broadcom-sta-common` + `broadcom-sta-dkms` (`wl`).
- Se purga `b43` userland: `firmware-b43-installer`, `firmware-b43legacy-installer`, `b43-fwcutter`, `b43-openfwwf`.
- Se elimina `/lib/firmware/b43` del live/target.
- Se aplica blacklist en `/etc/modprobe.d/macde-broadcom-wl.conf`:
  - `b43`, `b43legacy`, `ssb`, `bcma`, `brcmsmac`, `brcmfmac`.

## Limpieza KDE en ISO GNOME

- Se purgan `systemsettings` y `kactivitymanagerd`.
- Se ocultan launchers KDE residuales en GNOME:
  - `org.kde*.desktop`
  - `gnome-system-monitor-kde.desktop`
  - iconos `systemsettings_*` del catálogo.

## Estructura relevante

```text
installer/
  build-live.sh
  build-live-in-docker.sh
  build-live-builder-image.sh
  docker/live-builder.Dockerfile
  clean-build.sh
  profiles/macde.postinst
live/config/
  package-lists/macde.list.chroot
  hooks/live/010-install-whitesur.hook.chroot
  hooks/live/020-prune-kde-and-b43.hook.chroot
  hooks/live/999-restore-py3compile.hook.chroot
  includes.chroot/etc/calamares/branding/macde/*
  includes.chroot/etc/modprobe.d/macde-broadcom-wl.conf
pkg/macde-defaults/
  DEBIAN/{control,postinst}
  etc/dconf/{profile/user,db/local.d/00-macde}
  etc/modprobe.d/hid_apple.conf
  etc/X11/xorg.conf.d/40-macbook-touchpad.conf
  usr/local/bin/{macde-firstboot.sh,macde-postinstall,macde-drivers}
  usr/share/macde/bin/{macde-install-whitesur.sh,macde-install-gnome-extensions.sh}
```

## Build rápido (macOS + Docker persistente)

```bash
cd /ruta/a/macde
./installer/build-live-builder-image.sh
./installer/build-live-in-docker.sh
```

Salida:

- `build/macde-defaults_all.deb`
- `build/images/live/macde-live-amd64-amd64.hybrid.iso`

El contenedor `linux/amd64` es persistente por defecto (`macde-live-builder-amd64`) y reutiliza cachés en `build/docker-cache/`.

## Variante histórica 0.4

La base Docker de Debian 12 ya no se conserva en este equipo. Debian 13 no requiere la ISO 0.4.

`make remix` requiere los contenedores locales macde-update-04 y macde-pack-04, el volumen macde-root-04 y la ISO vmfix original en su ubicación actual. Reinstala macde-defaults y los controles de Calamares, comprime con Zstd y reemplaza `build/images/live/macde-0.4-amd64.iso`. No actualiza el kernel 6.1.0-44-amd64 ni sincroniza listas de paquetes. Para una base nueva usa `make iso`.

## Variables útiles

```bash
# reconstruir imagen builder
MACDE_DOCKER_REBUILD=1 ./installer/build-live-in-docker.sh

# recrear contenedor persistente
MACDE_DOCKER_RECREATE=1 ./installer/build-live-in-docker.sh

# modo efímero (sin contenedor persistente)
MACDE_DOCKER_PERSISTENT=0 ./installer/build-live-in-docker.sh

# validar config sin build completo
MACDE_SKIP_LB_BUILD=1 ./installer/build-live-in-docker.sh

```

## Iteración y pruebas

```bash
make test      # pruebas locales con discos y herramientas de build simulados
make base      # opcional: fuerza regeneración de Debian sin generar ISO
make iso       # crea la base si falta y exporta la ISO al host
make verify    # requiere xorriso y unsquashfs
make vm        # requiere QEMU, prueba UEFI asistida
make release   # exige pruebas, verificación y capturas para el mismo SHA-256
make clean     # conserva ISO y base del contenedor
```

La base vive dentro del contenedor persistente. Recrearlo la elimina. Se invalida al cambiar live/, metadatos DEBIAN, scripts de construcción de la base, arquitectura, distribución o URLs de temas. Para actualizar paquetes de Debian sin cambiar esas entradas, usa `make base`. Los cambios visuales en macde-defaults se reinstalan en una copia de trabajo. Reserva espacio para ambas copias, cachés, ISO y disco virtual.

Para una ruta distinta usa `make verify ISO="/ruta/imagen.iso"`. En macOS con Homebrew, QEMU busca el firmware en `/opt/homebrew/share/qemu` (ajustable con QEMU_FW). En `make vm`, confirma GNOME en la terminal al ver el dock. Instala en el disco virtual temporal y reinicia. QEMU vuelve sin ISO. Inicia sesión y confirma de nuevo. El disco virtual se descarta al terminar. Las capturas quedan en `build/qa/<sha256>/`. La revisión visual es humana, no automática. El objetivo release solo genera el checksum, no publica en GitHub.

## Configuración GNOME aplicada

- Sistema (`dconf`): `pkg/macde-defaults/etc/dconf/db/local.d/00-macde`
- Sesión usuario (primer login): `pkg/macde-defaults/usr/local/bin/macde-firstboot.sh`
- Dock: abajo, autohide/intellihide, iconos pequeños DING y favoritos:
  - Firefox
  - Notes
  - Files
  - Terminal
  - Settings
  - VLC
  - LibreOffice Writer
- Botones ventana: izquierda.
- Fuentes: Inter + JetBrains Mono.

## Limpieza

```bash
./installer/clean-build.sh
./installer/clean-build.sh --all
```

## Nota

Los scripts de netinstall siguen disponibles (`installer/build-netinstall.sh` y `installer/profiles/*`), pero la ruta principal es la ISO live GNOME.
