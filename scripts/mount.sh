#!/usr/bin/env bash
# Mounts the backup bucket on this workstation using s3fs-fuse.
# Usage: scripts/mount.sh [bucket] [mountpoint]
set -euo pipefail

BUCKET="${1:-workstation-backups-data-039042450063}"
MOUNTPOINT="${2:-$HOME/s3-backups}"
PASSWD="$HOME/.passwd-s3fs"

command -v s3fs >/dev/null || { echo "s3fs missing: sudo dnf install -y epel-release s3fs-fuse" >&2; exit 1; }
[ -f "$PASSWD" ] || { echo "missing $PASSWD (BUCKET_ACCESS_KEY_ID:SECRET)" >&2; exit 1; }
chmod 600 "$PASSWD"
mkdir -p "$MOUNTPOINT"

if mountpoint -q "$MOUNTPOINT"; then
  echo "already mounted at $MOUNTPOINT"
else
  s3fs "$BUCKET" "$MOUNTPOINT" -o passwd_file="$PASSWD" -o url=https://s3.us-east-1.amazonaws.com -o endpoint=us-east-1
fi
df -h "$MOUNTPOINT"
