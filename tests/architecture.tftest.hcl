mock_provider "aws" {
  override_during = plan

  mock_data "aws_availability_zones" {
    defaults = { names = ["ap-southeast-1a", "ap-southeast-1b", "ap-southeast-1c"] }
  }

  mock_data "aws_ami" {
    defaults = { id = "ami-0123456789abcdef0" }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  allowed_http_cidr = "203.0.113.10/32"
}

run "private_network_and_ingress" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2 && length(distinct(aws_subnet.public[*].availability_zone)) == 2 && aws_subnet.public[*].availability_zone == aws_subnet.private[*].availability_zone
    error_message = "ALB and private subnets must span the same two AZs."
  }

  assert {
    condition     = alltrue([for subnet in aws_subnet.private : !subnet.map_public_ip_on_launch]) && !aws_instance.app.associate_public_ip_address && aws_instance.app.subnet_id == aws_subnet.private[0].id
    error_message = "Instance must be in a private subnet without public IP assignment."
  }

  assert {
    condition     = aws_nat_gateway.main.subnet_id == aws_subnet.public[0].id && one(aws_route_table.private.route).nat_gateway_id == aws_nat_gateway.main.id && length(aws_route_table_association.private) == 2
    error_message = "Both private subnets must use NAT through the public subnet."
  }

  assert {
    condition     = !aws_lb.app.internal && toset(aws_lb.app.subnets) == toset(aws_subnet.public[*].id) && aws_vpc_security_group_ingress_rule.alb_http.cidr_ipv4 == var.allowed_http_cidr
    error_message = "ALB must be in public subnets with the restricted client CIDR."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.app_from_alb.referenced_security_group_id == aws_security_group.alb.id && aws_vpc_security_group_ingress_rule.app_from_alb.from_port == 80 && aws_vpc_security_group_ingress_rule.app_from_alb.to_port == 80 && length(aws_instance.app.vpc_security_group_ids) == 1
    error_message = "Private instance ingress must be HTTP from the ALB group."
  }

  assert {
    condition     = aws_lb_listener.http.protocol == "HTTP" && aws_lb_target_group.app.health_check[0].path == "/readyz" && aws_lb_target_group_attachment.app.target_id == aws_instance.app.id
    error_message = "Listener, health check and target attachment must route to the private instance."
  }
}

run "iam_logs_and_instance_hardening" {
  command = plan

  assert {
    condition     = aws_instance.app.metadata_options[0].http_tokens == "required" && aws_instance.app.metadata_options[0].http_put_response_hop_limit == 1 && aws_instance.app.root_block_device[0].encrypted
    error_message = "Require IMDSv2 and encrypted EBS."
  }

  assert {
    condition     = aws_instance.app.iam_instance_profile == aws_iam_instance_profile.app.name && aws_iam_role_policy_attachment.ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore" && jsondecode(aws_iam_role.app.assume_role_policy).Statement[0].Principal.Service == "ec2.amazonaws.com"
    error_message = "The private instance must use an EC2 role and standard SSM permissions."
  }

  assert {
    condition     = toset(jsondecode(aws_iam_role_policy.app_logs.policy).Statement[0].Action) == toset(["logs:CreateLogStream", "logs:PutLogEvents"]) && jsondecode(aws_iam_role_policy.app_logs.policy).Statement[0].Resource == "${aws_cloudwatch_log_group.app.arn}:log-stream:*" && aws_cloudwatch_log_group.app.retention_in_days == 14
    error_message = "Log writes must be scoped to the pre-created group with bounded retention."
  }

  assert {
    condition     = aws_cloudwatch_metric_alarm.no_healthy_targets.metric_name == "HealthyHostCount" && aws_cloudwatch_metric_alarm.no_healthy_targets.treat_missing_data == "breaching" && aws_cloudwatch_metric_alarm.target_5xx.metric_name == "HTTPCode_Target_5XX_Count" && aws_cloudwatch_metric_alarm.instance_status.metric_name == "StatusCheckFailed" && aws_cloudwatch_metric_alarm.instance_status.dimensions.InstanceId == aws_instance.app.id
    error_message = "Alarms must cover ALB health/errors and EC2 status."
  }

  assert {
    condition     = length(jsondecode(aws_cloudwatch_dashboard.app.dashboard_body).widgets) == 4 && toset([for widget in jsondecode(aws_cloudwatch_dashboard.app.dashboard_body).widgets : widget.properties.metrics[0][1]]) == toset(["HealthyHostCount", "HTTPCode_Target_5XX_Count", "CPUUtilization", "StatusCheckFailed"])
    error_message = "Dashboard must include all four intended ALB and EC2 metrics."
  }

  assert {
    condition     = one([for widget in jsondecode(aws_cloudwatch_dashboard.app.dashboard_body).widgets : widget.properties.metrics[0] if widget.properties.metrics[0][1] == "StatusCheckFailed"]) == ["AWS/EC2", "StatusCheckFailed", "InstanceId", aws_instance.app.id]
    error_message = "Status check widget must monitor the private EC2 instance."
  }
}

