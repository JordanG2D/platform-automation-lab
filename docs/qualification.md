# Qualification record

Joshua Jordan approved the commission. AI-assisted engineering implemented and exercised the lab. This record credits personally performed founder operation only after an observed founder exercise.

## Hosted acceptance

[Passing run 10](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46686926909) exercised source revision `7e05dcaca63ae3362b5d9718868222fd99955ea9`. Runner jobs used isolated Linux VMs. Kind v0.33.0 booted Kubernetes v1.37.0. Ansible Core 2.18.12 and Rundeck 5.20.1 ran the automation checks.

| Criterion | Recorded result | Boundary |
| --- | --- | --- |
| CI build, immutable release and smoke | **Pass.** Two OCI images built. The healthy image returned readiness and the expected synthetic policy under UID 12345 with a read-only filesystem and dropped capabilities. Release archive and manifest checksums verified. | GitHub-hosted runner and local registry |
| Ansible convergence | **Pass.** The first reconciliation changed the deployment resources. The second returned `changed=0`. | Kubernetes in kind |
| Runtime identity and scoped access | **Pass.** The ready pod image ID matched the expected manifest digest. A short-lived observer token read the named deployment and received a forbidden response when listing secrets. The namespace enforced Kubernetes Restricted pod security. | Kubernetes in kind |
| Failure and rollback | **Pass.** The deliberately unhealthy image stayed running and unready. The deployment exceeded its progress deadline. Reapplying the healthy digest recovered readiness and the synthetic policy response. | Kubernetes in kind |
| Rundeck | **Pass.** Execution 1 succeeded with `POLICY_READY`. The viewer received HTTP 403 and added no execution. Execution 2 failed with `INJECTED_FAILURE`. | Native Rundeck and the synthetic container on an isolated Docker network |
| OKD workload, SCC, TLS Route and integrated Rundeck | **Partial.** [Run 11](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46687088517) booted real OKD 4.22.0-okd-scos.6 with Kubernetes v1.35.5, imported both checked artifacts into the integrated registry and applied the workload and Route via Ansible. The healthy rollout exceeded its 40-second progress deadline before later checks could run. [Run 16](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46690729370) extends the OKD deadline, checks pull authority and collects pod and event diagnostics if rollout stalls. Its deployment verdict is pending. | Separate real OKD gate |
| Teardown | **Pass for hosted kind.** The cleanup step removed the cluster and registry. The Rundeck harness removes its disposable containers, network and token file on exit. | Hosted CI. Dedicated Proxmox placement is unverified |

| Image in run 10 | OCI manifest digest |
| --- | --- |
| Healthy | `sha256:29ccf05b2c94c5228498bd5bbd8fe71e5ab67058ca54bd36dae364a5fd9a6b61` |
| Unhealthy | `sha256:0ab58ea26dc3d2b2b754499c5f858488a5995c19614725d557e55cec82d158a1` |

Workflow artifacts expire after two days. The recorded revision, input identity, manifest digests and job outcomes remain in the public run. Rebuild from the reviewed revision when the release archive is unavailable and record the newly generated identities.

No dedicated VM, paid infrastructure or persistent credentials were provisioned. [Practice the release, recovery and authorization exercises](runbook.md).

## Earlier failures and corrections

[Run 1](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46684982932) built both OCI archives and passed source validation. The first container readiness request hit a connection reset during startup. Downstream jobs were skipped. The next revision bounds retries across startup socket errors and retains container logs before cleanup.

[Run 2](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685333728) passed the restricted container smoke. The kind cluster and local registry started and verified both manifest digests. The rollout harness then exited before Ansible because its usage expression was parsed as a shell pipeline. Rundeck hit a startup connection reset before login. The rollout argument parser and Rundeck startup retry were corrected for the next attempt.

Run 4 reached the Rundeck login page while database migrations were still active. Its form login returned HTTP 404. The next run used three separate disposable API tokens with configured roles and waited for authenticated system readiness before provisioning the fixture project.

[Run 5](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685838062) deployed a ready Kubernetes replica and exposed an idempotence defect. The second Ansible run still reported a change because the implementation inferred reconciliation from client-side apply output. The replacement uses an API-server-side dry-run comparison and applies only when it detects drift.

[Run 7](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46686247061) authenticated to Rundeck and imported the job. The API assigned an ID different from the harness's assumption. The corrected harness checks the import receipt's project, group and job name, then uses the server-assigned ID for all remaining checks.

The alternate [CRC 2.64 run](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46688610179) verified the signed OKD bundle and reached the end of extraction as its 14-minute setup limit expired. No VM was started. The cleanup action reported that no machine existed. The main qualification path returned to CRC 2.63, which had booted successfully in run 11.
