resource "aws_s3_bucket" "post_images" {
  bucket = "${var.project}-${var.environment}-post-images-v2"
  tags = { 
    Purpose="post-images"
    Project=var.project
    Environment=var.environment 
  }
}
resource "aws_s3_bucket_versioning" "post_images" {
  bucket = aws_s3_bucket.post_images.id
  versioning_configuration { status = "Enabled" }
}
resource "aws_s3_bucket_server_side_encryption_configuration" "post_images" {
  bucket = aws_s3_bucket.post_images.id
  rule { 
    apply_server_side_encryption_by_default { 
      sse_algorithm = "AES256" 
    } 
  }
}
resource "aws_s3_bucket_public_access_block" "post_images" {
  bucket = aws_s3_bucket.post_images.id
  block_public_acls = true
  block_public_policy = false
  ignore_public_acls = true
  restrict_public_buckets = false
}
resource "aws_s3_bucket_cors_configuration" "post_images" {
  bucket = aws_s3_bucket.post_images.id
  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET","PUT","POST"]
    allowed_origins = ["https://${var.domain_name}","https://www.${var.domain_name}","https://api.${var.domain_name}"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}
resource "aws_s3_bucket" "loki_logs" {
  bucket = "${var.project}-${var.environment}-loki-logs-v2"
  tags = { 
    Purpose="loki-logs"
    Project=var.project
    Environment=var.environment 
  }
}
resource "aws_s3_bucket_server_side_encryption_configuration" "loki_logs" {
  bucket = aws_s3_bucket.loki_logs.id
  rule { 
    apply_server_side_encryption_by_default { 
      sse_algorithm = "AES256" 
    } 
  }
}
resource "aws_s3_bucket_public_access_block" "loki_logs" {
  bucket = aws_s3_bucket.loki_logs.id
  block_public_acls = true
  block_public_policy = true
  ignore_public_acls = true
  restrict_public_buckets = true
}
resource "aws_s3_bucket_lifecycle_configuration" "loki_logs" {
  bucket = aws_s3_bucket.loki_logs.id
  rule { 
    id="expire-logs"
    status="Enabled"
    expiration { days = var.environment == "prod" ? 90 : 30 } 
  }
}
