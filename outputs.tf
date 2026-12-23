output "app_url" {
  description = "Lab HTTP URL through the ALB; access is restricted by allowed_http_cidr"
  value       = "http://${aws_lb.app.dns_name}"
}

output "instance_id" {
  description = "Private EC2 instance ID for SSM Session Manager"
  value       = aws_instance.app.id
}

output "instance_private_ip" {
  description = "Private EC2 address"
  value       = aws_instance.app.private_ip
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "cloudwatch_log_group" {
  value = aws_cloudwatch_log_group.app.name
}

output "cloudwatch_dashboard" {
  value = aws_cloudwatch_dashboard.app.dashboard_name
}

output "cloudwatch_alarms" {
  value = [aws_cloudwatch_metric_alarm.no_healthy_targets.alarm_name, aws_cloudwatch_metric_alarm.target_5xx.alarm_name, aws_cloudwatch_metric_alarm.instance_status.alarm_name]
}
