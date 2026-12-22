# RUNBOOK – AWS Terraform Lab

## Local checks

Run from the repository root with Terraform 1.17.3.

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test -no-color
python3 scripts/check-bootstrap.py
terraform -chdir=remote-state init -backend=false
terraform -chdir=remote-state validate
```

The native tests use plan-only mock resources. The bootstrap script checks the rendered template and Compose config without starting containers. No AWS credentials, state migration, live plan or apply are needed for these checks.

## Future authorized deployment

1. Review the [execution plan](docs/AWS_TERRAFORM_EXECUTION_PLAN.md), budget, region, quotas and AWS operator permissions.
2. Set `allowed_http_cidr` in ignored `terraform.tfvars` to your public IPv4 /32. Select a reviewed image digest when available.
3. Run `terraform init` for the chosen local/remote state backend. Verify account, region and existing state before a real plan.
4. Save and review a plan using `terraform plan -out=lab.tfplan` and `terraform show lab.tfplan`. Expect billable NAT Gateway, EIP/public IPv4, ALB, EC2 and EBS. Apply requires separate approval.
5. For existing state from the old public EC2 configuration, remove obsolete `key_name`, `allowed_ssh_cidr`, and `public_subnet_cidr` inputs. Map the original CIDR to the first public subnet if customized. The moved blocks preserve Terraform addresses for the first public subnet and association. Moving an existing public EC2 into the private subnet requires EC2 replacement; the changed app security-group name prefix also requires security-group replacement. Back up state and any instance-local data before approving a migration plan. Review the actual replacement actions and potential downtime. Bootstrap changes can also replace the instance (`user_data_replace_on_change = true`); the local PostgreSQL volume is on the instance's root EBS filesystem and may be lost on termination. Update dependent scripts: `instance_public_ip` and `instance_public_dns` are removed; use `app_url` (ALB), `instance_id` (SSM) and `instance_private_ip`.

## Access and checks after an authorized deployment

```bash
terraform output app_url
curl -fsS "$(terraform output -raw app_url)/healthz"
curl -fsS "$(terraform output -raw app_url)/readyz"
aws ssm start-session --target "$(terraform output -raw instance_id)"
```

Session Manager requires the SSM agent online, NAT egress, AWS CLI and Session Manager plugin, plus separate operator IAM authorization. The instance role is for the instance; grant operator sessions only to approved people and targets.

Inside the SSM session:

```bash
sudo cloud-init status --long
sudo tail -n 80 /var/log/cloud-init-output.log
cd /opt/app
sudo docker compose --env-file .env --env-file logging.env ps
curl -fsS http://127.0.0.1/readyz
```

Check ALB target health in AWS, confirm three CloudWatch alarm states and four dashboard widgets (ALB healthy targets, target 5xx, EC2 CPU and EC2 status-check failures), and check the pre-created container log group. Do not print `.env` or expanded Compose configuration containing the database password. Use synthetic records only. During an approved isolated fault drill, stop only the lab database, record readiness failure and ALB alarm behavior, then restart it and verify recovery. Do not claim 503 semantics from the ALB if all targets are unhealthy; ALB may route to unhealthy targets. Record actual responses.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Provider installation fails | Registry access, provider checksum, local disk and lock file |
| SSM instance offline | Instance profile, SSM agent, NAT/default route, regional endpoints and HTTPS egress |
| Target unhealthy | Cloud-init logs, container health, DB readiness, ALB-to-app security group, target registration |
| App endpoint unavailable | Client IP allow-list, ALB listener/DNS, target state |
| Log stream absent | EC2 role propagation, awslogs options, log group ARN and NAT |
| Alarm without notifications | `alarm_action_arns` is empty by default; confirm an approved SNS topic if configured |
| Port 22 or 8000 unreachable | Intended: SSM access and ALB-only HTTP |

## Cleanup and remote state

Use only the reviewed lab account/state. Review a destroy plan before any separately authorized destroy. Destroy app resources before backend resources; NAT, ALB, EIP and EBS are billable while retained. Confirm no orphaned resources and retain sufficient evidence.

The existing S3/DynamoDB backend remains a separate bootstrap stack. Configure `remote-state/terraform.tfvars` with a unique bucket, validate and review its plan; only after a separately authorized apply may you copy `backend.tf.example` to ignored `backend.tf` and configure state migration. Verify the destination and backup before `terraform init -migrate-state`. Never delete a state bucket or locking table with dependent state.

## Secrets and configuration

Never commit actual HCL or JSON tfvars (including auto-loaded variable files), state, plan output, AWS credentials, runtime database passwords or company data. Dependency lock files are intentionally tracked. See [README](README.md), [execution plan](docs/AWS_TERRAFORM_EXECUTION_PLAN.md) and [remediation log](docs/REMEDIATION.md).
