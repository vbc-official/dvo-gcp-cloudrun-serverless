<#
.SYNOPSIS
PowerShell runner for standalone skill repository dvo-gcp-cloudrun-serverless.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/dvo-gcp-cloudrun-serverless'
)

$ErrorActionPreference = 'Stop'
$SkillId = '135'
$SkillSlug = 'dvo-gcp-cloudrun-serverless'
$RepoUrl = 'https://github.com/vbc-official/dvo-gcp-cloudrun-serverless.git'

$RequiredInputs = @(
    @{ Field = 'Service Type'; Detail = 'Public HTTP API, internal VPC microservice, Pub/Sub push consumer, or scheduled Cloud Run Job.' },
    @{ Field = 'Concurrency & Latency SLA'; Detail = 'Expected requests per second, P99 cold-start budget, and CPU/memory per instance.' },
    @{ Field = 'Downstream Dependencies'; Detail = 'Cloud SQL, Memorystore/Redis, GCS, or external APIs requiring VPC egress.' },
    @{ Field = 'IAM & Ingress Policy'; Detail = 'Public unauthenticated vs IAM-authenticated ingress and Invoker service accounts.' }
)
$Checklist = @(
    'Cloud Run service/job configuration with bounded min/max instances and concurrency',
    'Dedicated least-privilege Service Account and Secret Manager bindings',
    'Direct VPC Egress / Cloud SQL connection pool sizing calculation',
    'Pub/Sub subscription with OIDC auth and Dead Letter Topic (if event-driven)'
)

$WorkflowSteps = @(
    @{ Step = 'Optimize Container Image and Startup'; Actions = @('Ensure the container listens on $PORT, starts within a few seconds, and enables CPU boost (--cpu-boost) for faster cold starts.', 'Configure startup and liveness probes in the Cloud Run service YAML.') },
    @{ Step = 'Tune Concurrency, CPU Allocation, and Scaling Bounds'; Actions = @('Set --concurrency, --min-instances, and --max-instances to protect downstream databases from connection storms.', 'Choose request-based billing (CPU throttled outside requests) for bursty APIs or instance-based billing for background threads.') },
    @{ Step = 'Wire VPC Egress and Managed Connections'; Actions = @('Use Direct VPC Egress (preferred over legacy Serverless VPC Access connectors) for private Redis/internal APIs.', 'Connect to Cloud SQL via the built-in Cloud SQL socket/connector with bounded connection pool sizes.') },
    @{ Step = 'Configure Pub/Sub Push or Cloud Run Jobs'; Actions = @('Create a Pub/Sub subscription with OIDC token authentication pointing to the private Cloud Run worker URL.', 'Configure retry backoff and a Dead Letter Topic (DLT) after max delivery attempts.') },
    @{ Step = 'Verify Traffic Splitting and Load Behavior'; Actions = @('Deploy with --no-traffic first, validate the revision URL, then shift traffic gradually (10% -> 100%).', 'Monitor cold-start latency, container instance count, and 5xx/429 rates in Cloud Monitoring.') }
)
$Rules = @(
    'Max DB connections formula: max_instances * pool_size_per_instance < Cloud SQL max_connections * 0.8.',
    'Always set --max-instances as a hard budget circuit breaker against DDoS or retry loops.',
    'Use Secret Manager volume mounts or env references (--set-secrets) instead of plaintext env vars.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Serverless Container Scaling on Google Cloud Run and Pub/Sub'
            Category = 'Cloud, DevOps & Platform'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