run "reject_open_http_cidr" {
  command = plan
  variables {
    allowed_http_cidr = "0.0.0.0/0"
  }
  expect_failures = [var.allowed_http_cidr]
}

run "reject_overlapping_subnets" {
  command = plan
  variables {
    private_subnet_cidrs = ["10.0.1.128/25", "10.0.12.0/24"]
  }
  expect_failures = [aws_vpc.main]
}

run "reject_subnet_outside_vpc" {
  command = plan
  variables {
    private_subnet_cidrs = ["10.1.11.0/24", "10.0.12.0/24"]
  }
  expect_failures = [aws_vpc.main]
}

run "reject_reserved_alb_name" {
  command = plan
  variables {
    project_name = "internal"
  }
  expect_failures = [var.project_name]
}

run "reject_reserved_alb_name_prefix" {
  command = plan
  variables {
    project_name = "internal-lab"
  }
  expect_failures = [var.project_name]
}

override_resource {
  target          = aws_subnet.public[0]
  override_during = plan
  values          = { id = "subnet-00000000000000001" }
}

override_resource {
  target          = aws_subnet.public[1]
  override_during = plan
  values          = { id = "subnet-00000000000000002" }
}

override_resource {
  target          = aws_subnet.private[0]
  override_during = plan
  values          = { id = "subnet-00000000000000003" }
}

override_resource {
  target          = aws_subnet.private[1]
  override_during = plan
  values          = { id = "subnet-00000000000000004" }
}

override_resource {
  target          = aws_nat_gateway.main
  override_during = plan
  values          = { id = "nat-00000000000000001" }
}

override_resource {
  target          = aws_security_group.alb
  override_during = plan
  values          = { id = "sg-00000000000000001" }
}

override_resource {
  target          = aws_security_group.app
  override_during = plan
  values          = { id = "sg-00000000000000002" }
}

override_resource {
  target          = aws_instance.app
  override_during = plan
  values          = { id = "i-00000000000000001" }
}

override_resource {
  target          = aws_iam_instance_profile.app
  override_during = plan
  values          = { name = "devops-lab-app-test" }
}

override_resource {
  target          = aws_cloudwatch_log_group.app
  override_during = plan
  values          = { arn = "arn:aws:logs:ap-southeast-1:123456789012:log-group:/aws/ec2/devops-lab/containers" }
}

override_resource {
  target          = aws_lb.app
  override_during = plan
  values = {
    arn_suffix = "app/devops-lab-alb/0123456789abcdef"
    arn        = "arn:aws:elasticloadbalancing:ap-southeast-1:123456789012:loadbalancer/app/devops-lab-alb/0123456789abcdef"
  }
}

override_resource {
  target          = aws_lb_target_group.app
  override_during = plan
  values = {
    arn_suffix = "targetgroup/devops-lab-tg/0123456789abcdef"
    arn        = "arn:aws:elasticloadbalancing:ap-southeast-1:123456789012:targetgroup/devops-lab-tg/0123456789abcdef"
  }
}
