output "public_ip" {
  description = "Public IP address of the web server"
  value       = aws_instance.webserver.public_ip
}

output "bucket_name" {
  description = "Name of the S3 bucket that stores the web page"
  value       = aws_s3_bucket.site.bucket
}

output "ssh_command" {
  description = "Command to connect to the web server"
  value       = "ssh -i ~/.ssh/${var.key_name}.pem ubuntu@${aws_instance.webserver.public_ip}"
}

output "website_url" {
  description = "Address of the website"
  value       = "http://${aws_instance.webserver.public_ip}"
}
