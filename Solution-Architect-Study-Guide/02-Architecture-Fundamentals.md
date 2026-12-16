# 02. Architecture Fundamentals

**Goal of this chapter:** master the vocabulary and the core reasoning tools every architecture discussion uses: quality attributes, trade-off analysis, modularity, coupling, distributed-systems laws and architecture principles.

**Time:** 10 to 12 hours.

---

## 1. Requirements: functional versus non-functional

- **Functional requirements** say *what* the system does: "A broker can bind a policy", "A customer can track an order".
- **Non-functional requirements (NFRs)**, also called **quality attributes** or "-ilities", say *how well* it does it: "Bind completes in under 1 second for 95% of requests", "Available 99.9% during business hours".
- **Constraints** are fixed limits you must accept: budget, deadline, mandated cloud, regulations, team skills, existing systems.

Architecture is driven mostly by quality attributes and constraints. Many designs satisfy the functional requirements; far fewer satisfy them at the right scale, cost, security and reliability.

### Architecturally significant requirements (ASRs)

A requirement is architecturally significant if it has a **big effect on the structure** and is **hard to change later**. Examples: data residency in one country, 10,000 transactions per second, offline mobile support, a 15-minute recovery time objective. Find these first.

---

## 2. Quality attributes

### 2.1 The main attributes

| Attribute | Question it answers | Typical measure |
| --- | --- | --- |
| **Performance** | How fast? | Latency p50/p95/p99, throughput (requests per second) |
| **Scalability** | Can it grow? | Max users or load with acceptable latency; cost per extra unit of load |
| **Availability** | Is it up? | Percentage uptime (99.9% = about 43 minutes down per month) |
| **Reliability** | Does it behave correctly over time? | Error rate, mean time between failures |
| **Resilience** | Does it survive failures? | Recovery from component loss without user impact |
| **Recoverability** | How fast and with how little loss can it be restored? | RTO (time to recover), RPO (data loss window) |
| **Security** | Is it protected? | Controls met (for example OWASP ASVS level), vulnerabilities, audit findings |
| **Maintainability** | How easy is it to change? | Lead time for changes, change failure rate, code health metrics |
| **Testability** | Can we verify it quickly? | Test coverage of critical logic, test suite run time |
| **Deployability** | How easy and safe is it to release? | Deployment frequency, rollback time |
| **Observability** | Can we understand it in production? | Time to detect and diagnose incidents |
| **Usability** | Can people use it efficiently? | Task completion time, error rate, accessibility level (WCAG) |
| **Interoperability** | Can it work with other systems? | Supported standards and protocols |
| **Portability** | Can it move platforms? | Effort to change cloud or database |
| **Cost efficiency** | Is it affordable to build and run? | Total cost of ownership, cost per transaction |
| **Compliance** | Does it meet laws and standards? | Audit results (GDPR, PCI DSS, HIPAA, local regulators) |
| **Sustainability** | What is its environmental footprint? | Energy or carbon per transaction |

### 2.2 Writing measurable quality attribute scenarios

Vague NFRs ("the system must be fast") are useless. Use the **six-part scenario** from the SEI:

| Part | Example |
| --- | --- |
| Source | 1,000 concurrent brokers |
| Stimulus | submit a policy bind request |
| Artifact | Policy API |
| Environment | normal operation at month-end peak |
| Response | the policy is bound and documents are queued |
| Response measure | p95 latency under 1 second, error rate under 0.1% |

**Example scenarios:**

- *Availability:* "If one Availability Zone fails during business hours, the platform continues serving requests with no more than 1 minute of errors."
- *Security:* "An unauthenticated user attempting to read another tenant's record is denied 100% of the time and the attempt is logged within 1 minute."
- *Modifiability:* "Adding a new payment provider takes one developer under 2 weeks without changing other modules."

### 2.3 Attributes conflict

| Improving... | Often hurts... | Why |
| --- | --- | --- |
| Security | Usability, performance | More checks, more friction |
| Availability | Consistency, cost | Redundancy, replication delays |
| Performance | Maintainability, cost | Caching, denormalisation, special code paths |
| Scalability | Simplicity | Distribution adds moving parts |
| Portability | Time to market | Avoiding managed services means building more yourself |

The architect's job is to **rank** attributes with the business. You cannot maximise all of them. Ask: "If we can only have two of these at excellent level, which two?"

---

## 3. Trade-off analysis methods

### 3.1 Options analysis

For every significant decision:

1. State the problem and the decision drivers (ranked quality attributes and constraints).
2. List at least three options, including "do nothing" or "keep current" where relevant.
3. Score each option against each driver.
4. Pick one, record why, and record what you are giving up.

