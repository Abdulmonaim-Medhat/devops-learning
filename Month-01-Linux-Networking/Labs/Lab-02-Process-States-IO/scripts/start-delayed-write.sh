#!/usr/bin/env bash
set -euo pipefail

DEVICE="/dev/mapper/io-delay"

if [[ ! -b "$DEVICE" ]]; then
  echo "Error: $DEVICE is not available. Check the lab provisioning." >&2
  exit 1
fi

echo "Starting one 4 KiB direct write to $DEVICE."
echo "The I/O operation is intentionally delayed; inspect the dd process from a second SSH session."
exec dd if=/dev/zero of="$DEVICE" bs=4096 count=1 oflag=direct status=none
