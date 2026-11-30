#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/var/lib/io-lab"
IMAGE="$LAB_DIR/backing.img"

if dmsetup info io-delay >/dev/null 2>&1; then
  dmsetup --noudevrules --noudevsync remove io-delay
fi

if [[ -f "$IMAGE" ]]; then
  LOOP_DEVICE="$(losetup -j "$IMAGE" | awk -F: 'NR == 1 {print $1}')"
  if [[ -n "$LOOP_DEVICE" ]]; then
    losetup -d "$LOOP_DEVICE"
  fi
  rm -f "$IMAGE"
fi

rm -f "$LAB_DIR/loop-device"
rmdir "$LAB_DIR" 2>/dev/null || true
echo "I/O delay mapping, loop attachment, and backing image removed."
