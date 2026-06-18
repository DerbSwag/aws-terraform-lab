# RUNBOOK — aws-terraform-lab

> AWS Infrastructure as Code lab (VPC + EC2 + Docker + FastAPI)
> Updated: 2026-06-15

## Quick Reference

| Item | Value |
|------|-------|
| Cloud | AWS |
| IaC | Terraform |
| Stack | VPC, EC2, Docker, FastAPI |

---

## Procedures

### 1. Deploy Infrastructure

```bash
cd terraform/
terraform init
terraform plan
terraform apply
```

### 2. Destroy Infrastructure

```bash
terraform destroy
```

### 3. SSH to EC2

```bash
ssh -i ~/.ssh/key.pem ubuntu@<public-ip>
```

### 4. Troubleshooting

| Symptom | Fix |
|---------|-----|
| Terraform init fails | Check AWS credentials (`aws configure`) |
| EC2 unreachable | Check security group rules, verify public IP |
| Docker not running on EC2 | SSH in, `sudo systemctl start docker` |

---

## Secrets & Security

- AWS credentials: `~/.aws/credentials` (never commit)
- SSH key: local only
- `terraform.tfvars`: gitignored (contains real values)
- ห้าม commit: AWS keys, SSH private keys, tfvars

---

## Related Docs

- `README.md` — architecture diagram and setup
