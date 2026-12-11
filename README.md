# leap-image

openSUSE Leap 16.1 Immutable disk image (qcow2, x86_64) for virtual machines that only run containers.

It is the official openSUSE recipe (`pool/Leap_immutable`, branch `leap-16.1-images` on src.opensuse.org) with the
parts a virtual machine never uses taken out: firmware and drivers for physical hardware, modem, Wi-Fi and Bluetooth
support. The aim is the smallest set of packages that still boots, configures itself with cloud-init and updates
itself with `transactional-update`.

- `UPSTREAM`: the official recipe and the commit this one derives from.
- `Leap_immutable.kiwi`, `config.sh`, `disk.sh`: the KIWI recipe.
- `_multibuild`: the image flavors (for the openSUSE Build Service); `profiles`: the flavors this repository builds.
- `node.packages`, `edge.packages`, `docker.packages`: the exact package names of each flavor; `denied.packages`,
  `node.denied.packages` and `docker.denied.packages`: packages that must never be in an image (the build refuses them).

## Flavors

- `node`: Kubernetes (RKE2) node; no container engine, RKE2 brings its own containerd.
- `edge`: host that runs containers with Podman.
- `docker`: host that runs containers with Docker Engine and Compose v2 (`docker compose`); the engine starts at
  boot. Also `zram-generator`, for compressed swap in RAM (not configured by the image). No Podman.

All keep `kernel-default`, cloud-init, qemu-guest-agent, SELinux enforcing, transactional-update, rebootmgr,
NetworkManager and iptables. Left out: firmware and microcode for physical hardware, hardware tools, modem, Wi-Fi
and Bluetooth tools (except `wpa_supplicant`, which NetworkManager requires), firewalld, registration, ignition,
combustion, jeos-firstboot, kdump, TPM tools, busybox. `python313-maturin` stays: `python313-rpds-py`, a cloud-init
dependency, requires it. `vim-small` and `less` stay for work on the console.

Before a release is published, each image boots once in a throwaway KVM guest (`ci/smoke.sh`): SELinux enforcing,
no failed systemd unit, transactional-update present, the guest agent running; for `docker`, the engine running
and Compose v2.
- `.github/workflows/build.yml`: builds and publishes the images.

## How the image is built and published

GitHub Actions checks every hour whether the Leap 16.1 repository index or this recipe (`Leap_immutable.kiwi`,
`config.sh`, `disk.sh`, `profiles`) changed. When one did, it
builds every flavor in `profiles` with KIWI, in a privileged `registry.opensuse.org/opensuse/leap:16.1` container,
and compares the packages (name, version, release, architecture) with the last release. A new release is
published only when a package or the recipe changed. Each release holds, per flavor, the `.qcow2` and its `.packages`, plus
`build-info` (repository index checksum, recipe commit, flavors) and `SHA256SUMS`. The `.qcow2` files and
`SHA256SUMS` carry a GitHub build provenance attestation:

    gh attestation verify SHA256SUMS -R comvanilla/leap-image \
      --signer-workflow comvanilla/leap-image/.github/workflows/build.yml --source-ref refs/heads/main

The 20 newest releases are kept.

To build elsewhere, run on any Linux with Docker the commands of the build step of `build.yml`; on the openSUSE
Build Service the recipe builds as it is (`_multibuild`).

Licence: MIT, as the official recipe (`LICENSE`).
