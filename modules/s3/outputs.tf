output "post_images_bucket" {
  value = aws_s3_bucket.post_images.bucket
}
output "loki_logs_bucket" {
  value = aws_s3_bucket.loki_logs.bucket
}
