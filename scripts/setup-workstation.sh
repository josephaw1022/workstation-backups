#!/usr/bin/env bash
# One-shot setup of the S3 backup mount on the CentOS Stream 10 workstation.
#
#   1. installs epel-release + s3fs-fuse (needs sudo)
#   2. creates ~/.passwd-s3fs from a new access key for the workstation-s3fs IAM user
#      (skipped if the file already exists)
#   3. installs and starts a systemd user service that mounts the bucket
#
# Usage: scripts/setup-workstation.sh [--skip-install]
# Env:   AWS_PROFILE (default: personal-workstation-backups)
#        BUCKET      (default: workstation-backups-data-039042450063)
#        MOUNTPOINT  (default: ~/s3-backups)
set -euo pipefail

BUCKET="${BUCKET:-workstation-backups-data-039042450063}"
MOUNTPOINT="${MOUNTPOINT:-$HOME/s3-backups}"
IAM_USER="workstation-s3fs"
PASSWD="$HOME/.passwd-s3fs"
UNIT_DIR="$HOME/.config/systemd/user"
UNIT_NAME="s3-backups.service"
export AWS_PROFILE="${AWS_PROFILE:-personal-workstation-backups}"
export AWS_PAGER=""

log() { printf '==> %s\n' "$*"; }

if [[ $EUID -eq 0 ]]; then
  echo "Run this as your normal user, not with sudo (it calls sudo itself for the package install)." >&2
  exit 1
fi

if [[ "${1:-}" != "--skip-install" ]]; then
  if ! command -v s3fs >/dev/null; then
    log "Installing s3fs-fuse"
    sudo dnf install -y epel-release s3fs-fuse
  else
    log "s3fs already installed"
  fi
fi
command -v s3fs >/dev/null || { echo "s3fs not found" >&2; exit 1; }

if [[ -f "$PASSWD" ]]; then
  log "Using existing $PASSWD"
else
  command -v aws >/dev/null || { echo "aws cli required to create credentials" >&2; exit 1; }
  log "Creating access key for $IAM_USER (profile: $AWS_PROFILE)"
  existing=$(aws iam list-access-keys --user-name "$IAM_USER" --query 'length(AccessKeyMetadata)' --output text)
  if [[ "$existing" -ge 2 ]]; then
    echo "$IAM_USER already has 2 access keys; delete one or create $PASSWD manually (ACCESS_KEY:SECRET)." >&2
    exit 1
  fi
  umask 077
  aws iam create-access-key --user-name "$IAM_USER" \
    --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text \
    | awk '{printf "%s:%s\n", $1, $2}' > "$PASSWD"
fi
chmod 600 "$PASSWD"

log "Creating mount point $MOUNTPOINT"
mkdir -p "$MOUNTPOINT"

log "Installing systemd user unit $UNIT_NAME"
mkdir -p "$UNIT_DIR"
cat > "$UNIT_DIR/$UNIT_NAME" <<UNIT
[Unit]
Description=Mount S3 backup bucket $BUCKET
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=$(command -v s3fs) $BUCKET $MOUNTPOINT -f -o passwd_file=$PASSWD -o url=https://s3.us-east-1.amazonaws.com -o endpoint=us-east-1 -o multireq_max=5
ExecStop=/usr/bin/fusermount3 -u $MOUNTPOINT
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
UNIT

systemctl --user daemon-reload
systemctl --user enable --now "$UNIT_NAME"
# Keep the mount available at boot without needing an interactive login.
loginctl enable-linger "$USER" 2>/dev/null || log "could not enable linger (mount will start at login)"

sleep 3
if mountpoint -q "$MOUNTPOINT"; then
  log "Mounted:"; df -h "$MOUNTPOINT"
else
  echo "Mount not active; see: journalctl --user -u $UNIT_NAME" >&2
  exit 1
fi