| Driver (weight) | Option A: PostgreSQL | Option B: DynamoDB | Option C: MongoDB |
| --- | --- | --- | --- |
| Transactional consistency (5) | 5 | 3 | 4 |
| Team skills (4) | 5 | 2 | 3 |
| Scaling to 50k writes/s (3) | 3 | 5 | 4 |
| Operational effort (3) | 4 (managed) | 5 | 4 (Atlas) |
| Cost at expected load (2) | 4 | 4 | 3 |
| **Weighted total** | **75** | **63** | **63** |

Scores are judgement, so show them to stakeholders and let them challenge the weights.

### 3.2 ATAM (Architecture Trade-off Analysis Method)

A structured review from the SEI for important systems:

1. Present business drivers and architecture.
2. Build a **utility tree**: quality attributes broken down into concrete scenarios, each rated for business importance and technical difficulty (High/Medium/Low).
3. Analyse how the architecture handles the high-high scenarios.
4. Identify **sensitivity points** (a decision that strongly affects one attribute), **trade-off points** (affects several attributes in opposite directions) and **risks**.

A lightweight ATAM in a half-day workshop is one of the most valuable things a new architect can run.

### 3.3 Architecture fitness functions

From *Building Evolutionary Architectures*: an **automated check that a quality attribute still holds**. Examples:

- An architecture test that fails the build if module A references module B's internals.
- A load test in CI that fails if p95 latency exceeds 300 ms.
- A policy-as-code rule that fails if any storage bucket is public.
- A dependency scan that fails on critical vulnerabilities.

Fitness functions turn architecture decisions into guarantees instead of hopes.

---

## 4. Modularity, coupling and cohesion

### 4.1 Cohesion: things that change together belong together

| Type (best to worst) | Meaning |
| --- | --- |
| Functional | Everything in the module contributes to one well-defined task |
| Sequential | Output of one part is input of the next |
| Communicational | Parts operate on the same data |
| Procedural / temporal | Grouped because they run in the same order or at the same time |
| Logical | Grouped by category ("all utilities") |
| Coincidental | No real relationship |

### 4.2 Coupling: how much a change in one place forces changes elsewhere

| Kind | Example | Risk |
| --- | --- | --- |
| Content / internal | Module reads another's private tables | Very high |
| Shared database | Two services write the same tables | High |
| Synchronous runtime | Service A cannot work if B is down | Medium to high |
| Contract (API) | A depends on B's published API | Low, if versioned |
| Event / asynchronous | A reacts to B's events | Lowest runtime coupling, but semantic coupling remains |

**Connascence** (Meilir Page-Jones) is a finer vocabulary for coupling: connascence of name, type, meaning, position, algorithm (static) and of execution order, timing, value, identity (dynamic). Rule: keep strong connascence inside a module and only weak connascence across modules.

### 4.3 Information hiding and stable interfaces

A module should expose **what** it does and hide **how**. Depend on abstractions that change less often than the implementations behind them (the Stable Dependencies Principle).

### 4.4 Architecture quantum

Richards and Ford define an **architecture quantum** as an independently deployable unit with high functional cohesion and synchronous coupling inside it. A system with one shared database is one quantum, however many services it has. The number of quanta tells you how many sets of quality attributes you can tune separately.

---

## 5. Design principles every architect uses

| Principle | Meaning in architecture |
| --- | --- |
| **Separation of concerns** | Different responsibilities in different components (UI, business rules, data access, integration) |
| **Single responsibility** | A component has one reason to change |
| **Dependency inversion** | High-level policy does not depend on low-level details; both depend on abstractions |
| **Open/closed** | Extend behaviour by adding code (plugins, adapters), not editing stable code |
| **KISS** | Choose the simplest design that meets requirements |
| **YAGNI** | Do not build for imagined future requirements |
| **DRY, carefully** | Avoid duplicating *knowledge*; duplicating code across bounded contexts is often fine |
| **Principle of least privilege** | Every component gets only the access it needs |
| **Fail fast, fail safe** | Detect errors early and default to a safe state |
| **Design for failure** | Assume every network call and dependency can fail |
| **Idempotency** | Repeating an operation has the same effect as doing it once |
| **Loose coupling, high cohesion** | See section 4 |
| **Conway's law** | Systems mirror the communication structure of the organisation that builds them |
| **Postel's law (with care)** | Be strict in what you send; be tolerant in what you accept, but validate everything |

### Conway's law and the inverse Conway manoeuvre

*"Organisations which design systems are constrained to produce designs which are copies of the communication structures of these organisations."* If three teams build a compiler, you get a three-pass compiler. The **inverse Conway manoeuvre** shapes teams to match the architecture you want (see *Team Topologies*, [chapter 15](15-Leadership-Strategy-and-Business.md)).

---

## 6. Distributed systems fundamentals

### 6.1 The eight fallacies of distributed computing

Developers new to distribution assume:

1. The network is reliable.
2. Latency is zero.
3. Bandwidth is infinite.
4. The network is secure.
5. Topology does not change.
6. There is one administrator.
7. Transport cost is zero.
8. The network is homogeneous.

Every one is false. Each remote call needs timeouts, retries with backoff, idempotency, security and monitoring.

