"""Verify the module's policy wiring against the pinned Helm chart."""

import base64
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

import yaml

MODULE = Path(__file__).resolve().parents[1]
FIXTURE = "tests/fixture.tfvars.json"
ARCHIVE_SHA256 = "22552648d4e2eda723da35172693b45311976517523d07c76f44146b08eda5d2"

WORKLOADS = {
    "platform": "opencti-server",
    "worker": "opencti-worker",
    "opensearch": "opensearch-cluster-master",
    "rabbitmq": "opencti-rabbitmq",
    "rustfs": "opencti-rustfs",
    "dragonfly": "opencti-redis",
}

# Source, destination, and the allowed pod port. Use pod ports, including
# the platform's targetPort 4000, regardless of the published Service port.
EXPECTED_INGRESS = {
    ("worker", "platform", 4000),
    ("platform", "opensearch", 9200),
    ("platform", "rustfs", 9000),
    ("platform", "rabbitmq", 5672),
    ("platform", "rabbitmq", 15672),
    ("worker", "rabbitmq", 5672),
    ("platform", "dragonfly", 6379),
}


def run(*args, **kwargs):
    return subprocess.run(args, cwd=MODULE, check=True, text=True, **kwargs)


def matches(selector, labels):
    return all(labels.get(key) == value for key, value in selector.items())


def check_policies(manifests, policies):
    workloads = {
        item["metadata"]["name"]: item["spec"]["template"]
        for item in manifests if item["kind"] in {"Deployment", "StatefulSet"}
    }
    assert set(workloads) == set(WORKLOADS.values()), f"Unexpected workloads: {set(workloads)}"
    pods = {role: workloads[name] for role, name in WORKLOADS.items()}
    services = [item["spec"] for item in manifests if item["kind"] == "Service"]
    assert all(service.get("type", "ClusterIP") == "ClusterIP" for service in services)
    assert not any(item["kind"] in {"Ingress", "NetworkPolicy"} for item in manifests)

    def selected_roles(selector):
        return {
            role for role, pod in pods.items()
            if matches(selector, pod["metadata"]["labels"])
        }

    actual_ingress = set()
    for destination, policy in policies.items():
        assert selected_roles(policy["selector"]) == {destination}, f"Policy target: {destination}"
        pod = pods[destination]
        pod_ports = {
            port.get("name", str(port["containerPort"])): port["containerPort"]
            for container in pod["spec"]["containers"] for port in container.get("ports", [])
        }
        service_targets = {
            port.get("targetPort", port["port"])
            for service in services
            if service.get("selector") and selected_roles(service["selector"]) == {destination}
            for port in service["ports"]
        }
        service_ports = {pod_ports.get(port, port) for port in service_targets}
        for rule in policy["ingress"]:
            sources = selected_roles(rule["source"])
            assert len(sources) == 1, f"Policy source for {destination}: {sources}"
            source, = sources
            for port in rule["ports"]:
                assert port in service_ports and port in pod_ports.values(), f"{destination}:{port}"
                actual_ingress.add((source, destination, port))
    assert actual_ingress == EXPECTED_INGRESS, (actual_ingress, EXPECTED_INGRESS)


def main(archive):
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    if digest != ARCHIVE_SHA256:
        raise ValueError(f"Unexpected chart archive SHA-256: {digest}")
    expression = "base64encode(jsonencode({ values = local.helm_values, policies = local.component_ingress }))"
    result = run("terraform", "console", f"-var-file={FIXTURE}", input=expression + "\n", capture_output=True)
    inputs = json.loads(base64.b64decode(json.loads(result.stdout)))
    namespace = json.loads((MODULE / FIXTURE).read_text())["namespace"]

    with tempfile.TemporaryDirectory() as directory:
        values = Path(directory) / "values.yaml"
        values.write_text(inputs["values"])
        flags = ("-f", str(values), "--kube-version", "1.27.16")
        run("helm", "lint", str(archive), *flags)
        result = run("helm", "template", "opencti", str(archive), "-n", namespace, *flags, capture_output=True)
    check_policies(list(filter(None, yaml.safe_load_all(result.stdout))), inputs["policies"])
    print("OpenCTI NetworkPolicies match the rendered workloads and Service ports.")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: python3 tests/check_render.py /path/to/opencti-4.0.10.tgz")
    main(Path(sys.argv[1]).resolve())
