variable "name" {
  description = "Distribution comment / name."
  type        = string
}

variable "origin_domain_name" {
  description = "Origin host, usually the load balancer DNS name."
  type        = string
}

variable "origin_protocol_policy" {
  description = "http-only until the load balancer has a certificate, then https-only."
  type        = string
  default     = "http-only"

  validation {
    condition     = contains(["http-only", "https-only", "match-viewer"], var.origin_protocol_policy)
    error_message = "origin_protocol_policy must be http-only, https-only or match-viewer."
  }
}

variable "origin_verify_header_name" {
  description = "Secret header sent to the origin so it can reject direct traffic."
  type        = string
  default     = "X-Origin-Verify"
}

variable "origin_verify_header_value" {
  description = "Value of the secret header."
  type        = string
  sensitive   = true
}

variable "aliases" {
  description = "Custom domain names. Needs acm_certificate_arn (in us-east-1)."
  type        = list(string)
  default     = []
}

variable "acm_certificate_arn" {
  description = "ACM certificate in us-east-1 for the aliases. Null = *.cloudfront.net certificate."
  type        = string
  default     = null
}

variable "price_class" {
  description = "PriceClass_100 (EU/NA), PriceClass_200 or PriceClass_All."
  type        = string
  default     = "PriceClass_100"
}

variable "web_acl_id" {
  description = "Optional AWS WAF web ACL ARN."
  type        = string
  default     = null
}

variable "cached_path_patterns" {
  description = "Path patterns served with caching, e.g. [\"/static/*\"]."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
