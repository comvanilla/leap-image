# leap-image

openSUSE Leap 16.1 Immutable disk image (qcow2, x86_64) for virtual machines that only run containers.

It is the official openSUSE recipe (`pool/Leap_immutable`, branch `leap-16.1-images` on src.opensuse.org) with the
parts a virtual machine never uses taken out: firmware and drivers for physical hardware, modem, Wi-Fi and Bluetooth
support. The aim is the smallest set of packages that still boots, configures itself with cloud-init and updates
itself with `transactional-update`.

- `UPSTREAM`: the official recipe and the commit this one derives from.
- `Leap_immutable.kiwi`, `config.sh`, `disk.sh`: the KIWI recipe.
- `_multibuild`: the image flavors built.

The image is built on the openSUSE Build Service (build.opensuse.org) from this repository.

Licence: MIT, as the official recipe (`LICENSE`).
