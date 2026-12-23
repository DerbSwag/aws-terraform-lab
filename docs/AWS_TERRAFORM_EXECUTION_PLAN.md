# AWS Terraform Execution Plan

Status: implementation, offline validation and initial Draft PR CI verified; real AWS execution pending. See [remediation evidence](REMEDIATION.md#remote-ci-evidence) for the commit-specific CI record.

## Phase 0 — Prepare and review

- Confirm an intended lab-only AWS account and region, operator authentication and MFA. Avoid root credentials.
- Set a budget. Estimate EC2/EBS, NAT Gateway (hourly and processing), public IPv4, ALB (hourly and LCU), CloudWatch logs/metrics and data transfer with the AWS Pricing Calculator.
- Use an operator role with scoped permissions for VPC, EC2, ELBv2, IAM role/profile creation and PassRole, CloudWatch Logs/alarms/dashboard, plus state access if using remote state. No operator IAM identities or credentials are created by this code.
- Enter the intended client /32 and optional existing SNS notification ARN into ignored tfvars. Review mutable images versus immutable digest.
- Run the no-credentials validation commands in the root README. Review actual AWS account and region with `aws sts get-caller-identity` only in a future authorized session.

## Phase 1 — Optional state backend (separate stack)

- Review existing `remote-state/` configuration and unique bucket name. The legacy DynamoDB lock-table pattern is retained for the existing lab example.
- Review an actual plan before separately authorized backend creation.
- If migrating, check source/destination, back up state securely and confirm the new backend before migration; do not destroy backend resources with dependent state.

## Phase 2 — Review infrastructure plan

- Confirm two standard AZs, four CIDRs inside the VPC, public ALB / private target, NAT in public AZ 1, no instance public IP or inbound SSH, ALB-only target SG, IMDSv2, encrypted EBS, SSM instance profile and scoped log writes.
- Review `terraform plan -out=lab.tfplan` and `terraform show lab.tfplan` after explicit permission for live account access. Do not apply unreviewed or stale plans. Migration from the earlier single public subnet design requires replacement of an existing EC2 and app security group. Check instance-local data backup, downtime and removed public-IP/DNS outputs as described in the [runbook](../RUNBOOK.md#future-authorized-deployment).
- Record cost estimate, plan summary, expected resource changes and approval.

## Phase 3 — Authorized deployment and smoke verification

After separate approval, deploy reviewed plan. Follow the runbook to check target health, HTTP /healthz and /readyz, SSM access, no public IP/SSH/database port exposure, log streams, CloudWatch dashboard and alarm states. Run a bounded synthetic CRUD and database outage/recovery drill only against the disposable lab. Record actual results and any unexpected behavior. An SNS action is optional and requires an existing approved topic.

## Phase 4 — Cleanup

Review a destroy plan and obtain separate permission before destroying. Check for costs/resources including NAT, EIP, ALB, EC2/EBS, log group and alarms/dashboard. Clean up app before any backend; preserve state until all dependent resources are resolved.

## Future scope

RDS private DB with backup and recovery, TLS/ACM and DNS, autoscaling and per-AZ resilient NAT/egress, scoped operator automation, immutable images, monitoring of alarm delivery, and application authentication. Do not represent these as completed. The present architecture has a single instance and NAT gateway, a local database, and CIDR-scoped HTTP.
