---
name: dvo-gcp-cloudrun-serverless
description: >-
  Use when: Running containerized APIs, webhooks, or async Pub/Sub workers without managing Kubernetes nodes. Deploys autoscaling stateless HTTP and event-driven containers on Google Cloud Run with concurrency tuning, Cloud SQL Auth Proxy, VPC connectors, and Pub/Sub push workers. Produces: Cloud Run service/job configuration with bounded min/max instances and concurrency. | Kích hoạt khi cần: Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub - Triển khai container HTTP phi trạng thái và xử lý sự kiện tự co giãn trên Google Cloud Run với tinh chỉnh concurrency, Cloud SQL Auth Proxy, VPC connector và Pub/Sub..
---

# Serverless Container Scaling on Google Cloud Run and Pub/Sub (Mở rộng Container Serverless trên Google Cloud Run và Pub/Sub)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Cloud, DevOps & Platform | **Repository:** `vbc-official/dvo-gcp-cloudrun-serverless`
> **VI Summary:** Triển khai container HTTP phi trạng thái và xử lý sự kiện tự co giãn trên Google Cloud Run với tinh chỉnh concurrency, Cloud SQL Auth Proxy, VPC connector và Pub/Sub.

## 1. When to Use / Khi nào kích hoạt
- Running containerized APIs, webhooks, or async Pub/Sub workers without managing Kubernetes nodes.
- Experiencing cold-start latency spikes, Cloud SQL connection exhaustion, or runaway scaling bills.
- Migrating background jobs to Cloud Run Services or Cloud Run Jobs with IAM-authenticated Pub/Sub triggers.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Tune container concurrency (e.g., 40-80 for I/O-bound APIs, 1-4 for CPU-heavy workers) before scaling instance count.
- Set min-instances >= 1 only on latency-critical customer APIs; allow scale-to-zero on internal/async services.
- Use least-privilege dedicated Service Accounts per Cloud Run service and OIDC/IAM authentication for internal service-to-service and Pub/Sub calls.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Service Type** | Public HTTP API, internal VPC microservice, Pub/Sub push consumer, or scheduled Cloud Run Job. |
| **Concurrency & Latency SLA** | Expected requests per second, P99 cold-start budget, and CPU/memory per instance. |
| **Downstream Dependencies** | Cloud SQL, Memorystore/Redis, GCS, or external APIs requiring VPC egress. |
| **IAM & Ingress Policy** | Public unauthenticated vs IAM-authenticated ingress and Invoker service accounts. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Max DB connections formula: max_instances * pool_size_per_instance < Cloud SQL max_connections * 0.8.
- Always set --max-instances as a hard budget circuit breaker against DDoS or retry loops.
- Use Secret Manager volume mounts or env references (--set-secrets) instead of plaintext env vars.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Leaving max-instances uncapped while opening an unauthenticated endpoint, risking unbounded scaling bills.
- [!] Running background goroutines/promises after returning the HTTP response when CPU-always-allocated is disabled (CPU gets throttled to near zero).
- [!] Using the default Compute Engine service account with Editor permissions instead of a dedicated least-privilege SA.

### Verification Checklist
- [ ] Cloud Run service/job configuration with bounded min/max instances and concurrency
- [ ] Dedicated least-privilege Service Account and Secret Manager bindings
- [ ] Direct VPC Egress / Cloud SQL connection pool sizing calculation
- [ ] Pub/Sub subscription with OIDC auth and Dead Letter Topic (if event-driven)
