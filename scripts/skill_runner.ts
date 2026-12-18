import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
