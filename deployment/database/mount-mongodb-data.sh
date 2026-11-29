#!/usr/bin/env bash
set -euo pipefail

VOLUME_ID="${1:?Usage: mount-mongodb-data.sh <vol-xxxxxxxx>}"
DEVICE_ID="${VOLUME_ID//-/}"
DEVICE_LINK="/dev/disk/by-id/nvme-Amazon_Elastic_Block_Store_${DEVICE_ID}"
MOUNT_PATH="/data/mongodb"

dnf install -y xfsprogs
udevadm settle

for attempt in $(seq 1 60); do
  if [[ -e "${DEVICE_LINK}" ]]; then
    break
  fi
  sleep 2
done

if [[ ! -e "${DEVICE_LINK}" ]]; then
  echo "EBS device not found: ${DEVICE_LINK}" >&2
  echo "Check the volume attachment and Nitro device mapping." >&2
  exit 1
fi

DEVICE="$(readlink -f "${DEVICE_LINK}")"

# This formats only a new, blank volume. Never run it against a volume
# that already contains MongoDB data.
if ! blkid "${DEVICE}" >/dev/null 2>&1; then
  mkfs.xfs "${DEVICE}"
fi

FILESYSTEM_TYPE="$(blkid -s TYPE -o value "${DEVICE}")"
if [[ "${FILESYSTEM_TYPE}" != "xfs" ]]; then
  echo "Expected XFS on ${DEVICE}; found ${FILESYSTEM_TYPE}. Refusing to continue." >&2
  exit 1
fi

VOLUME_UUID="$(blkid -s UUID -o value "${DEVICE}")"
install -d -m 0755 "${MOUNT_PATH}"

if ! grep -q "UUID=${VOLUME_UUID} " /etc/fstab; then
  echo "UUID=${VOLUME_UUID} ${MOUNT_PATH} xfs defaults,nofail 0 2" >> /etc/fstab
fi

mount "${MOUNT_PATH}" 2>/dev/null || mount -a
mountpoint -q "${MOUNT_PATH}"

# The official MongoDB 7 container runs mongod as UID/GID 999.
# Set ownership on the mounted filesystem root so mongod can write data.
chown 999:999 "${MOUNT_PATH}"

echo "MongoDB data volume mounted:"
findmnt "${MOUNT_PATH}"
