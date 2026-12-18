#!/usr/bin/env python3
"""Python runner and input validator for dvo-gcp-cloudrun-serverless."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "135",
  "slug": "dvo-gcp-cloudrun-serverless",
  "title": "Serverless Container Scaling on Google Cloud Run and Pub/Sub",
  "description": "Deploys autoscaling stateless HTTP and event-driven containers on Google Cloud Run with concurrency tuning, Cloud SQL Auth Proxy, VPC connectors, and Pub/Sub push workers.",
  "category": "Cloud, DevOps & Platform",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Service Type",
      "detail": "Public HTTP API, internal VPC microservice, Pub/Sub push consumer, or scheduled Cloud Run Job."
    },
    {
      "field": "Concurrency & Latency SLA",
      "detail": "Expected requests per second, P99 cold-start budget, and CPU/memory per instance."
    },
    {
      "field": "Downstream Dependencies",
      "detail": "Cloud SQL, Memorystore/Redis, GCS, or external APIs requiring VPC egress."
    },
    {
      "field": "IAM & Ingress Policy",
      "detail": "Public unauthenticated vs IAM-authenticated ingress and Invoker service accounts."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Optimize Container Image and Startup",
      "actions": [
        "Ensure the container listens on $PORT, starts within a few seconds, and enables CPU boost (--cpu-boost) for faster cold starts.",
        "Configure startup and liveness probes in the Cloud Run service YAML."
      ]
    },
    {
      "stepTitle": "Tune Concurrency, CPU Allocation, and Scaling Bounds",
      "actions": [
        "Set --concurrency, --min-instances, and --max-instances to protect downstream databases from connection storms.",
        "Choose request-based billing (CPU throttled outside requests) for bursty APIs or instance-based billing for background threads."
      ]
    },
    {
      "stepTitle": "Wire VPC Egress and Managed Connections",
      "actions": [
        "Use Direct VPC Egress (preferred over legacy Serverless VPC Access connectors) for private Redis/internal APIs.",
        "Connect to Cloud SQL via the built-in Cloud SQL socket/connector with bounded connection pool sizes."
      ]
    },
    {
      "stepTitle": "Configure Pub/Sub Push or Cloud Run Jobs",
      "actions": [
        "Create a Pub/Sub subscription with OIDC token authentication pointing to the private Cloud Run worker URL.",
        "Configure retry backoff and a Dead Letter Topic (DLT) after max delivery attempts."
      ]
    },
    {
      "stepTitle": "Verify Traffic Splitting and Load Behavior",
      "actions": [
        "Deploy with --no-traffic first, validate the revision URL, then shift traffic gradually (10% -> 100%).",
        "Monitor cold-start latency, container instance count, and 5xx/429 rates in Cloud Monitoring."
      ]
    }
  ],
  "rules": [
    "Max DB connections formula: max_instances * pool_size_per_instance < Cloud SQL max_connections * 0.8.",
    "Always set --max-instances as a hard budget circuit breaker against DDoS or retry loops.",
    "Use Secret Manager volume mounts or env references (--set-secrets) instead of plaintext env vars."
  ],
  "pitfalls": [
    "Leaving max-instances uncapped while opening an unauthenticated endpoint, risking unbounded scaling bills.",
    "Running background goroutines/promises after returning the HTTP response when CPU-always-allocated is disabled (CPU gets throttled to near zero).",
    "Using the default Compute Engine service account with Editor permissions instead of a dedicated least-privilege SA."
  ],
  "checklist": [
    "Cloud Run service/job configuration with bounded min/max instances and concurrency",
    "Dedicated least-privilege Service Account and Secret Manager bindings",
    "Direct VPC Egress / Cloud SQL connection pool sizing calculation",
    "Pub/Sub subscription with OIDC auth and Dead Letter Topic (if event-driven)"
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
