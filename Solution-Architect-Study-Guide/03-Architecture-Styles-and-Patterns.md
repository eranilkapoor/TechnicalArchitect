# 03. Architecture Styles and Patterns

**Goal of this chapter:** know the major architecture styles, when each fits, what each costs, and the patterns you will use inside them.

**Time:** 14 to 16 hours.

---

## 1. Styles versus patterns

- An **architecture style** is the overall shape of a system: how it is split into deployable parts and how they communicate (monolith, microservices, event-driven).
- An **architecture pattern** solves a recurring problem inside a style (CQRS, saga, circuit breaker, outbox).
- A **design pattern** solves a recurring problem in code (strategy, adapter, factory).

Most real systems are **hybrids**: a modular monolith with an event-driven integration layer and a few serverless functions is common.

---

## 2. Monolithic styles

### 2.1 Layered (n-tier) architecture

```mermaid
flowchart TB
    P["Presentation layer<br/>UI, controllers"] --> B["Business layer<br/>services, rules"] --> D["Data access layer<br/>repositories"] --> DB[("Database")]
```

- **Good for:** small to medium applications, teams new to architecture, CRUD-heavy systems.
- **Risks:** "sinkhole" layers that just pass calls through; business logic leaking into UI or SQL; one big database becomes the integration point.
- **Rule:** layers can be **closed** (each layer calls only the one below) or **open** (can be skipped). Prefer closed for business logic.

### 2.2 Hexagonal (ports and adapters), Onion and Clean Architecture

All three put the **domain model at the centre** and make frameworks, databases and UIs plug-in details.

```mermaid
flowchart LR
    subgraph Core["Application core"]
        D["Domain model<br/>entities, value objects, rules"]
        A["Application services<br/>use cases"]
        P1["Inbound ports<br/>interfaces called by adapters"]
        P2["Outbound ports<br/>interfaces the core needs"]
    end
    UI["REST controller,<br/>message consumer, CLI"] --> P1 --> A --> D
    A --> P2
    P2 --> DBA["Database adapter"]
    P2 --> EXT["Payment gateway adapter"]
```

- **Dependency rule:** source code dependencies point **inwards**. The domain knows nothing about HTTP, SQL or the cloud.
- **Benefits:** business rules testable in milliseconds, technology swappable, clear boundaries.
- **Costs:** more interfaces and mapping code; overkill for simple CRUD.

### 2.3 Modular monolith

One deployable unit, split internally into **modules aligned to business domains**, each with its own data (schema) and a public contract.

| Property | Modular monolith | Traditional monolith |
| --- | --- | --- |
| Module boundaries | Enforced (architecture tests, separate schemas) | Informal or none |
| Data | Each module owns its tables | Shared tables everywhere |
| Communication | Through interfaces and in-process events | Direct calls into anything |
| Path to microservices | Extract a module with little change | Painful rewrite |

**Why it is the default recommendation in 2026:** it gives most of the design benefits of microservices (boundaries, team ownership) with the operational simplicity of one deployment, one database cluster and in-process calls. Shopify and many enterprises run large modular monoliths. Split out a module only when it has a real reason: different scaling, different release cadence, different team, or different technology need.

### 2.4 Microkernel (plug-in) architecture

A small core system plus plug-ins that add features. Examples: IDEs (VS Code), browsers, insurance rating engines with product plug-ins, tax engines with country plug-ins.

- **Good for:** products with many variants (per customer, per country, per product line).
- **Watch out for:** plug-in contract versioning, plug-ins that need data from each other.

---

## 3. Distributed styles

### 3.1 Service-oriented architecture (SOA)

Enterprise services exposed over a shared **Enterprise Service Bus (ESB)** with central orchestration and canonical data models. Common in 2005 to 2015 enterprises. Its weaknesses (central bus as bottleneck, shared canonical models, central team) led to microservices. Many large organisations still run ESBs; you will integrate with them.

### 3.2 Microservices

Small, independently deployable services, each owning its data and a single business capability, communicating over the network.

**Characteristics:**

- One service per bounded context or business capability.
- **Database per service** (no shared tables).
- Independent deployment and scaling.
- Decentralised governance: teams choose within guard rails.
- Smart endpoints, dumb pipes (no logic in the message bus).

