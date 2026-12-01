# Platform Automation Lab

A disposable engineering lab for a synthetic policy endpoint. GitHub Actions builds two OCI images, records their digests, and runs separate release, Kubernetes and Rundeck jobs. Ansible reconciles the workload and a restricted observer identity. A healthy image and an intentionally unready image exercise the same rollout path.

| Surface | Role |
| --- | --- |
| OKD | Target environment for a restricted workload, edge TLS Route and rollback |
| Kubernetes in kind | Disposable CI environment for Ansible, admission, digest readback, RBAC and recovery |
| Rundeck | Runs one fixed readiness job with separate operator and viewer identities |
| GitHub Actions | Builds and checks the release and supplies a short-lived handoff artifact |

The [integrated qualification run](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46696211655) passed the release, Kubernetes, Rundeck and native OKD jobs.

[Architecture and environment](docs/architecture.md) · [Founder exercise and operator runbook](docs/runbook.md) · [Qualification record](docs/qualification.md) · [GitHub Actions](https://github.com/JordanG2D/platform-automation-lab/actions)

The service is a small original fixture shaped around the public [Durable Policy Workflow](https://github.com/JordanG2D/durable-policy-workflow). It exposes deterministic readiness and one synthetic read-only policy response. It has no applicant data, providers, persistent state or proprietary dependencies.
