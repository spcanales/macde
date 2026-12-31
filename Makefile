ISO ?= build/images/live/macde-live-amd64-amd64.hybrid.iso
export ISO
.PHONY: build iso base test verify vm release clean remix
build: iso
.PHONY: trixie cold
cold: verify
	python3 installer/qa.py cold
trixie:
	bash installer/trixie-build.sh
remix:
	docker exec macde-pack-04 test -f /data/ready
	docker exec macde-update-04 bash /work/installer/remix.sh update
	docker exec -i macde-pack-04 bash -s -- pack < installer/remix.sh
	ISO=build/images/live/macde-0.4-amd64.iso python3 installer/qa.py verify
iso:
	MACDE_MODE=iso ./installer/build-live-in-docker.sh
base:
	MACDE_MODE=base ./installer/build-live-in-docker.sh
test:
	bash -n pkg/macde-defaults/usr/local/bin/macde-repair
	bash -n installer/trixie-locales.sh
	sh -n pkg/macde-defaults/usr/local/bin/macde-firstboot.sh
	sh -n pkg/macde-defaults/etc/initramfs-tools/hooks/macde-watermark
	bash -n installer/trixie-brand.sh
	bash -n installer/trixie-apps.sh
	bash -n installer/trixie-boot.sh
	bash -n installer/check-offline.sh
	bash -n installer/trixie-build.sh
	bash -n installer/trixie-root.sh
	bash -n installer/trixie-media.sh
	bash -n installer/remix.sh
	bash -n installer/build-live.sh
	bash -n installer/build-live-in-docker.sh
	python3 -B -m unittest discover -s tests
verify:
	python3 installer/qa.py verify
vm: verify
	python3 installer/qa.py vm
release: test verify
	python3 installer/qa.py release
clean:
	./installer/clean-build.sh