**Benefits:** independent deployability, fault isolation, team autonomy, scale parts separately, technology diversity where justified.

**Costs (often underestimated):**

| Cost | What it means in practice |
| --- | --- |
| Distributed data | No cross-service transactions; sagas and eventual consistency |
| Network failures | Timeouts, retries, circuit breakers everywhere |
| Observability | Distributed tracing becomes mandatory |
| Testing | Contract tests, environments with many services |
| Operations | Many pipelines, many deployables, service mesh, more cloud spend |
| Organisational | Needs mature teams and DevOps culture |

**Prerequisites before adopting microservices** (Martin Fowler's "you must be this tall"): rapid provisioning, basic monitoring, rapid application deployment, DevOps culture.

**When to choose:** multiple teams (roughly 3 or more) blocking each other in one codebase; parts with clearly different scaling or availability needs; a mature platform.

**When not to:** a new product with unclear domain boundaries, a small team, or low traffic.

### 3.3 Service-based architecture

A pragmatic middle ground (Richards and Ford): **4 to 12 coarse-grained domain services**, often sharing one database (or a few), deployed separately. Easier than microservices, more flexible than a monolith. Common in enterprise systems.

### 3.4 Event-driven architecture (EDA)

Components communicate by producing and consuming **events** (facts that something happened: `OrderPlaced`, `PaymentReceived`).

| Topology | How it works | Use when |
| --- | --- | --- |
| **Broker (choreography)** | Producers publish; interested consumers react; no central controller | Simple flows, high decoupling, many consumers |
| **Mediator (orchestration)** | A mediator or workflow engine sends commands and tracks state | Complex flows needing error handling, ordering and visibility |

**Event types:**

- **Event notification:** "Order 123 was placed" (consumer fetches details if needed). Small, but causes call-backs.
- **Event-carried state transfer:** the event carries the data consumers need. Fewer calls, larger events, consumers keep local copies.
- **Domain events** (inside a bounded context) versus **integration events** (published to other contexts, versioned like an API).

**Benefits:** loose runtime coupling, easy to add consumers, natural audit trail, good scalability.
**Costs:** eventual consistency, harder debugging, event versioning, duplicate and out-of-order messages.

### 3.5 Space-based architecture

Removes the central database as bottleneck by keeping data in **replicated in-memory grids** across processing units, persisting asynchronously. Used for extreme, spiky loads (ticketing, auctions, flash sales). Complex and costly; rarely the first choice.

### 3.6 Serverless architecture

Run code as **functions** (AWS Lambda, Azure Functions, Google Cloud Run functions) and use managed services for everything else (API gateway, queues, databases).

| Pros | Cons |
| --- | --- |
| No servers to manage, scale to zero | Cold starts (smaller with provisioned concurrency, SnapStart) |
| Pay per use, cheap at low or spiky load | Can be expensive at high steady load |
| Built-in scaling and HA | Execution time and memory limits |
| Fast to build event handlers | Harder local testing; vendor lock-in |

**Good for:** event processing, scheduled jobs, APIs with uneven traffic, glue between managed services. Container-based serverless (Cloud Run, AWS Fargate, Azure Container Apps) removes many limits while keeping operations simple.

### 3.7 Cell-based architecture

Split the whole system into many identical, isolated **cells**, each serving a subset of customers (by tenant, region or hash). A thin **cell router** sends each request to its cell.

- **Benefits:** limits blast radius (a bad deploy or poison request hits one cell), predictable scaling (add cells), supports data residency (one cell per country).
- **Costs:** routing layer, cross-cell operations, more infrastructure.
- **Used by:** AWS's own services, Slack, DoorDash, and regulated multi-country platforms (see this repo's [insurance broking case study](../Case-Studies/Insurance-Broking-Platform/Technical-Architecture.md#8-multi-country-cell-architecture-and-data-residency)).

### 3.8 Pipeline (pipes and filters)

Data flows through a sequence of independent processing steps. Used in ETL, media processing, compilers, CI/CD pipelines, stream processing.

---

## 4. Choosing a style

### 4.1 Comparison (1 = poor, 5 = excellent)

| Characteristic | Layered | Modular monolith | Microkernel | Service-based | Event-driven | Microservices | Serverless |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Simplicity | 5 | 4 | 4 | 3 | 2 | 1 | 3 |
| Cost (build and run) | 5 | 5 | 4 | 4 | 3 | 1 | 4 |
| Deployability | 1 | 2 | 3 | 4 | 3 | 5 | 5 |
| Scalability | 1 | 2 | 1 | 3 | 5 | 5 | 5 |
| Fault tolerance | 1 | 2 | 1 | 4 | 5 | 4 | 4 |
| Testability | 2 | 4 | 3 | 4 | 2 | 4 | 3 |
| Evolvability | 1 | 4 | 3 | 3 | 5 | 5 | 4 |
| Performance | 3 | 4 | 3 | 3 | 5 | 2 | 3 |

(Adapted from the star ratings in *Fundamentals of Software Architecture*, with a modular monolith column added.)

### 4.2 Decision guide

```mermaid
flowchart TD
    A["New system"] --> B{"Domain well understood<br/>and several teams?"}
    B -->|"No"| C["Modular monolith"]
    B -->|"Yes"| D{"Parts need different scaling,<br/>availability or release cadence?"}
    D -->|"No"| C
    D -->|"Yes"| E{"Platform and DevOps<br/>maturity in place?"}
    E -->|"No"| F["Service-based architecture<br/>(few coarse services)"]
    E -->|"Yes"| G["Microservices for those parts"]
    C --> H{"Many independent reactions<br/>to business events?"}
    F --> H
    G --> H
    H -->|"Yes"| I["Add event-driven integration"]
    H -->|"No"| J["Keep synchronous contracts"]
    I --> K{"Blast radius or residency<br/>must be limited per tenant/region?"}
    J --> K
    K -->|"Yes"| L["Deploy as cells"]
    K -->|"No"| M["Single deployment per region"]
```

---

## 5. Patterns you must know

### 5.1 Data and consistency patterns

| Pattern | Problem | Solution |
| --- | --- | --- |
| **Database per service** | Shared tables couple services | Each service owns its data; others use its API or events |
| **CQRS** | One model cannot serve complex writes and fast varied reads | Separate write model (commands) from read models (queries), often fed by events |
| **Event sourcing** | Need full history, audit, temporal queries | Store the sequence of events as the source of truth; rebuild state by replaying |
| **Saga** | Business transaction spans services | Sequence of local transactions with **compensating actions** on failure (choreographed or orchestrated) |
| **Transactional outbox** | Update DB and publish event atomically | Write the event to an outbox table in the same transaction; a relay publishes it |
| **Inbox / idempotent consumer** | Duplicate messages | Record processed message IDs; skip repeats |
| **Change data capture (CDC)** | Stream changes from a database | Read the database log (Debezium, AWS DMS) and publish changes |
| **Materialized view** | Expensive joins across services | Precompute query-optimised copies from events |

**Saga example: order placement (orchestrated)**

```mermaid
sequenceDiagram
    participant O as Order saga orchestrator
    participant P as Payment service
    participant I as Inventory service
    participant S as Shipping service
    O->>P: Authorise payment
    P-->>O: Authorised
    O->>I: Reserve stock
    I-->>O: Out of stock
    O->>P: Compensate: void authorisation
    P-->>O: Voided
    O->>O: Mark order failed, notify customer
```

### 5.2 Resilience patterns

| Pattern | Purpose |
| --- | --- |
| Timeout | Never wait forever on a dependency |
| Retry with exponential backoff and jitter | Recover from transient failures without stampedes |
| Circuit breaker | Stop calling a failing dependency; fail fast; probe to recover (see the [circuit breaker deep dive](deep-dives/Circuit-Breaker-Pattern.md)) |
| Bulkhead | Isolate resources (thread pools, connection pools, cells) so one failure does not sink everything |
| Fallback / graceful degradation | Serve cached or reduced functionality |
| Rate limiting and throttling | Protect services from overload |
| Load shedding | Reject low-priority work under pressure |
| Queue-based load leveling | Buffer bursts with a queue |
| Health endpoint monitoring | Let platforms route around unhealthy instances |

Details in [chapter 10](10-Reliability-Observability-Performance.md).

### 5.3 Integration and edge patterns

| Pattern | Purpose |
| --- | --- |
| API gateway | Single entry point: routing, auth, rate limits, TLS |
| Backend for Frontend (BFF) | One backend per client type (web, mobile), shaped to its needs |
| Anti-corruption layer | Translate a legacy or external model so it does not leak into yours |
| Strangler Fig | Replace a legacy system piece by piece behind a routing layer |
| Sidecar | Run cross-cutting helpers (proxy, telemetry) beside each service |
| Service mesh | Sidecars or ambient proxies providing mTLS, retries and telemetry (Istio, Linkerd) |
| Ambassador | Proxy that handles connectivity to a remote service |
| Gateway aggregation | Combine several backend calls into one response |

### 5.4 Deployment and scaling patterns

| Pattern | Purpose |
| --- | --- |
| Horizontal scaling (stateless services) | Add instances behind a load balancer |
| Sharding | Split data across nodes by key |
| Leader election | One instance coordinates work |
| Competing consumers | Many workers process a queue in parallel |
| Priority queue | Urgent work first |
| Cache-aside, read-through, write-through, write-behind | Caching strategies (see [chapter 05](05-System-Design.md)) |
| Static content hosting / CDN | Serve assets from the edge |
| Deployment stamps | Repeated independent copies of a stack (similar to cells) |

### 5.5 Classic design patterns architects still use

| Pattern | Architectural use |
| --- | --- |
| Adapter | Wrap external systems behind your own interface (payment providers, insurers) |
| Facade | Simplify a complex subsystem for callers |
| Strategy | Pluggable algorithms (pricing, tax rules per country) |
| Factory | Create the right implementation by configuration |
| Observer / publish-subscribe | Decoupled notifications |
| Decorator / pipeline behaviour | Add logging, validation, transactions around handlers |
| Repository | Persistence abstraction for aggregates |
| Unit of work | One transaction across several changes |
| Specification | Reusable business rules and queries |
| State machine | Lifecycle of orders, policies, payments |

---

## 6. Anti-patterns

| Anti-pattern | Symptom | Fix |
| --- | --- | --- |
| **Distributed monolith** | Services must deploy together, share a database, call each other synchronously in long chains | Merge back or redraw boundaries around business capabilities |
| **Big ball of mud** | No discernible structure | Introduce modules and boundaries incrementally |
| **Golden hammer** | One technology for every problem | Evaluate options per problem |
| **Chatty services** | Dozens of calls per user request | Coarser APIs, BFF, event-carried state |
| **Entity services** | Services per table (`CustomerService`, `OrderService`) with no behaviour | Model around capabilities and workflows |
| **Shared libraries with business logic** | Every service must upgrade together | Share only technical utilities; duplicate small domain logic per context |
| **Event soup** | Hundreds of fine-grained events nobody understands | Event catalogue, ownership, integration events designed like APIs |
| **Lava flow** | Dead code and old components nobody dares remove | Observability on usage, then remove |

---

## 7. Exercises

1. Take a system you know and classify its current style. Draw it. List two problems the style causes today.
2. Design a ride-hailing system twice: as a modular monolith and as microservices. Compare cost, team needs and failure modes in a table.
3. Write the saga (steps and compensations) for booking a trip with flight, hotel and car rental.
4. Choose an architecture style for each: a school timetable app (5 developers), a national tax filing portal, an IoT telemetry platform with 1 million devices, a plug-in based insurance rating engine. Write one ADR for one of them.
5. Identify a distributed monolith symptom in a project you have seen. How would you fix it?

## 8. Self-check questions

1. Why is a modular monolith often the best starting point?
2. What are the prerequisites for microservices?
3. Compare choreography and orchestration for sagas. When do you pick each?
4. What problem does the transactional outbox solve, and what does it not solve?
5. What makes cell-based architecture attractive for regulated, multi-region systems?
6. When is event sourcing worth its cost?

## 9. Further reading

- *Fundamentals of Software Architecture* (Richards, Ford), part II
- *Software Architecture: The Hard Parts* (Ford, Richards, Sadalage, Dehghani)
- *Building Microservices*, 2nd edition, and *Monolith to Microservices* (Sam Newman)
- *Microservices Patterns* (Chris Richardson) and microservices.io
- *Enterprise Integration Patterns* (Hohpe, Woolf)
- Microsoft Azure Architecture Center: Cloud Design Patterns catalogue
