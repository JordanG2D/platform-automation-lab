# Qualification record

Joshua Jordan approved the commission. AI-assisted engineering implemented and exercised the lab. This record credits personally performed founder operation only after an observed founder exercise.

## Final integrated acceptance

[Run 18](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46696211655) passed all four jobs on source revision `8b89201bea187c4dab8feffc4dd227e1b8a41949`. The OKD job ran CRC 2.63.0, OKD 4.22.0-okd-scos.6, Kubernetes v1.35.5, Ansible Core 2.20.5, and Rundeck 5.20.1.

| Commission criterion | Observed result |
| --- | --- |
| Deploy, identify and smoke the workload | **Pass.** Verified OCI archive checksums and registry digests, matched the healthy pod to the CI manifest digest, observed a restricted OpenShift SCC, and read the synthetic policy over the TLS Route. |
| Reconcile through Ansible | **Pass.** The first OKD reconciliation changed resources. The second recorded zero changes for the Deployment bundle and Route. |
| Scope operator access | **Pass.** The short-lived observer identity read the named deployment and received a forbidden response for secrets. Rundeck's viewer received HTTP 403 and added no execution. |
| Exercise controlled execution and recover | **Pass.** The live but unready image exceeded the OKD deployment progress deadline. Reapplying the healthy digest restored readiness and policy delivery over TLS. Then the Rundeck operator reached that same Route and recorded `POLICY_READY`. The injected run failed with `INJECTED_FAILURE`. |
| Preserve evidence and tear down | **Pass.** GitHub Actions retained the checked release and run logs. It verified namespace absence and CRC reported that it deleted the instance. The pre-delete `crc status` diagnostic could not query libvirt state. The deletion command completed successfully and the hosted runner ended. |

| Image in run 18 | OCI manifest digest |
| --- | --- |
| Healthy | `sha256:d571ab54ce5a81791fe78b5c649f091a2d0d06c6fd115c164db1e39928a05a21` |
| Unhealthy | `sha256:ae8f504afe334158538ce8bdd022117ca3888d5279d82e66b547a2ab19bcc79d` |
| Node base | `docker.io/library/node:22-alpine@sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a` |

This is single-node lab qualification. Dedicated Proxmox capacity and placement, production operation, multi-node failure and founder hands-on operation remain outside the recorded result.

## Earlier component acceptance

[Passing run 10](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46686926909) exercised source revision `7e05dcaca63ae3362b5d9718868222fd99955ea9`. Runner jobs used isolated Linux VMs. Kind v0.33.0 booted Kubernetes v1.37.0. Ansible Core 2.18.12 and Rundeck 5.20.1 ran the automation checks.

| Criterion | Recorded result | Boundary |
| --- | --- | --- |
| CI build, immutable release and smoke | **Pass.** Two OCI images built. The healthy image returned readiness and the expected synthetic policy under UID 12345 with a read-only filesystem and dropped capabilities. Release archive and manifest checksums verified. | GitHub-hosted runner and local registry |
| Ansible convergence | **Pass.** The first reconciliation changed the deployment resources. The second returned `changed=0`. | Kubernetes in kind |
| Runtime identity and scoped access | **Pass.** The ready pod image ID matched the expected manifest digest. A short-lived observer token read the named deployment and received a forbidden response when listing secrets. The namespace enforced Kubernetes Restricted pod security. | Kubernetes in kind |
| Failure and rollback | **Pass.** The deliberately unhealthy image stayed running and unready. The deployment exceeded its progress deadline. Reapplying the healthy digest recovered readiness and the synthetic policy response. | Kubernetes in kind |
| Rundeck | **Pass.** Execution 1 succeeded with `POLICY_READY`. The viewer received HTTP 403 and added no execution. Execution 2 failed with `INJECTED_FAILURE`. | Native Rundeck and the synthetic container on an isolated Docker network |
| Native OKD rollout | **Pass.** [Run 16](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46690729370) imported both exact OCI manifests, applied the workload and TLS Route, matched the ready pod image digest, observed a restricted SCC, passed the TLS smoke test, recorded Ansible `changed=0` and scoped observer access, detected the unhealthy deployment and restored the healthy digest and TLS smoke result. | Disposable CRC 2.63.0 running OKD 4.22.0-okd-scos.6 |
| Rundeck to the native OKD Route | **Run 16 defect, resolved in run 18.** The integrated harness exited before starting the Rundeck container. The corrected path installs a readable CA certificate and verifies the destination with TLS before starting Rundeck. Standalone Rundeck passed in both runs. | Integrated Route check |
| Teardown | **Pass for hosted kind.** The cleanup step removed the cluster and registry. The Rundeck harness removes its disposable containers, network and token file on exit. | Hosted CI. Dedicated Proxmox placement is unverified |

