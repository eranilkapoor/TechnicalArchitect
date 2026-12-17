# 11. DevOps and Platform Engineering

**Goal of this chapter:** design delivery pipelines, infrastructure as code, container platforms, release strategies and internal developer platforms that let teams ship safely and often.

**Time:** 12 to 14 hours.

---

## 1. Why architects care about delivery

An architecture that cannot be built, tested, deployed and changed quickly will erode. **Deployability and testability are quality attributes.** The four **DORA metrics** (from *Accelerate* and the yearly State of DevOps reports) measure delivery performance:

| Metric | Elite performance (indicative) |
| --- | --- |
| Deployment frequency | On demand, many times a day |
| Lead time for changes | Less than a day |
| Change failure rate | Around 5% or lower |
| Failed deployment recovery time | Less than an hour |

DORA research also tracks **rework rate** and shows that architecture matters: **loosely coupled architectures** (teams can test and deploy independently) predict high performance.

---

## 2. Source control and branching

| Strategy | Description | Use |
| --- | --- | --- |
| **Trunk-based development** | Short-lived branches (hours to a couple of days), merged to main often, feature flags for unfinished work | Recommended default; supports continuous delivery |
| GitHub flow | Feature branches + pull requests to main, deploy from main | Simple teams |
| GitFlow | Long-lived develop, release and hotfix branches | Versioned products with formal releases; slows delivery |

**Monorepo versus polyrepo:** monorepos simplify cross-cutting changes and shared tooling (needs good build tools: Nx, Turborepo, Bazel, .NET solution filters); polyrepos give clear ownership and independent pipelines. Either works; consistency matters more.

---

## 3. CI/CD pipeline design

### 3.1 Stages

```mermaid
flowchart LR
    C["Commit / PR"] --> B["Build once<br/>versioned artifact"]
    B --> T["Fast tests<br/>unit, lint, architecture"]
    T --> S["Security<br/>SAST, SCA, secrets, IaC scan"]
    S --> I["Integration tests<br/>Testcontainers, contract tests"]
    I --> P["Publish<br/>SBOM, sign, push to registry"]
    P --> D1["Deploy to test<br/>E2E, DAST, performance"]
    D1 --> D2["Deploy to staging<br/>prod-like"]
    D2 --> G{"Approval / automated gates"}
    G --> PR["Progressive production rollout<br/>canary → full, region by region"]
    PR --> M["Monitor and auto-rollback"]
```

### 3.2 Principles

- **Build once, deploy many:** the same artifact moves through all environments; only configuration changes.
- **Fast feedback:** pull request checks under 10 minutes; push slow tests later in the pipeline.
- **Everything as code:** pipelines, infrastructure, policies, dashboards.
- **No long-lived credentials:** OIDC federation from CI to cloud.
- **Quality gates** that block on failure: tests, coverage of critical code, vulnerability thresholds, SLO checks after deploy. (Hands-on: [SonarQube deep dive](deep-dives/SonarQube.md).)
- **Ephemeral environments** per pull request for reviewing changes in isolation.

### 3.3 Tools

GitHub Actions, GitLab CI, Azure Pipelines, Jenkins, CircleCI, Buildkite, AWS CodePipeline/CodeBuild, Google Cloud Build; GitOps deployment with Argo CD or Flux.

---

## 4. Infrastructure as code (IaC)

| Tool | Style | Notes |
| --- | --- | --- |
| Terraform / OpenTofu | Declarative HCL, multi-cloud | Most common; OpenTofu is the open-source fork |
| AWS CloudFormation / CDK | Declarative / imperative code | AWS-native; CDK in TypeScript, Python, C#, Java |
| Azure Bicep | Declarative | Azure-native, cleaner than ARM JSON |
| Pulumi | General-purpose languages | Multi-cloud, real programming languages |
| Crossplane | Kubernetes-native control plane | Platform teams offering cloud resources as Kubernetes APIs |
| Ansible, Chef, Puppet | Configuration management | Mostly for VMs and legacy servers |

### Practices

- **Modules** for reusable building blocks (network, database, service); versioned.
- **Remote state** with locking and encryption; separate state per environment and component.
- **Plan in pull requests,** apply from the pipeline only.
- **Policy as code** to block insecure or non-compliant changes (OPA/Conftest, Sentinel, Checkov, Azure Policy, AWS Config rules).
- **Drift detection** to find manual changes.
- **Cost estimation** in pull requests (Infracost).

---

## 5. Containers and Kubernetes

### 5.1 Container practices

- Small, minimal base images; non-root user; read-only filesystem where possible.
- One process per container; configuration from environment or mounted files; logs to stdout.
- Image tags immutable (use digests); scan and sign images.
- Health endpoints for liveness and readiness.

### 5.2 Kubernetes essentials for architects

| Concept | Purpose |
| --- | --- |
| Pod, Deployment, ReplicaSet | Run and scale stateless workloads |
| StatefulSet | Stable identity and storage (prefer managed databases instead) |
| Service, Ingress, Gateway API | Networking and routing (Gateway API is the modern successor to Ingress) |
| ConfigMap, Secret (+ External Secrets Operator) | Configuration and secrets |
| HPA, VPA, KEDA | Autoscaling on CPU, memory or events (queue length) |
| Cluster autoscaling (Karpenter, cluster autoscaler) | Add and remove nodes |
| Namespaces, RBAC, network policies, Pod Security Standards | Multi-tenancy and security |
| Operators | Automate complex application lifecycle |
| Helm, Kustomize | Packaging and configuration |
| Service mesh (Istio, Linkerd, Cilium) | mTLS, traffic management, telemetry |

