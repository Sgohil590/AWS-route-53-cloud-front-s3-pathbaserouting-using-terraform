
provider "aws" {
  region = "us-east-1"
}

#######################
# Route53 Hosted Zone #
#######################
resource "aws_route53_zone" "sahil_zone" {
  name = "sahil.virals.studio"
}

##########################
# S3 Bucket 1 (Website)  #
##########################
resource "aws_s3_bucket" "website" {
  bucket        = "sahil-virals-studio-website"
  force_destroy = true
}

resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.website.id
  index_document { suffix = "index.html" }
}

resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.website.id
  key          = "index.html"
  source       = "${path.module}/index.html"
  content_type = "text/html"
}

##########################
# S3 Bucket 2 (Blog)     #
##########################
resource "aws_s3_bucket" "blog" {
  bucket        = "sahil-virals-studio-blog"
  force_destroy = true
}

resource "aws_s3_bucket_website_configuration" "blog" {
  bucket = aws_s3_bucket.blog.id
  index_document { suffix = "index.html" }
}

resource "aws_s3_object" "blog_index" {
  bucket       = aws_s3_bucket.blog.id
  key          = "index.html"
  source       = "${path.module}/blog/index.html"
  content_type = "text/html"
}

##########################
# Public Access Settings #
##########################
resource "aws_s3_bucket_public_access_block" "website" {
  bucket                  = aws_s3_bucket.website.id
  block_public_acls       = true
  block_public_policy     = false
  ignore_public_acls      = true
  restrict_public_buckets = false
}

resource "aws_s3_bucket_public_access_block" "blog" {
  bucket                  = aws_s3_bucket.blog.id
  block_public_acls       = true
  block_public_policy     = false
  ignore_public_acls      = true
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "website_policy" {
  bucket = aws_s3_bucket.website.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.website.arn}/*"
    }]
  }) 
    depends_on = [aws_s3_bucket_public_access_block.website]

}

resource "aws_s3_bucket_policy" "blog_policy" {
  bucket = aws_s3_bucket.blog.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.blog.arn}/*" 
     
    }]
  }) 
   
  depends_on = [aws_s3_bucket_public_access_block.blog]
}

#############################
# CloudFront Distribution   #
#############################
resource "aws_cloudfront_distribution" "cdn" {
  enabled             = true
  default_root_object = "index.html"

  # Origin 1 - Website
  origin {
    domain_name = aws_s3_bucket_website_configuration.website.website_endpoint
    origin_id   = "website-origin"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # Origin 2 - Blog
  origin {
    domain_name = aws_s3_bucket_website_configuration.blog.website_endpoint
    origin_id   = "blog-origin"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    target_origin_id       = "website-origin"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    viewer_protocol_policy = "allow-all"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  # Path-based routing for /blog/*
  ordered_cache_behavior {
    path_pattern           = "/blog/*"
    target_origin_id       = "blog-origin"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    viewer_protocol_policy = "allow-all"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  } 
   # Serve index.html for 404 errors (SPA/blog routing)
  custom_error_response {
    error_code            = 404
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 0
  }
}

##################################
# Route53 Alias to CloudFront    #
##################################
resource "aws_route53_record" "alias" {
  zone_id = aws_route53_zone.sahil_zone.zone_id
  name    = "sahil.virals.studio"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.cdn.domain_name
    zone_id                = aws_cloudfront_distribution.cdn.hosted_zone_id
    evaluate_target_health = false
  }
}

