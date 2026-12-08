output "domain_name" {
  description = "CloudFront domain name (xxxx.cloudfront.net)."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "distribution_id" {
  description = "Distribution ID, e.g. for cache invalidations."
  value       = aws_cloudfront_distribution.this.id
}

output "hosted_zone_id" {
  description = "Zone ID for Route 53 alias records."
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}
