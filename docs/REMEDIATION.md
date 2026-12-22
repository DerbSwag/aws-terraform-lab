# Remediation and validation

Baseline: `9013d82` (`main`), single public subnet, public EC2, direct SSH and Nginx HTTP ingress. The former bootstrap declared an outdated `/health` check and did not provide the PostgreSQL dependency needed by the upstream FastAPI `/readyz` endpoint. The revised stack is an offline-validated lab design; it has not been deployed to AWS.

## Remediation Implemented

| Finding or improvement | Implementation | Verification |
| --- | --- | --- |
| Public EC2 and direct ingress | Two standard AZs, two public and two private subnets, NAT egress, public ALB, private EC2 without public IP or SSH, restricted client CIDR and ALB-only app group | Terraform mocked plan and negative CIDR tests |
| Instance access and credential scope | EC2 trust role, SSM core attachment, scoped log-write policy, IMDSv2 with hop limit one, encrypted EBS | Mocked IAM/instance assertions |
| Missing observability | Pre-created CloudWatch log group with 14-day retention, Docker awslogs streams, ALB health and target errors, EC2 status alarms, dashboard, optional existing SNS topic | Mocked plan assertions; rendered Compose validation |
| Bootstrap contract mismatch | Internal PostgreSQL with locally generated password, FastAPI and DB ports unpublished, `/readyz` checks, Nginx proxy; package-manager installation | Upstream FastAPI source reviewed; shell syntax and Compose configuration validated |
| Reproducibility and testing | Terraform 1.17.3, signed AWS provider 5.100.0, dependency lock files, CI credential-free mocked plans and bootstrap configuration checks | Local commands below |

## Local verification evidence

- Terraform CLI 1.17.3 (download archive SHA256 matched the official release checksum). AWS provider 5.100.0 installed and signature verified by Terraform. The same verified local provider and lock file were reused for the separate backend stack.
- `terraform fmt -check -recursive`, app `terraform validate`, and `terraform -chdir=remote-state validate` passed.
- `terraform test -no-color`: 5 passed, 0 failed. Tests use mock providers and all five runs use `command = plan`.
- `python scripts/check-bootstrap.py`: rendered Bash syntax and Compose config passed with synthetic input; zero containers started.
- `git diff --cached --check` and Gitleaks 8.30.1 staged scan with redaction passed. The scan covered the staged changes and reported no leaks; real tfvars, state, plans and runtime credentials remain ignored.

## Verification limits and future work

No AWS credentials used, live account plan, apply, state migration, deploy or cloud resource changes performed. Mocked plans validate Terraform configuration and selected invariants. They cannot establish deployability, quotas, IAM behavior, ALB target readiness, SSM online status, container image pull, database startup or actual CloudWatch log delivery/alarm evaluation. After separate deployment approval, follow the runbook for live tests.

The lab remains HTTP-only behind a restricted CIDR, with one EC2 and one NAT, local PostgreSQL, mutable image defaults, and optional alarm actions; see README cost/availability limits. The existing remote-state locking approach is unchanged. No remote CI run has occurred for this local change.

## Reference documentation

- [Terraform provider mocking](https://developer.hashicorp.com/terraform/language/tests/mocking)
- [Docker CloudWatch Logs driver and IAM permissions](https://docs.docker.com/engine/logging/drivers/awslogs/)
- [SSM Agent for Ubuntu](https://docs.aws.amazon.com/systems-manager/latest/userguide/agent-install-ubuntu-64-snap.html)
- [Application Load Balancer CloudWatch metrics](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-cloudwatch-metrics.html)
