#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="135"
SKILL_SLUG="dvo-gcp-cloudrun-serverless"
REPO_URL="https://github.com/vbc-official/dvo-gcp-cloudrun-serverless.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Service Type" "Public HTTP API, internal VPC microservice, Pub/Sub push consumer, or scheduled Cloud Run Job."
  printf '  - %s: %s\n' "Concurrency & Latency SLA" "Expected requests per second, P99 cold-start budget, and CPU/memory per instance."
  printf '  - %s: %s\n' "Downstream Dependencies" "Cloud SQL, Memorystore/Redis, GCS, or external APIs requiring VPC egress."
  printf '  - %s: %s\n' "IAM & Ingress Policy" "Public unauthenticated vs IAM-authenticated ingress and Invoker service accounts."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Cloud Run service/job configuration with bounded min/max instances and concurrency"
  printf '%s\n' "2. [ ] Dedicated least-privilege Service Account and Secret Manager bindings"
  printf '%s\n' "3. [ ] Direct VPC Egress / Cloud SQL connection pool sizing calculation"
  printf '%s\n' "4. [ ] Pub/Sub subscription with OIDC auth and Dead Letter Topic (if event-driven)"
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