| Image in run 10 | OCI manifest digest |
| --- | --- |
| Healthy | `sha256:29ccf05b2c94c5228498bd5bbd8fe71e5ab67058ca54bd36dae364a5fd9a6b61` |
| Unhealthy | `sha256:0ab58ea26dc3d2b2b754499c5f858488a5995c19614725d557e55cec82d158a1` |

Run 16 exercised source revision `08295d2667105d2814f25e5d27ac876dce07b575`, Ansible Core 2.20.5 and Kubernetes v1.35.5 on OKD. Its healthy image was `sha256:333f8306d1086852490540d4a720d20d9ddc5e1f4cf4d111b9cb77171509f2f9` and its deliberately unhealthy image was `sha256:0859063c817dd2a3f2851f1a738a2ddc7aab9db7e5902f7ade1c9536ca246466`. The CRC cleanup recorded deletion of the instance after the extra integrated step failed.

Workflow artifacts expire after two days. The recorded revision, input identity, manifest digests and job outcomes remain in the public run. Rebuild from the reviewed revision when the release archive is unavailable and record the newly generated identities.

No dedicated VM, paid infrastructure or persistent credentials were provisioned. [Practice the release, recovery and authorization exercises](runbook.md).

## Earlier failures and corrections

[Run 1](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46684982932) built both OCI archives and passed source validation. The first container readiness request hit a connection reset during startup. Downstream jobs were skipped. The next revision bounds retries across startup socket errors and retains container logs before cleanup.

[Run 2](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685333728) passed the restricted container smoke. The kind cluster and local registry started and verified both manifest digests. The rollout harness then exited before Ansible because its usage expression was parsed as a shell pipeline. Rundeck hit a startup connection reset before login. The rollout argument parser and Rundeck startup retry were corrected for the next attempt.

Run 4 reached the Rundeck login page while database migrations were still active. Its form login returned HTTP 404. The next run used three separate disposable API tokens with configured roles and waited for authenticated system readiness before provisioning the fixture project.

[Run 5](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46685838062) deployed a ready Kubernetes replica and exposed an idempotence defect. The second Ansible run still reported a change because the implementation inferred reconciliation from client-side apply output. The replacement uses an API-server-side dry-run comparison and applies only when it detects drift.

[Run 7](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46686247061) authenticated to Rundeck and imported the job. The API assigned an ID different from the harness's assumption. The corrected harness checks the import receipt's project, group and job name, then uses the server-assigned ID for all remaining checks.

The alternate [CRC 2.64 run](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46688610179) verified the signed OKD bundle and reached the end of extraction as its 14-minute setup limit expired. No VM was started. The cleanup action reported that no machine existed. The main qualification path returned to CRC 2.63, which had booted successfully in run 11.

[Run 11](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46687088517) booted OKD and applied the workload and Route. Its healthy pod missed the 40-second progress deadline. Run 16 used a longer healthy convergence window, an explicit check for scoped image-pull authority, and pod/event capture on rollout failures. The native rollout, failure detection and recovery passed.
