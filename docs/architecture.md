# Architecture and environment

```mermaid
flowchart TD
  Src["Reviewed Git revision"] --> CI["GitHub Actions build and smoke"]
  CI --> OCI["OCI archives and identity receipt"]
  OCI --> Registry["Disposable registry"]
  Registry --> Cluster["Pinned workload in lab project"]
  Ansible["Ansible reconciliation"] --> Cluster
  Cluster --> Service["Policy service and readiness"]
  Users["Operator and viewer"] --> Job["Rundeck readiness job"]
  Job --> Service
```

The CI run exercises Rundeck in its own private Docker network against a container from the healthy archive. It exercises the Ansible rollout in a separate kind cluster. In the OKD target, the workload is exposed by an edge TLS Route, and Rundeck can target the same route using a trusted CA and the fixed route URL.

## Environment selected for deployment

Use a disposable single-node OKD VM on an existing Proxmox host with confirmed spare capacity. The OKD 4.21 x86-64 floor is 8 vCPU, 16 GB RAM and 120 GB storage. Reserve 8 vCPU, 24 GB RAM and 160 GB storage for this lab, plus a separate small runner or sufficient isolated runner capacity for the registry and Rundeck. Use a lab-only subnet with API and ingress DNS, routable container registry with trusted TLS, outbound artifact access, and a disposable project and kube context. Check the selected OKD release's requirements and reserve storage headroom before scheduling. [OKD single-node installation requirements](https://docs.okd.io/4.21/installing/installing_sno/install-sno-preparing-to-install-sno.html)

An existing Proxmox deployment is documented. Spare compute, disk and isolated network capacity could not be measured from the current execution environment because it could not open the SSH transport to the configured control host. The desktop is excluded from placement. This execution environment had no usable KVM or Docker daemon access and could not open local network sockets. Standard GitHub-hosted Linux runners on the public repository provide an isolated CI execution boundary without a lab credential. An additional CRC 2.63 and OKD 4.22 experiment attempts a fresh single-node cluster on a disposable hosted VM. Its result is recorded separately from both kind and dedicated Proxmox deployment. Persistent access grants, external registry publication and paid infrastructure are outside this placement.

## Controls and artifact handoff

The workload runs as a non-root user, with a read-only root filesystem, default seccomp, dropped capabilities and no service account token mount. A separate observer role reads only the named deployment. The acceptance script uses a short-lived token to verify that the observer can read the deployment and receives a forbidden response when reading secrets.

CI emits single-platform OCI archives and an identity manifest with the Git revision, resolved base and image digests. Registry import compares the manifest at the expected digest after copying with digest preservation. Runtime checks compare the ready pod image ID with the original image manifest digest. The separate deliberately unhealthy image is alive but never ready. The rollout uses zero unavailable replicas and restores the last-known-good digest after the deployment progress deadline fails.

Rundeck's two application identities can view one project. Only the operator can start the fixed readiness job. The job uses an allowlisted mode and a server-supplied destination. The CI qualification starts an isolated Rundeck instance with generated disposable credentials. The user who launches the process must have Docker permissions on that isolated machine.

The OKD path requires a human-approved session or equivalent existing authorized credential. CI delivers the verified bundle to the operator. The operator imports it into the lab registry and invokes the same Ansible workflow using an explicit OKD context. CI uses read-only repository permissions and holds no OKD credentials.
