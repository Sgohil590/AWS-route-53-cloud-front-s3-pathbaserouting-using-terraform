

variable "bucket_name" {
  description = "The name of the s3 bucket to create for static website hosting"
  type       = string 
} 
variable "domain_name" {
  description = "Custom domain name for CloudFront (e.g. sahil.virals.studio)"
  type        = string
}

variable "hosted_zone_id" {
  description = "Route 53 Hosted Zone ID for the domain"
  type        = string
}

