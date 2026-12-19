output "bucket_name" {
  description = "Name of the backup bucket mounted on the workstation."
  value       = aws_s3_bucket.backups.id
}

output "s3fs_user" {
  description = "IAM user used by s3fs."
  value       = aws_iam_user.s3fs.name
}
