# Solution Architect Study Guide

A complete, stack-agnostic study guide for a developer or senior engineer who wants to become a **Technical Architect** or **Solution Architect**. Each chapter teaches the concepts, shows the trade-offs, and ends with exercises and self-check questions. Templates you will use on real projects are in [templates/](templates/).

> Status: December 2026. Technology names and versions are examples current at this date; the principles behind them change slowly.

---

## How to use this guide

1. **Read the role chapter first** ([01](01-Architect-Role-and-Mindset.md)) to understand what the job actually is.
2. **Work through the chapters in order.** Each one builds on the earlier ones. Budget the hours shown in the roadmap below.
3. **Do the exercises.** Architecture is learned by deciding, drawing and defending, not by reading. Keep your answers in a `my-notes/` folder or a private repo.
4. **Practise on the case studies** in [17](17-Case-Studies-and-Practice.md) and in this repo's [Case-Studies](../Case-Studies/) folder.
5. **Assess yourself** with the competency matrix in [20](20-Self-Assessment-and-Competency-Matrix.md) every month, and focus on your weakest rows.

---

## Chapters

| # | Chapter | What you will be able to do |
| --- | --- | --- |
| 01 | [The architect role and mindset](01-Architect-Role-and-Mindset.md) | Explain the types of architect, what they own and how they spend their time |
| 02 | [Architecture fundamentals](02-Architecture-Fundamentals.md) | Use quality attributes, trade-off analysis, coupling, cohesion, CAP/PACELC |
| 03 | [Architecture styles and patterns](03-Architecture-Styles-and-Patterns.md) | Choose between monolith, modular monolith, microservices, event-driven, serverless, cell-based |
| 04 | [Domain-Driven Design](04-Domain-Driven-Design.md) | Find bounded contexts, design aggregates, run an Event Storming session |
| 05 | [System design](05-System-Design.md) | Design scalable systems end to end with estimation, caching, partitioning and queues |
| 06 | [Data architecture](06-Data-Architecture.md) | Choose and model databases, handle consistency, design analytics platforms |
| 07 | [Integration and API design](07-Integration-and-API-Design.md) | Design REST, GraphQL, gRPC and event APIs; apply sagas, outbox and idempotency |
| 08 | [Cloud architecture](08-Cloud-Architecture.md) | Design on AWS, Azure or GCP with landing zones, networking, multi-region and FinOps |
| 09 | [Security architecture](09-Security-Architecture.md) | Threat model, design identity, apply zero trust, meet compliance |
| 10 | [Reliability, observability and performance](10-Reliability-Observability-Performance.md) | Set SLOs, design for failure, plan DR, instrument and tune systems |
| 11 | [DevOps and platform engineering](11-DevOps-and-Platform-Engineering.md) | Design CI/CD, IaC, containers, Kubernetes, release strategies, platforms |
| 12 | [AI and modern architecture](12-AI-and-Modern-Architecture.md) | Architect LLM, RAG and agent systems safely; know ML platform basics |
| 13 | [Frontend and mobile architecture](13-Frontend-and-Mobile-Architecture.md) | Choose rendering models, micro-frontends, BFF, mobile and offline patterns |
| 14 | [Documentation and communication](14-Documentation-and-Communication.md) | Write ADRs, C4 and arc42 documents; present to engineers and executives |
| 15 | [Leadership, strategy and business](15-Leadership-Strategy-and-Business.md) | Build business cases, evaluate vendors, run governance, set technology strategy |
| 16 | [Migration and modernization](16-Migration-and-Modernization.md) | Plan legacy modernization with the 7 Rs, Strangler Fig and safe data migration |
| 17 | [Case studies and practice](17-Case-Studies-and-Practice.md) | Solve architecture katas with a repeatable method |
| 18 | [Interview preparation](18-Interview-Preparation.md) | Pass solution architect interviews: design, behavioural and case rounds |
| 19 | [Certifications and resources](19-Certifications-and-Resources.md) | Pick the right certifications, books and communities |
| 20 | [Self-assessment and competency matrix](20-Self-Assessment-and-Competency-Matrix.md) | Measure your level and plan the next step |

### Templates

