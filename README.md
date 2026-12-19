# workstation-backups

Terraform for the `PersonalWorkstationBackups` AWS account: a private, versioned, encrypted S3 bucket plus a least-privilege IAM user that `s3fs-fuse` uses to mount it on the CentOS Stream 10 workstation.

- GitHub Actions authenticates to AWS through OIDC (`github-actions-workstation-backups`), no stored keys.
- Pull requests run `plan`; pushes to `main` run `apply`.
- State lives in `workstation-backups-tfstate-039042450063`.

## Mounting on the workstation

```bash
sudo dnf install -y epel-release s3fs-fuse
scripts/mount.sh   # mounts at ~/s3-backups using ~/.passwd-s3fs
```
