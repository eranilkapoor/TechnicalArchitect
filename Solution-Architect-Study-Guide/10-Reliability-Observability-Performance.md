# 10. Reliability, Observability and Performance

**Goal of this chapter:** set measurable reliability targets, design for failure, plan disaster recovery, instrument systems so problems are found fast, and engineer performance and capacity.

**Time:** 14 to 16 hours.

---

## 1. Reliability vocabulary

| Term | Meaning |
| --- | --- |
| **SLI** (service level indicator) | A measured metric of user experience: share of requests that succeed, share served under 300 ms |
| **SLO** (service level objective) | Target for an SLI over a window: 99.9% of requests succeed over 30 days |
| **SLA** (service level agreement) | Contract with consequences (credits) if missed; always looser than the SLO |
| **Error budget** | 100% minus SLO: the amount of unreliability you may spend (on releases, experiments) |
| **MTTD / MTTR** | Mean time to detect / to recover (restore service) |
| **MTBF** | Mean time between failures |
| **RTO** | Recovery time objective: maximum acceptable downtime after a disaster |
| **RPO** | Recovery point objective: maximum acceptable data loss window |

### 1.1 Availability numbers

| Availability | Downtime per year | Per 30 days |
| --- | --- | --- |
| 99% | 3.65 days | 7.2 hours |
| 99.9% | 8.76 hours | 43.2 minutes |
| 99.95% | 4.38 hours | 21.6 minutes |
| 99.99% | 52.6 minutes | 4.3 minutes |
| 99.999% | 5.26 minutes | 26 seconds |

### 1.2 Composite availability

- **Components in series** (all must work): multiply. Three services at 99.9% each → 0.999³ ≈ 99.7%.
- **Redundant components in parallel** (any one is enough): 1 − (1 − A)ⁿ. Two independent instances at 99% → 1 − 0.01² = 99.99%.

This is why long synchronous call chains destroy availability and why redundancy across failure domains matters.

### 1.3 Writing good SLOs

1. Pick user-facing journeys (login, search, checkout).
2. Choose SLIs: availability (good requests / valid requests), latency (requests faster than threshold / valid requests), freshness, correctness.
3. Set targets from user needs and current performance, not from "five nines" ambition.
4. Define the error budget policy: what happens when the budget is spent (freeze features, focus on reliability).
5. Alert on **burn rate** (how fast the budget is being consumed), not on every error.

---

## 2. Designing for failure

### 2.1 Failure domains

Process → host → AZ → region → provider → dependency (third-party API) → human (bad deploy, bad config). For each critical component ask: **what happens when this fails, and how do we know?**

### 2.2 Resilience patterns in depth

| Pattern | Design details |
| --- | --- |
| **Timeouts** | Every network call has one, shorter than the caller's own timeout; propagate deadlines |
| **Retries** | Only for transient, idempotent operations; exponential backoff with jitter; retry budgets to avoid retry storms; never retry at every layer |
| **Circuit breaker** | Closed → open after failure threshold → half-open probes → closed. Fail fast while a dependency is down |
| **Bulkhead** | Separate pools or cells per dependency or tenant so one cannot exhaust shared resources |
| **Fallback** | Cached data, defaults, reduced features ("recommendations unavailable") |
| **Load shedding** | Reject or deprioritise low-value requests under overload; keep critical paths alive |
| **Back-pressure** | Bounded queues; slow producers when consumers fall behind |
| **Idempotency** | Safe retries and duplicate messages |
| **Graceful degradation** | Read-only mode, queue writes, static pages |
| **Static stability** | System keeps working in its current state if the control plane is unavailable (pre-provisioned capacity) |
| **Shuffle sharding** | Assign each customer to a random subset of workers so one bad customer affects few others |
| **Health checks** | Liveness (restart me) versus readiness (send me traffic); do not let a shared dependency failure mark every instance unhealthy |

Worked examples, settings and common mistakes: [circuit breaker deep dive](deep-dives/Circuit-Breaker-Pattern.md).

Libraries: Polly / Microsoft.Extensions.Resilience (.NET), Resilience4j (Java), service mesh policies (Istio, Linkerd), cloud SDK retry settings.

### 2.3 Deployment safety

Most outages are caused by **changes**. Reduce risk with: small changes, automated tests, canary and blue/green releases, feature flags, automated rollback on alarms, progressive regional rollout, and change freezes around critical business periods.