### 5.3 Do you need Kubernetes?

| Choose Kubernetes when | Choose simpler serverless containers when |
| --- | --- |
| Many teams and services needing a shared platform | A few services, small team |
| Need portability across clouds or on-premises | Happy with one cloud's managed service |
| Need its ecosystem (operators, service mesh, GitOps) | Want minimal operations |
| Have or will hire platform engineers | No dedicated platform team |

Managed modes (GKE Autopilot, EKS Auto Mode, AKS Automatic) reduce the operational burden but do not remove the learning curve.

---

## 6. Release strategies

| Strategy | How | Rollback | Use |
| --- | --- | --- | --- |
| Recreate | Stop old, start new | Redeploy old | Non-production, tolerable downtime |
| Rolling | Replace instances gradually | Roll forward/back gradually | Default for stateless services |
| **Blue/green** | Full new environment; switch traffic | Switch back instantly | Critical services, database-compatible changes |
| **Canary** | Small % of traffic to new version, watch metrics, increase | Route back | Most production changes at scale |
| **Feature flags** | Deploy code dark, enable per user/segment | Turn flag off | Decouple deploy from release; experiments |
| Shadow / dark launch | Copy traffic to new version without serving responses | No user impact | Validate performance or correctness |
| A/B testing | Different variants to segments for business metrics | Stop experiment | Product experiments |

**Database changes** need the **expand and contract** (parallel change) pattern so old and new code both work:

1. Expand: add new column/table (backward compatible).
2. Deploy code writing to both, reading old.
3. Backfill data.
4. Switch reads to new.
5. Contract: remove old column after all code is updated.

Feature flag tools: LaunchDarkly, Unleash, Flagsmith, OpenFeature (standard SDK API), AWS AppConfig, Azure App Configuration.

---

## 7. GitOps

The desired state of environments lives in Git; an agent in the cluster (Argo CD, Flux) continuously reconciles the actual state to match. Benefits: audit trail, easy rollback (git revert), drift correction, pull-based security (CI does not need cluster credentials).

---

## 8. Platform engineering and internal developer platforms

### 8.1 What and why

A **platform team** builds an **internal developer platform (IDP)**: self-service tools and "golden paths" so stream-aligned teams can create, deploy and run services without deep infrastructure knowledge. It reduces cognitive load and standardises security and operations.

### 8.2 Typical capabilities

| Capability | Examples |
| --- | --- |
| Service catalog and portal | Backstage, Port, Cortex |
| Templates / scaffolding | New service with pipeline, IaC, observability and security pre-wired |
| Environments on demand | Preview environments per pull request |
| Paved CI/CD | Shared, versioned pipeline templates |
| Infrastructure self-service | Request a database or queue through a portal or Crossplane claim |
| Observability by default | Dashboards and alerts created with the service |
| Security by default | Scanning, secrets, identity, policies built in |
| Scorecards | Track services against standards (owner, on-call, SLOs, dependency freshness) |

### 8.3 Platform as a product

Treat developers as customers: user research, roadmap, documentation, adoption metrics, and a thin "minimum viable platform" first. A platform nobody wants to use is a failure regardless of its technology.

---

## 9. Environments and configuration

- Keep environments as similar as possible (dev/prod parity), differing in size and data, not in architecture.
- Store configuration outside the artifact; secrets in a secrets manager.
- Use masked or synthetic data outside production.
- Name and tag everything consistently.

---

## 10. Testing strategy (architect's view)

| Level | Purpose | Notes |
| --- | --- | --- |
| Unit | Business rules, fast | Most tests here, especially for domain logic |
| Component / integration | Code with real dependencies (database, queue) | Testcontainers |
| Contract | API and event compatibility between services | Pact, schema registry compatibility checks |
| End-to-end | Critical user journeys only | Playwright, Cypress; keep few and stable |
| Non-functional | Performance, security, accessibility, resilience | k6, ZAP, axe, chaos experiments |
| Testing in production | Synthetic monitoring, canaries, feature flags | Validate real behaviour safely |

Shapes: the **test pyramid** (many unit, fewer integration, very few E2E) and the **testing trophy** (more integration tests for UI-heavy apps). Avoid the **ice-cream cone** (mostly manual and E2E tests).

---

## 11. Exercises

1. Design a CI/CD pipeline for a microservice: stages, tools, gates, time budget, deployment strategy.
2. Plan an expand-and-contract migration to split a `name` column into `first_name` and `last_name` with zero downtime.
3. Structure a Terraform repository for 3 environments and 10 services. Where does state live? How do teams contribute?
4. Decide Kubernetes or serverless containers for three organisations: a 6-person startup, a bank with 40 teams, an ISV that must deploy on customer premises.
5. Write a one-page charter for a platform team: customers, mission, first three golden paths, success metrics.

## 12. Self-check questions

1. What are the DORA metrics?
2. Why does trunk-based development support continuous delivery?
3. Compare blue/green and canary deployments.
4. What is GitOps and what are its benefits?
5. What does "platform as a product" mean?
6. How does policy as code fit into an IaC workflow?

## 13. Further reading

- *Accelerate* (Nicole Forsgren, Jez Humble, Gene Kim) and the yearly DORA State of DevOps reports
- *Continuous Delivery* (Jez Humble, David Farley) and *Modern Software Engineering* (Farley)
- *The DevOps Handbook*, 2nd edition
- *Team Topologies* (Matthew Skelton, Manuel Pais)
- *Kubernetes Up and Running*, 3rd edition
- *Terraform: Up and Running*, 3rd edition (Yevgeniy Brikman)
- CNCF Platforms White Paper and Platform Engineering Maturity Model
