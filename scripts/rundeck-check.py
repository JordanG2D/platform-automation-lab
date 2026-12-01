"""Exercise the real Rundeck API with three separate scoped credentials."""
import json
import os
from pathlib import Path
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

BASE = "http://127.0.0.1:4440"
API = "/api/41"
PROJECT = "platform-lab"


def request(token, path, data=None, media="application/json", method=None):
    call = Request(
        BASE + path, data=data, method=method,
        headers={"Accept": "application/json", "Content-Type": media, "X-Rundeck-Auth-Token": token},
    )
    with urlopen(call, timeout=10) as response:
        return response.read()


def api(session, path, payload=None, method=None):
    data = None if payload is None else json.dumps(payload).encode()
    raw = request(session, API + path, data, method=method)
    return json.loads(raw)


def run_job(session, job_id, mode):
    return api(session, f"/job/{job_id}/run", {"options": {"mode": mode}}, "POST")


def await_execution(session, result, expected, marker):
    execution_id = result["id"]
    deadline = time.monotonic() + 55
    while time.monotonic() < deadline:
        state = api(session, f"/execution/{execution_id}")["status"]
        if state not in {"running", "scheduled"}:
            output = api(session, f"/execution/{execution_id}/output")
            logs = "\n".join(item.get("log", "") for item in output["entries"])
            assert state == expected and marker in logs, (execution_id, state, logs)
            print(f"Rundeck execution {execution_id}: {state}; marker {marker}")
            return
        time.sleep(1)
    raise RuntimeError(f"Rundeck execution {execution_id} exceeded 55 seconds")


def main():
    deadline = time.monotonic() + 180
    admin = os.environ["LAB_ADMIN_TOKEN"]
    while True:
        try:
            info = api(admin, "/system/info")
            break
        except (URLError, OSError, json.JSONDecodeError):
            if time.monotonic() >= deadline:
                raise
            time.sleep(3)
    print(f"Rundeck version: {info['system']['rundeck']['version']}")
    api(admin, "/projects", {"name": PROJECT, "config": {}}, "POST")
    definition = Path("rundeck/probe.yaml").read_bytes()
    raw = request(
        admin, f"{API}/project/{PROJECT}/jobs/import?fileformat=yaml&dupeOption=create",
        definition, "application/yaml",
    )
    imported = json.loads(raw)
    assert len(imported["succeeded"]) == 1 and not imported["failed"], imported
    job = imported["succeeded"][0]
    assert (job["project"], job["group"], job["name"]) == (PROJECT, "lab", "policy-readiness")
    job_id = job["id"]

    operator = os.environ["LAB_OPERATOR_TOKEN"]
    viewer = os.environ["LAB_VIEWER_TOKEN"]
    assert any(job["id"] == job_id for job in api(viewer, f"/project/{PROJECT}/jobs"))
    await_execution(admin, run_job(operator, job_id, "check"), "succeeded", "POLICY_READY")
    try:
        run_job(viewer, job_id, "check")
    except HTTPError as denial:
        assert denial.code == 403, denial.code
        print("Rundeck viewer: HTTP 403 for job execution")
    else:
        raise AssertionError("Rundeck viewer unexpectedly started the job")
    await_execution(admin, run_job(operator, job_id, "fail"), "failed", "INJECTED_FAILURE")
    executions = api(admin, f"/job/{job_id}/executions")
    assert executions["paging"]["total"] == 2, executions["paging"]


if __name__ == "__main__":
    main()