| Template | Use it to |
| --- | --- |
| [Architecture Decision Record](templates/ADR-Template.md) | Record one significant decision and its reasons |
| [Solution Design Document](templates/Solution-Design-Document-Template.md) | Describe a full solution for review and sign-off |
| [Non-functional requirements checklist](templates/NFR-Checklist.md) | Capture quality attributes with measurable targets |
| [Architecture review checklist](templates/Architecture-Review-Checklist.md) | Review a design before build or go-live |
| [Threat model](templates/Threat-Model-Template.md) | Run a STRIDE threat model on a system |
| [RFC / design proposal](templates/RFC-Template.md) | Propose a change and gather feedback |
| [Technology evaluation scorecard](templates/Technology-Evaluation-Scorecard.md) | Compare products or frameworks fairly |

---

## Learning roadmap (about 9 months, 8 to 10 hours a week)

```mermaid
gantt
    title Solution architect learning roadmap
    dateFormat YYYY-MM-DD
    axisFormat %b
    todayMarker off

    section Foundations
    01 Role, 02 Fundamentals                  :f1, 2027-01-04, 2027-01-31
    03 Styles and patterns, 04 DDD            :f2, 2027-02-01, 2027-03-14
    section Core design
    05 System design                          :c1, 2027-03-15, 2027-04-25
    06 Data, 07 Integration                   :c2, 2027-04-26, 2027-06-06
    section Platforms
    08 Cloud, 09 Security                     :p1, 2027-06-07, 2027-07-25
    10 Reliability, 11 DevOps                 :p2, 2027-07-26, 2027-08-29
    12 AI, 13 Frontend                        :p3, 2027-08-30, 2027-09-26
    section Architect skills
    14 Communication, 15 Strategy, 16 Migration :s1, 2027-09-27, 2027-10-31
    section Practice and proof
    17 Katas and case studies                 :x1, 2027-03-15, 2027-10-31
    Cloud certification                       :x2, 2027-07-01, 2027-08-31
    18 Interviews, 20 assessment              :x3, 2027-11-01, 2027-11-28
```

| Phase | Weeks | Output that proves progress |
| --- | --- | --- |
| Foundations | 1 to 10 | A one-page quality-attribute analysis and a style decision (ADR) for a system you know |
| Core design | 11 to 22 | Three system designs written up with diagrams, estimates and trade-offs |
| Platforms | 23 to 38 | A cloud reference architecture, a threat model, an SLO and DR plan, a CI/CD design |
| Architect skills | 39 to 43 | A business case, a vendor evaluation, a modernization roadmap |
| Practice and proof | Throughout | Six katas solved, one certification, a portfolio of ADRs and designs |

---

## Types of architect at a glance

| Role | Scope | Typical question they answer |
| --- | --- | --- |
| **Software / Application Architect** | One application or product | "How should this application be structured?" |
| **Technical Architect** | One or more systems, deep in a technology area | "How do we build this reliably on this stack?" |
| **Solution Architect** | A business problem across several systems | "Which systems, integrations and technologies solve this problem within budget, time and risk?" |
| **Enterprise Architect** | The whole organisation's portfolio | "Which capabilities, platforms and standards does the business need over the next 3 to 5 years?" |
| **Domain specialists** | Data, security, cloud, integration, AI | "What is the right design in my specialty?" |

Chapter [01](01-Architect-Role-and-Mindset.md) explains each role in depth.

---

## Related material in this repo

- **Deep dives** (in [deep-dives/](deep-dives/)):
  - [Circuit breaker pattern](deep-dives/Circuit-Breaker-Pattern.md) (chapters 03 and 10)
  - [React versus Angular](deep-dives/React-vs-Angular.md) (chapter 13)
  - [Scheduled EC2 start and stop](deep-dives/EC2-Scheduled-Start-Stop.md) (chapter 08, FinOps)
  - [Migration techniques: lift-and-shift, re-platforming, re-architecting](deep-dives/Migration-Techniques.md) (chapter 16)
  - [SonarQube](deep-dives/SonarQube.md) (chapter 11)
  - [Interview questions and answers](deep-dives/Interview-Questions-and-Answers.md), a personal answer bank (chapter 18)
- [Case study: Insurance broking platform](../Case-Studies/Insurance-Broking-Platform/Technical-Architecture.md), a full worked architecture with [33 diagrams](../Case-Studies/Insurance-Broking-Platform/diagrams/README.md)
- Case studies with full architectures and diagram galleries: [Travel CRM](../Case-Studies/Travel-CRM/README.md), [E-commerce ERP and CRM](../Case-Studies/E-commerce-ERP-CRM/README.md), [Stock broking platform](../Case-Studies/Stock-Broking-Platform/README.md)
