# Qualification record

The source was developed with AI-assisted engineering under Joshua Jordan's approved commission. Founder operation is recorded when personally exercised. This initial record is updated from actual runs.

| Acceptance criterion | Boundary and current observation |
| --- | --- |
| Source behavior | Local Node assertions for the policy response, readiness states and rejected requests passed |
| Container build and smoke | GitHub Actions path implemented. Run evidence pending |
| Ansible convergence and rollback | GitHub Actions path implemented for kind. Run evidence pending |
| Rundeck allowed, denied and failed execution | Native API proof implemented. Run evidence pending |
| OpenShift workload, restricted SCC, Route, image identity, Ansible and rollback | Unqualified. The existing Proxmox facility is documented, but this session could not open the SSH transport to verify spare capacity or obtain an isolated OKD endpoint |
| Rundeck against an OKD Route | Unqualified. CI checks a separate Docker fixture network |
| Evidence, costs and cleanup | No dedicated VM, paid infrastructure or persistent credentials were created. The CI runner records the release and component results in workflow logs |

Keep the failed gate, corrective action and resulting claim when updating this record. Treat local, hosted CI and deployed OKD results as different evidence boundaries.

## Initial hosted attempt

[Run 1](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46684982932) built both OCI archives and passed source validation. The first container readiness request hit a connection reset during startup. Downstream jobs were skipped. The next revision bounds retries across startup socket errors and retains container logs before cleanup.

[Run 2](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685333728) passed the restricted container smoke. The kind cluster and local registry started and verified both manifest digests. The rollout harness then exited before Ansible because its usage expression was parsed as a shell pipeline. Rundeck hit a startup connection reset before login. The rollout argument parser and Rundeck startup retry were corrected for the next attempt.

Run 4 reached the Rundeck login page while database migrations were still active. Its form login returned HTTP 404. The next run used three separate disposable API tokens with configured roles and waited for authenticated system readiness before provisioning the fixture project.

[Run 5](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685838062) deployed a ready Kubernetes replica and exposed an idempotence defect. The second Ansible run still reported a change because the implementation inferred reconciliation from client-side apply output. The replacement uses an API-server-side dry-run comparison and applies only when it detects drift.

[Run 7](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46686247061) authenticated to Rundeck and imported the job. The API assigned an ID different from the harness's assumption. The corrected harness checks the import receipt's project, group and job name, then uses the server-assigned ID for all remaining checks.
