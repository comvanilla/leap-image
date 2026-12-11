#!/bin/bash
# smoke.sh <image.qcow2>: boots the image once in a throwaway KVM guest (UEFI, cloud-init NoCloud seed) and checks
# that it reaches cloud-init, runs SELinux enforcing, has no failed systemd unit and starts the QEMU guest agent
# (the virtio-serial channel Proxmox gives a VM with agent=1); the docker flavor also runs the Docker engine and has
# Compose v2. Needs qemu-system-x86, ovmf,
# cloud-image-utils and access to /dev/kvm.
set -euo pipefail
image="$1"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
qemu-img create -q -f qcow2 -F qcow2 -b "$(realpath "$image")" "$work/disk.qcow2"
printf 'instance-id: smoke\nlocal-hostname: smoke\n' > "$work/meta-data"
cloud-localds "$work/seed.iso" "$(dirname "$0")/smoke-user-data.yaml" "$work/meta-data"
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$work/vars.fd"
timeout 900 qemu-system-x86_64 -enable-kvm -machine q35 -cpu host -smp 2 -m 2048 -nographic -no-user-config \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file="$work/vars.fd" \
  -drive if=virtio,format=qcow2,file="$work/disk.qcow2" \
  -drive if=virtio,format=raw,file="$work/seed.iso" \
  -netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
  -chardev socket,id=qga0,path="$work/qga.sock",server=on,wait=off \
  -device virtio-serial -device virtserialport,chardev=qga0,name=org.qemu.guest_agent.0 \
  -serial "file:$work/console.log" -monitor none -display none || true
line="$(tr -d '\r' < "$work/console.log" | grep -a -o 'SMOKE selinux=.*' | tail -1 || true)"
echo "$(basename "$image"): ${line:-no SMOKE line}"
if [ -z "$line" ] || ! grep -q 'selinux=Enforcing' <<<"$line" || ! grep -q 'failed=\[\]' <<<"$line" \
   || ! grep -q 'tu=yes' <<<"$line" || ! grep -q 'guest_agent=active' <<<"$line" \
   || { [[ "$(basename "$image")" == *-docker.* ]] && { ! grep -q 'docker=active' <<<"$line" || ! grep -q 'compose=2\.' <<<"$line"; }; }; then
  echo "--- last 80 lines of the serial console ---"
  tr -d '\r' < "$work/console.log" | tail -80
  exit 1
fi