### 2.4 Chaos engineering

Run controlled experiments that inject failure to prove resilience:

1. Define steady state (SLIs).
2. Hypothesise it will hold when X fails.
3. Inject the failure in a limited scope (kill instances, add latency, block a dependency, fail an AZ).
4. Observe; fix weaknesses; expand scope.

Tools: AWS Fault Injection Service, Azure Chaos Studio, Gremlin, LitmusChaos, Chaos Mesh. Start in non-production; game days with the team build muscle memory.

---

## 3. Disaster recovery and business continuity

| Element | Content |
| --- | --- |
| Business impact analysis | Which processes matter most, cost of downtime per hour, regulatory impacts |
| Tiering | Assign each system a tier with RTO/RPO (Tier 1: RTO 1h, RPO 5 min; Tier 3: RTO 72h, RPO 24h) |
| Strategy per tier | Backup/restore, pilot light, warm standby, active/active ([chapter 08](08-Cloud-Architecture.md#81-disaster-recovery-strategies)) |
| Backups | 3-2-1 rule (3 copies, 2 media, 1 off-site), immutable and in a separate account, encrypted, tested |
| Runbooks | Step-by-step, owners, decision points, communication plan |
| Testing | Restore tests quarterly, failover drills yearly; record measured RTO/RPO |
| Dependencies | DR for identity, DNS, secrets, CI/CD, third parties; a DR plan that depends on the failed region's services is not a plan |

**Ransomware resilience:** immutable backups (Object Lock, vault lock), separate credentials for backup administration, clean-room recovery environment, tested restoration of identity systems.

---

## 4. Observability

### 4.1 Monitoring versus observability

- **Monitoring** answers known questions: "Is CPU above 80%?"
- **Observability** lets you answer **new** questions about system behaviour from its outputs, without shipping new code.

### 4.2 The signals

| Signal | Content | Tools (examples) |
| --- | --- | --- |
| **Logs** | Structured events (JSON) with context | CloudWatch Logs, Azure Monitor Logs, Cloud Logging, Elastic, Loki, Splunk, Datadog |
| **Metrics** | Numeric time series | Prometheus, CloudWatch, Azure Monitor, Datadog |
| **Traces** | Request path across services with timing | X-Ray, Application Insights, Cloud Trace, Jaeger, Tempo, Honeycomb |
| **Profiles** | Continuous CPU/memory profiling | Pyroscope, Datadog Profiler, Parca |
| **Events** | Deploys, config changes, incidents | Overlay on dashboards to correlate |
| **Real user monitoring (RUM)** | Front-end performance and errors from real browsers | CloudWatch RUM, Application Insights, Datadog RUM, Sentry |

### 4.3 OpenTelemetry

**OpenTelemetry (OTel)** is the CNCF standard for generating and exporting traces, metrics and logs. Instrument once with OTel SDKs and the OTel Collector; send to any backend. It is the default choice in 2026 and avoids vendor lock-in for instrumentation.

### 4.4 What to measure

- **RED** for services: **R**ate, **E**rrors, **D**uration.
- **USE** for resources: **U**tilisation, **S**aturation, **E**rrors.
- **Golden signals** (Google SRE): latency, traffic, errors, saturation.
- **Business metrics:** orders per minute, payments failed, sign-ups. Often the fastest way to detect real problems.

### 4.5 Logging practices

- Structured logs with correlation/trace IDs, user/tenant IDs, service, version, environment.
- No secrets or personal data; mask sensitive fields.
- Log levels used consistently; sample verbose logs.
- Retention per regulation; archive to cheaper storage.

### 4.6 Alerting

- Alert on **symptoms users feel** (SLO burn rate, error spikes, latency), not on every cause.
- Every alert must be **actionable** and link to a runbook.
- Route by severity: page for user-impacting, ticket for slow-burning.
- Review noisy alerts monthly; alert fatigue causes missed incidents.

### 4.7 Incident management

Roles: incident commander, communications lead, subject matter experts. Practices: severity levels, status page, timeline, **blameless post-incident reviews** with action items, tracking MTTD and MTTR. Tools: PagerDuty, Opsgenie, incident.io, AWS Incident Manager, FireHydrant.

---

## 5. Performance engineering

### 5.1 Latency thinking

- Measure **percentiles** (p50, p95, p99), not averages. The p99 is what your heaviest users feel.
- **Tail latency amplifies:** a page that calls 20 services is slowed by the slowest one; hedged requests and timeouts help.
- **Little's law:** concurrency = throughput × latency. At 1,000 requests/s and 200 ms latency you need capacity for 200 concurrent requests.
- **Amdahl's law:** speed-up is limited by the part that cannot be parallelised.

### 5.2 Where time goes (typical web request)

DNS and TLS setup → network to edge → edge to origin → load balancer → application code → database queries → external calls → serialisation → network back → browser rendering. Profile before optimising; the bottleneck is rarely where you guess.

### 5.3 Optimisation techniques

| Layer | Techniques |
| --- | --- |
| Front end | CDN, compression (Brotli), HTTP/2 and HTTP/3, code splitting, lazy loading, image optimisation (AVIF/WebP), Core Web Vitals (LCP, INP, CLS) |
| API | Pagination, field selection, async I/O, connection reuse, response compression, caching headers |
| Application | Efficient algorithms, avoid N+1 queries, batch calls, object pooling, reduce allocations, async processing for slow work |
| Database | Indexes, query plans, connection pooling, read replicas, partitioning, materialised views, avoiding chatty ORMs |
| Infrastructure | Right instance types, autoscaling policies, placement (same AZ for chatty components), ARM processors |

### 5.4 Performance testing

| Test | Purpose |
| --- | --- |
| Load test | Behaviour at expected peak |
| Stress test | Find the breaking point |
| Spike test | Sudden bursts (flash sales) |
| Soak / endurance test | Memory leaks and degradation over hours |
| Scalability test | Does adding capacity add throughput linearly? |

Tools: k6, Gatling, JMeter, Locust, NBomber, Azure Load Testing, Distributed Load Testing on AWS. Run against production-like data volumes; include think time and realistic user mixes; automate in CI with thresholds.

### 5.5 Capacity planning

1. Measure current demand and resource use per unit of demand (CPU per 100 requests/s).
2. Forecast demand (growth, seasonality, marketing events).
3. Plan headroom (for example 30 to 50% above forecast peak, plus loss of one AZ).
4. Validate with load tests.
5. Revisit quarterly, and before known peaks.

---

## 6. Site Reliability Engineering practices

| Practice | Description |
| --- | --- |
| Error budgets | Balance feature velocity against reliability with data |
| Toil reduction | Automate repetitive manual operational work; cap toil at about 50% of SRE time |
| Production readiness reviews | Checklist before launch: SLOs, dashboards, alerts, runbooks, capacity, DR, on-call |
| On-call health | Sustainable rotations, compensation, follow-up on pages |
| Postmortems | Blameless, shared widely, actions tracked |

---

## 7. Exercises

1. Define SLIs and SLOs for a payment API and an internal reporting service. Explain why their targets differ.
2. Calculate the availability of: a web tier (2 instances at 99.5%, either sufficient) calling an API (99.9%) calling a database (99.95%).
3. Design the resilience strategy (timeouts, retries, circuit breakers, fallbacks) for a checkout that calls pricing, inventory, payment and shipping services.
4. Write a DR runbook outline for a Tier 1 system with RTO 1 hour, RPO 5 minutes.
5. Design an observability plan for a microservices system: what to log, which metrics, trace sampling, dashboards, five alerts with runbooks.
6. Plan a load test for Black Friday: workload model, targets, environment, pass/fail criteria.

## 8. Self-check questions

1. What is the difference between SLI, SLO and SLA?
2. Why is alerting on SLO burn rate better than alerting on CPU?
3. Explain why retries without backoff and jitter can cause an outage.
4. What is static stability?
5. What are RED and USE?
6. Why do percentiles matter more than averages?

## 9. Further reading

- *Site Reliability Engineering* and *The Site Reliability Workbook* (Google, free online)
- *Release It!*, 2nd edition (Michael Nygard)
- *Observability Engineering* (Charity Majors, Liz Fong-Jones, George Miranda)
- *Implementing Service Level Objectives* (Alex Hidalgo)
- *Systems Performance*, 2nd edition (Brendan Gregg)
- AWS Builders' Library: "Timeouts, retries and backoff with jitter", "Static stability using Availability Zones"
