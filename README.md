# workstation-backups

Terraform for the `PersonalWorkstationBackups` AWS account: a private, versioned, encrypted S3 bucket plus a least-privilege IAM user that `s3fs-fuse` uses to mount it on the CentOS Stream 10 workstation.

- GitHub Actions authenticates to AWS through OIDC (`github-actions-workstation-backups`), no stored keys.
- Pull requests run `plan`; pushes to `main` run `apply`.
- State lives in `workstation-backups-tfstate-039042450063`.

## Workstation setup

```bash
scripts/setup-workstation.sh
```

Installs `s3fs-fuse`, creates `~/.passwd-s3fs` from a fresh access key for the `workstation-s3fs` user (using the `personal-workstation-backups` AWS profile), and installs a systemd user service that mounts the bucket at `~/s3-backups` on boot. Re-running is safe. Check status with `systemctl --user status s3-backups`.

`scripts/mount.sh` is a manual one-off mount if you don't want the service.
