#!/usr/bin/env bash
set -euo pipefail

if ! rpm -q device-mapper >/dev/null 2>&1 || ! rpm -q util-linux >/dev/null 2>&1; then
  dnf install -y device-mapper util-linux
fi

modprobe loop
modprobe dm-delay

install -m 0755 /home/vagrant/start-delayed-write.sh /usr/local/sbin/start-delayed-write
install -m 0755 /home/vagrant/cleanup-io-delay.sh /usr/local/sbin/cleanup-io-delay

LAB_DIR="/var/lib/io-lab"
IMAGE="$LAB_DIR/backing.img"
mkdir -p "$LAB_DIR"

if [[ ! -f "$IMAGE" ]]; then
  truncate -s 128M "$IMAGE"
fi

LOOP_DEVICE="$(losetup -j "$IMAGE" | awk -F: 'NR == 1 {print $1}')"
if [[ -z "$LOOP_DEVICE" ]]; then
  LOOP_DEVICE="$(losetup --find --show "$IMAGE")"
fi
printf '%s\n' "$LOOP_DEVICE" > "$LAB_DIR/loop-device"

if ! dmsetup info io-delay >/dev/null 2>&1; then
  SECTORS="$(blockdev --getsz "$LOOP_DEVICE")"
  # This disposable VM has a udev worker that stalls on device-mapper events.
  # Bypass udev synchronization/rules here; dmsetup creates the node itself.
  dmsetup --noudevrules --noudevsync create io-delay --table "0 $SECTORS delay $LOOP_DEVICE 0 15000"
fi

dmsetup --noudevrules --noudevsync mknodes io-delay

if [[ ! -b /dev/mapper/io-delay ]]; then
  echo "Device Mapper mapping exists, but /dev/mapper/io-delay was not created." >&2
  dmsetup ls --tree >&2 || true
  exit 1
fi

echo "I/O delay lab is ready."
dmsetup table io-delay
ls -l /dev/mapper/io-delay
