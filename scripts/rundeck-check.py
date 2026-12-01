"""Exercise the real Rundeck API with three separate login sessions."""
import http.cookiejar
import json
import os
from pathlib import Path
import time
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import HTTPCookieProcessor, Request, build_opener

BASE = "http://127.0.0.1:4440"
API = "/api/41"
PROJECT = "platform-lab"
JOB = "7b283067-16c6-483d-b305-4d2c7adeacad"


def request(session, path, data=None, media="application/json", method=None):
    call = Request(
        BASE + path, data=data, method=method,
        headers={"Accept": "application/json", "Content-Type": media},
    )
    with session.open(call, timeout=10) as response:
        return response.read(), response.url


def api(session, path, payload=None, method=None):
    data = None if payload is None else json.dumps(payload).encode()
    raw, _ = request(session, API + path, data, method=method)
    return json.loads(raw)


def login(user, password):
    session = build_opener(HTTPCookieProcessor(http.cookiejar.CookieJar()))
    request(session, "/user/login")
    data = urlencode({"j_username": user, "j_password": password}).encode()
    _, destination = request(
        session, "/j_security_check", data, "application/x-www-form-urlencoded"
    )
    if destination.endswith(("/user/login", "/user/error")):
        raise RuntimeError(f"Rundeck login failed for {user}")
    assert any(item["name"] == PROJECT for item in api(session, "/projects")) or user == "admin"
    return session


def run_job(session, mode):
    return api(session, f"/job/{JOB}/run", {"options": {"mode": mode}}, "POST")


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
    readiness = build_opener()
    while True:
        try:
            request(readiness, "/user/login")
            break
        except (URLError, TimeoutError):
            if time.monotonic() >= deadline:
                raise
            time.sleep(3)

    admin = login("admin", os.environ["LAB_ADMIN_PASSWORD"])
    info = api(admin, "/system/info")
    print(f"Rundeck version: {info['system']['rundeck']['version']}")
    api(admin, "/projects", {"name": PROJECT, "config": {}}, "POST")
    definition = Path("rundeck/probe.yaml").read_bytes()
    raw, _ = request(
        admin, f"{API}/project/{PROJECT}/jobs/import?fileformat=yaml&dupeOption=create",
        definition, "application/yaml",
    )
    imported = json.loads(raw)
    assert any(job["id"] == JOB for job in imported["succeeded"]), imported

    operator = login("operator", os.environ["LAB_OPERATOR_PASSWORD"])
    viewer = login("viewer", os.environ["LAB_VIEWER_PASSWORD"])
    assert api(viewer, f"/job/{JOB}/info")["id"] == JOB
    await_execution(admin, run_job(operator, "check"), "succeeded", "POLICY_READY")
    try:
        run_job(viewer, "check")
    except HTTPError as denial:
        assert denial.code == 403, denial.code
        print("Rundeck viewer: HTTP 403 for job execution")
    else:
        raise AssertionError("Rundeck viewer unexpectedly started the job")
    await_execution(admin, run_job(operator, "fail"), "failed", "INJECTED_FAILURE")
    executions = api(admin, f"/job/{JOB}/executions")
    assert executions["paging"]["total"] == 2, executions["paging"]


if __name__ == "__main__":
    main()
