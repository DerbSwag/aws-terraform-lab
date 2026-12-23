# Incident Log

<!-- บันทึก incident ของโปรเจกต์นี้ เรียงจากล่าสุดไปเก่าสุด -->

## Template

```
## [YYYY-MM-DD] — Brief Title

**Problem:**
อธิบายปัญหาที่เกิด

**Root Cause:**
สาเหตุ

**Fix:**
วิธีแก้ไข

**Result:**
ผลลัพธ์หลังแก้ไข

**Lessons Learned:**
สิ่งที่ได้เรียนรู้
```

---

<!-- เพิ่ม incident ใหม่ด้านล่างนี้ -->

## Reserved ALB project name — reproduced in PR review

**Problem:** A plan-only test with `project_name=internal` failed in the AWS provider because the resulting `internal-alb` name uses a reserved prefix.

**Root cause:** The project-name variable validated length and characters without checking the name generated for the ALB.

**Mitigation:** Reject generated ALB names beginning with `internal-` at variable validation, including a project named `internal`. Add negative plan-only tests for `internal` and `internal-lab`.

**Result:** Both regression tests pass by observing the expected variable failure. The suite passes 7/7; no AWS resources were created.

## Bootstrap contract mismatch — identified during offline review

**Problem:** The old bootstrap configured FastAPI container health at `/health` and omitted its database dependency. The upstream application exposes `/healthz` and `/readyz`; the latter requires PostgreSQL. A real ALB deployment using that old configuration could fail readiness.

**Root cause:** The original EC2 bootstrap was based on an earlier application contract and published FastAPI directly to the instance.

**Mitigation:** Provision a local PostgreSQL container with a password generated on the host, configure FastAPI database settings, publish Nginx only, use `/readyz` for the application and ALB, and validate the rendered Compose configuration in CI.

**Result:** Terraform and rendered configuration checks passed locally. Actual AWS runtime recovery has not been tested; this is a code-review finding, not an observed production outage.