### 6.2 CAP theorem

In the presence of a **network partition (P)**, a distributed data store must choose between **consistency (C)** (every read sees the latest write) and **availability (A)** (every request gets a non-error response).

- **CP** systems refuse some requests during a partition to stay consistent (for example etcd, ZooKeeper, a single-leader relational database with synchronous replicas).
- **AP** systems keep answering but may return stale data (for example Cassandra, DynamoDB with eventually consistent reads).

CAP only describes behaviour **during a partition**, which is why PACELC is more useful.

### 6.3 PACELC

*If there is a Partition, choose Availability or Consistency; Else (normal operation) choose Latency or Consistency.*

| System | Partition | Normal operation |
| --- | --- | --- |
| DynamoDB, Cassandra (default) | PA | EL (low latency, eventual consistency) |
| Google Spanner, CockroachDB | PC | EC (consistent, higher latency) |
| MongoDB (default majority writes) | PC | EC-leaning, tunable |
| PostgreSQL with async replicas | PC on primary | EL for replica reads |

### 6.4 Consistency models (strong to weak)

| Model | Guarantee | Example use |
| --- | --- | --- |
| Linearizable (strong) | Reads always see the latest committed write | Bank balance, inventory reservation |
| Sequential | All see operations in the same order | Distributed locks |
| Causal | Causally related writes are seen in order | Comment threads, chat |
| Read-your-writes | A user sees their own updates | Profile updates |
| Monotonic reads | A user never sees older data after newer | Feeds |
| Eventual | Replicas converge if writes stop | Product catalog, view counts |

### 6.5 Time, ordering and consensus

- Physical clocks drift; do not rely on wall-clock time to order events across machines.
- **Logical clocks** (Lamport timestamps, vector clocks) order events by causality.
- **Consensus algorithms** (Raft, Paxos) let a cluster agree on one value or leader despite failures. You rarely implement them, but they sit inside etcd, Kafka KRaft, CockroachDB, Consul.

### 6.6 Delivery guarantees

| Guarantee | Meaning | How achieved |
| --- | --- | --- |
| At most once | May lose messages, never duplicates | Fire and forget |
| At least once | Never loses, may duplicate | Retries plus acknowledgements |
| Exactly once (effectively) | Each message's effect applied once | At-least-once delivery **plus** idempotent consumers or transactional processing |

True end-to-end exactly-once across systems does not exist; design idempotent consumers.

---

## 7. Architecture principles for an organisation

Principles guide many decisions consistently. Good principles have a **statement**, a **rationale** and **implications**.

**Example:**

- **Statement:** Managed services first.
- **Rationale:** Our small platform team cannot run databases and queues at the reliability the business needs.
- **Implications:** Use managed databases and messaging unless a documented requirement rules them out; self-hosting needs an ADR and an operations owner.

Other common principles: API first, secure by default, data is an asset with an owner, buy before build for non-differentiating capabilities, automate everything, design for observability, cloud-agnostic only where it pays back.

---

## 8. Technical debt and architecture erosion

- **Technical debt** is the future cost of choosing an easier solution now. Deliberate, recorded debt can be smart; accidental, unrecorded debt is dangerous.
- **Architecture erosion** is the gap growing between the intended architecture and the code. Fight it with fitness functions, design reviews, ADRs and refactoring budget (for example 15 to 20% of each sprint).

Martin Fowler's **technical debt quadrant**: reckless or prudent, deliberate or inadvertent. "We must ship now and deal with consequences" (prudent, deliberate) is acceptable if recorded; "What's layering?" (reckless, inadvertent) is not.

---

## 9. Exercises

1. Write six measurable quality attribute scenarios for a food delivery app, one each for performance, availability, scalability, security, modifiability and cost.
2. Build a utility tree for a system you know. Rate each scenario H/M/L for importance and difficulty. Which three are architecture drivers?
3. For an online exam platform, decide CP or AP for: question bank, submitted answers, live leaderboard, user profile. Justify each.
4. Find one example of shared-database coupling in a system you know. Propose how to remove it.
5. Write three architecture principles for your organisation in statement, rationale, implications format.

## 10. Self-check questions

1. Why are vague NFRs dangerous? Rewrite "the system must be scalable" as a scenario.
2. Explain the difference between CAP and PACELC.
3. What is an architecture quantum, and why does a shared database matter?
4. Name four of the eight fallacies of distributed computing and the design response to each.
5. What is a fitness function? Give three examples.
6. How does Conway's law affect a microservices migration?

## 11. Further reading

- *Fundamentals of Software Architecture* (Richards, Ford), chapters 3 to 6
- *Software Architecture in Practice* (Bass, Clements, Kazman), on quality attributes and ATAM
- *Building Evolutionary Architectures* (Ford, Parsons, Kua, Sadalage)
- *Designing Data-Intensive Applications* (Martin Kleppmann), chapters 5, 8 and 9
