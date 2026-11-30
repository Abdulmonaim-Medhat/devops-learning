#!/usr/bin/env bash
set -euo pipefail

dnf install -y device-mapper util-linux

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

if ! dmsetup info io-delay >/dev/null 2>&1; then
  LOOP_DEVICE="$(losetup -j "$IMAGE" | awk -F: 'NR == 1 {print $1}')"

  if [[ -z "$LOOP_DEVICE" ]]; then
    LOOP_DEVICE="$(losetup --find --show "$IMAGE")"
  fi

  SECTORS="$(blockdev --getsz "$LOOP_DEVICE")"
  dmsetup create io-delay --table "0 $SECTORS delay $LOOP_DEVICE 0 15000"
  printf '%s\n' "$LOOP_DEVICE" > "$LAB_DIR/loop-device"
fi

echo "I/O delay lab is ready."
dmsetup table io-delay
ls -l /dev/mapper/io-delay
