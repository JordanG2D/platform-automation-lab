# Founder exercise and operator runbook

## 1. Identify the build

Start with the [passing integrated run](https://github.com/JordanG2D/platform-automation-lab/actions/runs/46696211655). To repeat the hosted exercise, open the [qualification workflow](https://github.com/JordanG2D/platform-automation-lab/actions/workflows/qualification.yml) and select **Run workflow → Boot disposable OKD and execute its deployment qualification**. Record the source revision, the runner results, and the healthy and unhealthy image digests from the release job. Download and extract its `platform-lab-release` artifact into `release/`. Use a runner with the same OS architecture, `oc`, Ansible Core, Skopeo, jq, curl and trusted registry credentials. From the repository root, verify `(cd release && sha256sum -c SHA256SUMS)`. Build a new artifact from the reviewed revision if the short-lived CI artifact has expired.

## 2. Deploy in the disposable OKD project

Use an already commissioned isolated OKD context and pre-create the `platform-lab` project as an authorized cluster operator. The deployment user needs to reconcile the namespaced resources and create a short-lived token for the observer check. The private lab registry repository must be reachable and trusted by the cluster. Use an existing ephemeral registry login if one is required. Verify the active API and node readiness before changing the project.

```bash
oc --context "$LAB_CONTEXT" get clusterversion
oc --context "$LAB_CONTEXT" get nodes
bash scripts/push-release.sh "$LAB_IMAGE_REPOSITORY"
bash scripts/qualify-rollout.sh okd "$LAB_CONTEXT" platform-lab "$LAB_IMAGE_REPOSITORY"
```

The OKD path uses the normal system TLS trust chain for the Route, including any lab CA installed on the disposable operator machine. The script checks the second Ansible recap, ready image digest, assigned SCC, TLS Route smoke test, observer authorization, failed rollout condition, restored healthy image digest and final smoke.

## 3. Troubleshoot and explain

Use a second terminal during the unhealthy rollout. Confirm the new pod is running with a failed readiness probe and that the healthy replica remains available.

```bash
oc --context "$LAB_CONTEXT" -n platform-lab get pods -o wide
oc --context "$LAB_CONTEXT" -n platform-lab describe deploy/policy-demo
oc --context "$LAB_CONTEXT" -n platform-lab get events --sort-by=.lastTimestamp
```

Explain why liveness is green when readiness is red, why the operator reapplies an exact digest from the release receipt, and how the deployment's availability setting preserves service while the unhealthy candidate is pending. Compare the observer identity's permitted deployment read with its denied secret read. The workload identity has no token mount.

## 4. Exercise Rundeck

On a disposable Docker runner, import the same verified archive with `skopeo copy oci-archive:release/healthy.tar docker-daemon:policy-lab:smoke` and run `bash scripts/qualify-rundeck.sh`. It starts a fresh Rundeck server, imports the project job, and exercises separate operator and viewer credentials. Read the successful readiness trace, the denied viewer request, and the injected controlled failure. Explain why the fixed destination is operator configuration and why the job accepts only the check and fail modes.

To repeat against an actual OKD Route from a disposable Linux runner, set `LAB_PROBE_URL` to the HTTPS Route origin and `LAB_PROBE_CA` to its trusted CA file before invoking the same Rundeck harness. The runner must resolve and reach the Route and must have TCP 4440 free on loopback. Record this integrated result separately from the fixture-network exercise.

## 5. Capture and tear down

Record the exact release identity, OKD and automation tool versions, readiness and route evidence, HTTP denial, rollout condition, image ID, recovery smoke result, and teardown disposition. Keep kubeconfigs, tokens, route hostnames and private registry identity out of the public evidence. Delete only the disposable project and registry resources created for this exercise, and verify their absence before releasing lab capacity. CI jobs have their own bounded cleanup steps.

In an interview, use the qualification record to distinguish what you personally ran from earlier CI evidence and from AI-assisted implementation.
