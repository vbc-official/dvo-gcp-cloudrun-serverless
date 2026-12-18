# Serverless Container Scaling on Google Cloud Run and Pub/Sub (Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub)

> **Category / Danh mục:** Cloud, DevOps & Platform | **Repository:** `vbc-official/dvo-gcp-cloudrun-serverless` | **License:** MIT

- **EN:** Deploys autoscaling stateless HTTP and event-driven containers on Google Cloud Run with concurrency tuning, Cloud SQL Auth Proxy, VPC connectors, and Pub/Sub push workers.
- **VI:** **Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub** - Triển khai container HTTP phi trạng thái và xử lý sự kiện tự co giãn trên Google Cloud Run với tinh chỉnh concurrency, Cloud SQL Auth Proxy, VPC connector và Pub/Sub.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Serverless Container Scaling on Google Cloud Run and Pub/Sub** (**Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Running containerized APIs, webhooks, or async Pub/Sub workers without managing Kubernetes nodes.
- Experiencing cold-start latency spikes, Cloud SQL connection exhaustion, or runaway scaling bills.
- Migrating background jobs to Cloud Run Services or Cloud Run Jobs with IAM-authenticated Pub/Sub triggers.

**Sample Prompts (EN / VI):**
- *"Use `dvo-gcp-cloudrun-serverless` to execute Serverless Container Scaling on Google Cloud Run and Pub/Sub for my current project."*
- *"Áp dụng skill `dvo-gcp-cloudrun-serverless` (Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Serverless Container Scaling on Google Cloud Run and Pub/Sub."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Tune container concurrency (e.g., 40-80 for I/O-bound APIs, 1-4 for CPU-heavy workers) before scaling instance count.
- Set min-instances >= 1 only on latency-critical customer APIs; allow scale-to-zero on internal/async services.
- Use least-privilege dedicated Service Accounts per Cloud Run service and OIDC/IAM authentication for internal service-to-service and Pub/Sub calls.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Service Type** | Public HTTP API, internal VPC microservice, Pub/Sub push consumer, or scheduled Cloud Run Job. |
| **Concurrency & Latency SLA** | Expected requests per second, P99 cold-start budget, and CPU/memory per instance. |
| **Downstream Dependencies** | Cloud SQL, Memorystore/Redis, GCS, or external APIs requiring VPC egress. |
| **IAM & Ingress Policy** | Public unauthenticated vs IAM-authenticated ingress and Invoker service accounts. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Service Type": "<Public HTTP API, internal VPC microservice, Pub/>",
  "Concurrency & Latency SLA": "<Expected requests per second, P99 cold-start bud>",
  "Downstream Dependencies": "<Cloud SQL, Memorystore/Redis, GCS, or external A>",
  "IAM & Ingress Policy": "<Public unauthenticated vs IAM-authenticated ingr>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Optimize Container Image and Startup
  - Ensure the container listens on $PORT, starts within a few seconds, and enables CPU boost (--cpu-boost) for faster cold starts.
  - Configure startup and liveness probes in the Cloud Run service YAML.

### Step 2: Tune Concurrency, CPU Allocation, and Scaling Bounds
  - Set --concurrency, --min-instances, and --max-instances to protect downstream databases from connection storms.
  - Choose request-based billing (CPU throttled outside requests) for bursty APIs or instance-based billing for background threads.

### Step 3: Wire VPC Egress and Managed Connections
  - Use Direct VPC Egress (preferred over legacy Serverless VPC Access connectors) for private Redis/internal APIs.
  - Connect to Cloud SQL via the built-in Cloud SQL socket/connector with bounded connection pool sizes.

### Step 4: Configure Pub/Sub Push or Cloud Run Jobs
  - Create a Pub/Sub subscription with OIDC token authentication pointing to the private Cloud Run worker URL.
  - Configure retry backoff and a Dead Letter Topic (DLT) after max delivery attempts.

### Step 5: Verify Traffic Splitting and Load Behavior
  - Deploy with --no-traffic first, validate the revision URL, then shift traffic gradually (10% -> 100%).
  - Monitor cold-start latency, container instance count, and 5xx/429 rates in Cloud Monitoring.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Max DB connections formula: max_instances * pool_size_per_instance < Cloud SQL max_connections * 0.8.
- Always set --max-instances as a hard budget circuit breaker against DDoS or retry loops.
- Use Secret Manager volume mounts or env references (--set-secrets) instead of plaintext env vars.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Leaving max-instances uncapped while opening an unauthenticated endpoint, risking unbounded scaling bills.
- [!] Running background goroutines/promises after returning the HTTP response when CPU-always-allocated is disabled (CPU gets throttled to near zero).
- [!] Using the default Compute Engine service account with Editor permissions instead of a dedicated least-privilege SA.

### Verification Checklist
- [ ] Cloud Run service/job configuration with bounded min/max instances and concurrency
- [ ] Dedicated least-privilege Service Account and Secret Manager bindings
- [ ] Direct VPC Egress / Cloud SQL connection pool sizing calculation
- [ ] Pub/Sub subscription with OIDC auth and Dead Letter Topic (if event-driven)

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/dvo-gcp-cloudrun-serverless.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\dvo-gcp-cloudrun-serverless` (Windows) or `~/.gemini/config/plugins/dvo-gcp-cloudrun-serverless` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/dvo-gcp-cloudrun-serverless/` into `.agents/skills/dvo-gcp-cloudrun-serverless` or `.claude/skills/dvo-gcp-cloudrun-serverless`.

### Repository Layout / Cấu trúc tệp
```text
dvo-gcp-cloudrun-serverless/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/dvo-gcp-cloudrun-serverless/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
