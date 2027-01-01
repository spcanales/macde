# MacDE 0.11.2 | Debian 13 con GNOME

ISO Live `amd64` para MacBook Intel de 2011 y 2012. Haz un respaldo independiente antes de instalar o reparar.

## Validación de la 0.11.2

La 0.11.2 está probada en QEMU. La descarga pública sigue siendo la [0.11.1](#descargar-macde-0111).

Calamares instaló MacDE en un disco virtual de 24 GiB con UEFI y red VirtIO con NAT. Tras retirar la ISO, el equipo arrancó desde el mismo disco y se inició sesión en GNOME desde GDM. La raíz ext4 estaba en `/dev/vda2` y la EFI en `/dev/vda1`. No hubo unidades fallidas en systemd ni incidencias en `dpkg --audit`.

| Instalación completada | Escritorio tras reiniciar sin ISO |
| --- | --- |
| ![Calamares 0.11.2](docs/screenshots/macde-0.11.2-disk-complete.png) | ![GNOME 0.11.2 instalado](docs/screenshots/macde-0.11.2-disk-installed.png) |

Pruebas desde el dock del sistema instalado:

- [Puerto 0.14.0](docs/screenshots/macde-0.11.2-disk-puerto.png): se ejecutaron comandos en la terminal local y `https://deb.debian.org/` respondió HTTP 200.
- Música 1.5.4: se importó un WAV local de tres minutos y se registró el avance de la reproducción en [0:12](docs/screenshots/macde-0.11.2-disk-musica-start.png) y [0:25](docs/screenshots/macde-0.11.2-disk-musica.png).
- [Suprime Text 0.2.4](docs/screenshots/macde-0.11.2-disk-suprime.png): se guardó `macde-112.txt`, se cerró el editor y se reabrió el archivo con ambas líneas intactas.

No se probaron SSH/SFTP remoto, streaming, sonido por altavoces ni hardware físico del MacBook.

SHA-256 de `macde-0.11.2-amd64.iso`: `953f3ef0cf918122d4f27c8692115df12e2ed77731099ff09b6f592d2556e77b`.

## Descargar MacDE 0.11.1

[Descargar ISO amd64 (1,38 GiB)](https://github.com/spcanales/macde/releases/download/v0.11.1/macde-0.11.1-amd64.iso) · [Descargar SHA-256](https://github.com/spcanales/macde/releases/download/v0.11.1/macde-0.11.1-amd64.iso.sha256) · [Notas de la versión](https://github.com/spcanales/macde/releases/tag/v0.11.1)

En macOS, descarga ambos archivos en la misma carpeta y ejecuta allí:

```bash
shasum -a 256 -c macde-0.11.1-amd64.iso.sha256
```

El resultado debe ser `macde-0.11.1-amd64.iso: OK`. Si no coincide, no grabes la imagen.

SHA-256 de la ISO: `15149be13d2514ba2d1d8b920cee1177c8dab840edae2ef9191964772055a48d`.

## Aplicaciones del dock en 0.11.1

- [Puerto 0.13.0](https://github.com/spcanales/Puerto/releases/tag/v0.13.0) para terminal, SSH y SFTP, junto a Terminal de GNOME.
- [Música 1.5.2](https://github.com/spcanales/Musica/releases/tag/v1.5.2) para la biblioteca local y streaming, junto a VLC. Incluye FFmpeg y Node.js. Los servicios en línea requieren conexión.
- [Suprime Text 0.2.4](https://github.com/spcanales/suprime-text/releases/tag/v0.2.4) para texto y código, junto a Firefox.

Estos favoritos se aplican al Live y a cuentas nuevas. No se sobrescribe el dock de usuarios que lo hayan personalizado.

![MacDE 0.11.1 Live con los tres nuevos favoritos](docs/screenshots/macde-0.11.1-live.png)

En el Live se comprobó la apertura desde el dock de [Puerto](docs/screenshots/macde-0.11.1-puerto.png), [Música](docs/screenshots/macde-0.11.1-musica.png) y [Suprime Text](docs/screenshots/macde-0.11.1-suprime.png).

## Validación de la 0.11.1

Calamares completó la instalación en QEMU x86_64 con UEFI, disco virtual de 24 GiB y red VirtIO con NAT. Al arrancar de nuevo sin la ISO, GNOME inició desde `/dev/vda2`. No se detectaron unidades fallidas en systemd ni incidencias en `dpkg --audit`.

| Instalación finalizada | GNOME desde el disco, sin ISO |
| --- | --- |
| ![Calamares](docs/screenshots/macde-0.11.1-disk-complete.png) | ![Escritorio instalado](docs/screenshots/macde-0.11.1-disk-installed.png) |

Desde el dock de la cuenta nueva se probaron las tres aplicaciones:

- [Puerto](docs/screenshots/macde-0.11.1-disk-puerto.png): la terminal local mostró la interfaz Ethernet conectada y una respuesta HTTP 200 al consultar `https://deb.debian.org/`.
- Música: se importó un WAV de prueba de dos minutos y la reproducción avanzó de [0:23](docs/screenshots/macde-0.11.1-disk-musica-start.png) a [0:40](docs/screenshots/macde-0.11.1-disk-musica.png).
- [Suprime Text](docs/screenshots/macde-0.11.1-disk-suprime.png): se guardó `macde.txt`, se cerró el editor y se volvió a abrir el archivo con el contenido intacto.

No se probaron sesiones remotas SSH/SFTP, streaming, salida audible ni hardware físico del MacBook.

## Capturas de la 0.11

![Escritorio instalado sin selector de idioma](docs/screenshots/macde-0.11-installed.png)

| Live con dos accesos | MacDE Recovery |
| --- | --- |
| ![Live](docs/screenshots/macde-0.11-live.png) | ![Menú de recuperación](docs/screenshots/macde-0.11-recovery.png) |
| **Suprime Text instalado** | **Calamares** |
| ![Editor con os-release](docs/screenshots/macde-0.11-suprime.png) | ![Instalación finalizada](docs/screenshots/macde-0.11-complete.png) |

## Cambios de la 0.11

- **Reparar arranque** aparece en el escritorio Live. Arranca en UEFI, deja desmontadas las particiones y selecciona la instalación por dispositivos y UUID. Tras confirmar, guarda la imagen completa de la EFI y su SHA-256 en `/macde-efi-*/` de la raíz instalada. Verifica la copia antes de reemplazar `EFI/MacDE_GNOME/grubx64.efi` y `EFI/BOOT/BOOTX64.EFI`. No formatea ni cambia la NVRAM.
- La reinstalación de GRUB requiere GPT, raíz MacDE ext4 directa con `grub.cfg` válido y una EFI FAT dedicada en el mismo disco, identificadas por UUID en fstab. No admite cifrado, /boot separado ni cargadores desconocidos. El respaldo en el mismo disco no protege frente a una avería física.
- El resto del menú abre un asistente en terminal. Desmonta el origen y monta un destino ext4 de otro disco en `/media/`. La reparación GPT requiere una copia válida, MBR protector no híbrido, sectores lógicos de 512 bytes y 128 entradas estándar. Comprueba el respaldo y ensaya el cambio en un archivo antes de escribir la copia dañada. La restauración solo acepta la misma disposición y GUID. Usa únicamente respaldos de confianza.
- Si SMART indica fallo o hay errores de E/S registrados, no intentes reparaciones sobre el original. GNU ddrescue crea una imagen y un mapa externos. TestDisk y fsck trabajan sobre una copia, no sobre el dispositivo original. Un diagnóstico SMART no disponible no significa disco sano. Ninguna de estas herramientas corrige una avería física.
- La 0.11 incorporó [Suprime Text 0.2.3](https://github.com/spcanales/suprime-text/releases/tag/v0.2.3) como editor adicional.
- El panel de GNOME oculta el selector de idioma. Usa **Configuración > Teclado** o **Super+Espacio**.

## Validación de la 0.11

SHA-256 de `macde-0.11-amd64.iso`: `72ed1bd50093e8b62899c7075e05a77cbf24a57eae31f05086376ed4d430f502`. Compilada con el contenedor persistente Debian 13. No es una publicación de GitHub.

QEMU x86_64, UEFI, 4 GiB de RAM, red VirtIO NAT y disco temporal de 24 GiB. Calamares instaló en GPT con EFI FAT32 de 300 MiB y raíz ext4. Se inició sesión en GNOME sin ISO y se abrió Suprime Text. [Red, extensiones, montajes y servicios](docs/screenshots/macde-0.11-checks.png).

La [prueba de fallos](tests/qemu-recovery.py) se ejecutó como root en el Live desde un segundo CD de pruebas, no incluido en la distribución. **Destructiva: solo para discos virtuales desechables.** Requiere fabricante QEMU, dos discos VirtIO de 24 GiB con series `MACDE-QA-011` y `MACDE-FAULT-011`, y el segundo servido con `installer/ramdisk.py ... --fail-writes`. Nunca conectar discos físicos.

1. El segundo disco devolvió EIO y se bloqueó la reparación. En el primero se dañó la cabecera GPT primaria y se reconstruyó desde la copia secundaria. Se usó almacenamiento temporal en lugar de un disco externo para el respaldo de prueba.
2. Se borraron ambos ejecutables EFI, no la partición. Se reinstalaron y verificaron desde Live. [Registro de fallos](docs/screenshots/macde-0.11-faults.png) y [comprobaciones](docs/screenshots/macde-0.11-regression.png).
3. Sin ISO y con variables UEFI nuevas, [GRUB arrancó automáticamente](docs/screenshots/macde-0.11-fallback.png) y se inició sesión en [GNOME recuperado](docs/screenshots/macde-0.11-recovered.png).

El ciclo completo es asistido. No se validaron en QEMU la restauración desde un respaldo externo, el clonado, TestDisk ni la reparación de sistemas de archivos. Una compilación previa mostró un fallo de Plymouth; no se reprodujo en los dos arranques finales.

## Novedades de la 0.10

- **Idioma y teclado:** el menú Live ofrece inglés de EE. UU. (predeterminado), español de España y español de Chile con teclado latinoamericano. En GNOME puedes cambiar de teclado desde el panel o con Super+Espacio.
- **Panel:** aplicación activa a la izquierda, fecha y hora a la derecha. GNOME muestra los indicadores de red y batería según el hardware detectado.
- **Dock:** opacidad del 68 %, puntos bajo las aplicaciones abiertas y opción de minimizar al pulsar el icono activo.

Las capturas siguientes corresponden a la 0.10, antes de ocultar el selector.

## MacDE 0.10 en QEMU

Escritorio instalado en español de Chile, después de retirar la ISO e iniciar sesión desde el disco.

![GNOME instalado con red, reloj a la derecha y dock inferior](docs/screenshots/macde-0.10-installed.png)

| Live en inglés | Teclados del sistema instalado |
| --- | --- |
| ![Selector en inglés](docs/screenshots/macde-0.10-keyboard-en.png) | ![Latinoamericano, inglés y español](docs/screenshots/macde-0.10-keyboard-es.png) |
| **Calamares en español** | **Prueba del teclado latinoamericano** |
| ![Instalador](docs/screenshots/macde-0.10-calamares-es.png) | ![Escritura con eñe y tilde](docs/screenshots/macde-0.10-keyboard-latam.png) |
| **Instalación terminada** | **Inicio desde disco** |
| ![Calamares al finalizar](docs/screenshots/macde-0.10-complete.png) | ![GDM en español](docs/screenshots/macde-0.10-gdm.png) |
| **Bienvenida** | **Control Center en inglés** |
| ![Configuración inicial](docs/screenshots/macde-0.10-welcome-es.png) | ![Preferencias del escritorio](docs/screenshots/macde-0.10-control-en.png) |

### Validación de la 0.10

QEMU x86_64 con UEFI, 4 GiB de RAM, disco virtual de 24 GiB y red VirtIO con NAT. Se probó el Live en inglés y español, la escritura con teclado estadounidense y latinoamericano y una instalación completa en español de Chile. El teclado de España aparece en el selector, sin prueba de escritura específica. Las diapositivas de instalación siguen en inglés.

Tras reiniciar sin ISO, se verificaron [EFI, ext4, idiomas, extensiones y servicios](docs/screenshots/macde-0.10-checks.png). HTTPS a `deb.debian.org` respondió HTTP 200. Sin unidades fallidas ni errores en `dpkg --audit`. Las 14 pruebas automatizadas pasaron. La red virtual no valida el Wi-Fi Broadcom ni la batería del MacBook.

SHA-256 de la candidata probada, `macde-0.10-amd64.iso`: `afd903b278479e92ce9508ed146065bd12e39effa8c307feef9f44091efb6ff1`.

## Archivo de la 0.9

[ISO, SHA-256 y notas de MacDE 0.9](https://github.com/spcanales/macde/releases/tag/v0.9)

Escritorio GNOME tras iniciar desde el disco instalado, sin la ISO. Todas las capturas son de la 0.9 en QEMU.

![Escritorio de MacDE con fondo Mountain y dock inferior centrado](docs/screenshots/macde-0.9-installed.png)

| Arranque con Plymouth | Inicio de sesión con GDM |
| --- | --- |
| ![Pantalla de arranque de MacDE](docs/screenshots/macde-0.9-plymouth.png) | ![Selección de cuenta en GDM](docs/screenshots/macde-0.9-gdm.png) |
| **Instalación con Calamares** | **Asistente de bienvenida** |
| ![Calamares instalando en el disco virtual](docs/screenshots/macde-0.9-install.png) | ![Configuración inicial tras el primer acceso](docs/screenshots/macde-0.9-welcome.png) |

## Novedades de la 0.9

- **Inicio** guía la configuración de Wi-Fi, idioma, teclado, fondo y controladores tras instalar. Pulsa **Finalizar configuración** para no repetir el asistente. En Live solo se prepara el acceso a Calamares.
- **Escritorio** permite cambiar tamaño de iconos y opacidad del dock, animaciones y trackpad. GNOME recibe los valores iniciales desde dconf sin reescribirlos en cada cuenta.
- **Sistema** abre Actualizaciones en GNOME Software, Synaptic y el diagnóstico. El gestor de firmware distingue entre paquetes de Debian sugeridos por Isenkram y actualizaciones de dispositivos compatibles con fwupd. No se instala nada al abrirlo.
- El tema de inicio usa el logotipo de MacDE en GDM y Plymouth. En Apariencia se incluyen Mountain, Amanecer y Fiordo.
- **Calamares** enlaza al [repositorio](https://github.com/spcanales/macde), a [problemas conocidos](https://github.com/spcanales/macde/issues) y a las [notas de cada versión](https://github.com/spcanales/macde/releases).

![Pestaña Sistema del Control Center con diagnóstico, firmware y actualizaciones](docs/screenshots/macde-0.9-control.png)

Incluye Firefox ESR, GNOME Notes, LibreOffice, VLC y Synaptic. Consulta la [lista de paquetes](installer/profiles/trixie.packages). Mantiene los ajustes de la 0.8: desplazamiento con dos dedos, bloqueo del trackpad al escribir, Command+W para cerrar y Command+M para minimizar. La sesión predeterminada usa Xorg.

## Validación de la 0.9

En QEMU x86_64 con UEFI y sin red se probó el Live, la instalación sin cifrado sobre un disco virtual vacío de 24 GiB y el reinicio **sin la ISO**. Se verificaron GDM, GNOME, la bienvenida, el Control Center, la apertura del gestor de firmware y el desbloqueo tras suspender y reanudar.

Se comprobaron EFI en `/boot/efi`, raíz ext4, swap y el módulo Broadcom `wl` para el kernel `6.12.123+deb13-amd64`. No hubo servicios fallidos ni incidencias en `dpkg --audit`. Pasaron las 14 pruebas automatizadas. Quedan pendientes las actualizaciones en línea y las pruebas con hardware real.

### Prueba física

Haz una copia de seguridad antes de particionar. En el MacBook, abrir **MacDE Control Center > Sistema > Diagnóstico del MacBook** o ejecutar `macde-hardware` sin sudo. Antes de instalar:

1. Confirmar que la interfaz Wi-Fi usa `wl`, no solo que existe el módulo. Probar varias horas de tráfico con batería y cargador. NetworkManager desactiva por defecto el ahorro de energía solo para `wl`; medir el impacto en autonomía.
2. Guardar el trabajo, desconectar pantallas externas y probar tres ciclos de tapa. Comprobar imagen, Wi-Fi, sonido, teclado y trackpad al volver. La política de logind puede quedar delegada al escritorio.
3. Verificar brillo de pantalla y teclado, teclas multimedia, Fn, atajos Command, clic y desplazamiento. Revisar ventiladores con `systemctl status mbpfan` y temperaturas con `sensors`.
4. Registrar modelo y controladores gráficos en uso, probar vídeo y monitor externo. La presencia de i915 y nouveau en la ISO no garantiza el cambio de GPU en equipos duales.

## Construir y probar MacDE

La compilación local **0.11.2** incluye [Puerto 0.14.0](https://github.com/spcanales/Puerto/releases/tag/v0.14.0), [Música 1.5.4](https://github.com/spcanales/Musica/releases/tag/v1.5.4) y [Suprime Text 0.2.4](https://github.com/spcanales/suprime-text/releases/tag/v0.2.4). La ISO publicada de la 0.11.1 no cambia. Para reproducir su configuración, usa la etiqueta `v0.11.1`.

El primer `make trixie` descarga los paquetes oficiales amd64 en `build/` y comprueba los SHA-256 fijados en [trixie-apps.sh](installer/trixie-apps.sh). Puerto y Música se instalan con APT; Suprime Text se empaqueta con su licencia en `macde-defaults`. Al migrar desde la 0.11 ejecuta el build completo una vez para instalar las dependencias nuevas.

Se necesita Docker con emulación amd64, `xorriso` en el host y 2100 MiB temporales en RAM dentro de la VM de Docker. El contenedor persistente `macde-trixie-amd64` conserva la instalación de paquetes. El contenedor `macde-media-13` usa memoria temporal para comprimir.

Conserva `build/images/live/macde-boot-amd64.iso` (18 MiB). Es una plantilla híbrida BIOS/UEFI, no una ISO Live para grabar. Si falta, `make trixie` la crea a partir de una copia validada de `macde-0.7-amd64.iso` en esa misma carpeta. Para crear solo la plantilla, ejecuta `bash installer/trixie-boot.sh`. Una vez creada, el empaquetador no necesita ninguna ISO Live anterior. La plantilla no se incluye en Git.

```bash
make test
make trixie
export ISO=build/images/live/macde-0.11.2-amd64.iso
make cold
make vm
make release
```

`cold` arranca sin teclado ni ratón, sin red y sin disco de destino. Revisar las capturas en `build/qa/<sha256>/cold-*/`. Deben mostrar GNOME, el dock y exactamente un instalador. `vm` es una prueba diferente: requiere instalar manualmente en el disco temporal y confirmar el arranque posterior sin ISO. No ejecutar si no hay espacio para el sistema instalado.

`make release` exige las capturas Live e instalada para el mismo SHA-256 y genera el archivo `.iso.sha256`. No publica la ISO en GitHub. La verificación requiere Python 3, `xorriso` y `unsquashfs`.

Para probar el Control Center en Debian 13 con una pantalla X disponible: `dbus-run-session -- python3 tests/gtk_smoke.py`.

### Compilación incremental

Para comprobar los SHA-256 de los paquetes en caché, las versiones instaladas y los lanzadores del dock sin generar una ISO:

```bash
docker exec macde-trixie-amd64 bash /project/installer/trixie-root.sh check-apps
```

Si el contenedor conserva versiones anteriores de Puerto o Música, ejecuta `make trixie` antes de usar los modos sin conexión.

Si reutilizas el contenedor de la 0.9, ejecuta una vez con red `docker exec macde-trixie-amd64 bash /project/installer/trixie-locales.sh`. Recupera las traducciones de los paquetes instalados y genera las tres configuraciones regionales. Si Debian ya no ofrece esas versiones, usa `make trixie`.

Para iterar sin descargas, conserva el contenedor Debian 13 preparado, el repositorio GRUB local y los tres archivos de aplicaciones en `build/`:

```bash
make test
bash installer/trixie-build.sh --offline
export ISO=build/images/live/macde-0.11.2-amd64.iso
make verify
```

Para cambios en `macde-defaults` sin modificar paquetes ni el initramfs, usa `bash installer/trixie-build.sh --desktop`. Para **solo reempaquetar** el contenedor ya preparado, usa `bash installer/trixie-build.sh --pack`. Esta última opción no sincroniza archivos ni instala paquetes.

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
vm=(qemu-system-x86_64 -machine q35,accel=tcg -cpu max -smp 4 -m 4096 -vga std -no-reboot -device qemu-xhci -device usb-tablet
    -nic user,model=virtio-net-pci -audiodev none,id=audio0 -device ich9-intel-hda -device hda-output,audiodev=audio0
    -drive "if=pflash,format=raw,readonly=on,file=$fw/edk2-x86_64-code.fd"
    -drive "if=pflash,format=raw,file=$vars"
    -drive if=virtio,format=raw,file=nbd:unix:build/qa/test.sock)
"${vm[@]}" -boot order=d -cdrom build/images/live/macde-0.11.2-amd64.iso
# Tras completar la instalación y cerrar QEMU, arrancar sin ISO:
"${vm[@]}" -boot order=c
```

La VM tiene salida a Internet y audio virtual sin salida audible. Para aislarla, sustituye `-nic user,model=virtio-net-pci` por `-nic none`.

El proceso de la primera terminal mantiene el disco entre arranques. No usar datos reales. Los 24 GiB virtuales tienen un límite de 3 GiB comprimidos y necesitan memoria adicional para QEMU. Si se supera el límite se produce un error de escritura simulado. Cerrar QEMU y después pulsar Ctrl+C en la primera terminal descarta la instalación.

## Referencia histórica: Debian 12 (0.3 y 0.4)

Las secciones siguientes documentan el flujo anterior de Debian 12. Para generar la ISO actual usa [Construir y probar MacDE](#construir-y-probar-macde), no `make iso`.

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
