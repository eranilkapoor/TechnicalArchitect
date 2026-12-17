# Technical Architecture: Enterprise Insurance Broking Platform (APAC)

| | |
| --- | --- |
| **Status** | Draft for architecture review |
| **Date** | 16 Dec 2026 |
| **Based on** | [Target tech stack for the modernized insurance broking platform](Target-Tech-Stack.md) (same choices arranged by layer: [Tech stack by layer](Tech-Stack-by-Layer.md)) |
| **Scope** | Replacement of the 25-year-old WinForms / .NET Framework / Oracle desktop platform (delivered over Citrix) with a web-based, multi-country, cloud-native platform on AWS |

> Rendered images (PNG and SVG) of every diagram, plus extra low-level diagrams, are in the [diagram gallery](diagrams/README.md).
>
> This document turns the target tech stack into a buildable architecture: context, modules, data, flows, deployment, security, operations and migration. Every technology named here comes from the tech stack doc unless it is marked as an addition. Version numbers are as of December 2026.

---

## Contents

1. [Executive summary](#1-executive-summary)
2. [Business context](#2-business-context)
3. [Architecture drivers](#3-architecture-drivers)
4. [System context (C4 level 1)](#4-system-context-c4-level-1)
5. [Domain model and module boundaries](#5-domain-model-and-module-boundaries)
6. [Container architecture (C4 level 2)](#6-container-architecture-c4-level-2)
7. [Module internals and code structure (C4 level 3)](#7-module-internals-and-code-structure-c4-level-3)
8. [Multi-country cell architecture and data residency](#8-multi-country-cell-architecture-and-data-residency)
9. [AWS deployment architecture](#9-aws-deployment-architecture)
10. [Data architecture](#10-data-architecture)
11. [Key business flows](#11-key-business-flows)
12. [API and integration architecture](#12-api-and-integration-architecture)
13. [Security architecture](#13-security-architecture)
14. [Observability and audit](#14-observability-and-audit)
15. [Performance, scalability and capacity](#15-performance-scalability-and-capacity)
16. [Resilience, backup and disaster recovery](#16-resilience-backup-and-disaster-recovery)
17. [DevOps and platform engineering](#17-devops-and-platform-engineering)
18. [AI architecture](#18-ai-architecture)
19. [Migration architecture and roadmap](#19-migration-architecture-and-roadmap)
20. [Team topology and governance](#20-team-topology-and-governance)
21. [Risks and mitigations](#21-risks-and-mitigations)
22. [Appendices](#22-appendices)

---

## 1. Executive summary

The platform is a **modular monolith on .NET 10 LTS (ASP.NET Core, C# 14)** with a **React 19 + TypeScript** single-page app, **Amazon Aurora PostgreSQL** as the system of record, **Amazon Cognito** federated to each country's corporate directory, and **AWS** as the cloud. It runs as **one codebase deployed into several regional "cells"**: one stack per AWS region where a country's law requires local hosting, and a shared **Singapore hub cell** for countries that allow regional hosting.

Key architectural decisions:

| Decision | What it means in practice |
| --- | --- |
| **Modular monolith, one image, several run modes** | One container image runs as `gateway-bff`, `api`, `worker` or `scheduler`. Eleven business modules with their own schemas talk only through contracts and events. Any module can later become a microservice. |
| **Regional cells** | Each cell has its own VPC, ECS cluster, Aurora cluster, S3, KMS keys, Cognito user pool and backups. Only permitted, usually aggregated, data reaches the group reporting layer. |
| **Legal entity as tenant** | Every business row carries `entity_id`, enforced by PostgreSQL row-level security. |
| **Double-entry ledger** | All premium, brokerage, tax and FX movements are immutable journal lines, so every insurer, client and bank balance is provable. |
| **Event-driven between modules** | Transactional outbox on PostgreSQL, Wolverine over SQS/SNS inside a cell, EventBridge across cells. |
| **Strangler Fig migration by country** | YARP fronts new and legacy surfaces; countries cut over one at a time (smallest first); Oracle data moves with AWS DMS change data capture. |
| **Security and residency enforced by the platform** | Control Tower accounts per country and environment, service control policies that block non-approved regions, customer-managed KMS keys per country, OWASP ASVS 5.0 Level 2 baseline. |

---

## 2. Business context

### 2.1 What an insurance broker does

A broker represents the **client** (the insured) and places their risk with one or more **insurers**. The broker earns **brokerage** (commission) from insurers and sometimes **fees** from clients, and handles **premium money** on its way from client to insurer, usually in a segregated client or insurer money account.

```mermaid
flowchart LR
    A["Client onboarding<br/>and KYC"] --> B["Risk and<br/>submission"]
    B --> C["Market approach<br/>and quotes"]
    C --> D["Placement<br/>and binding"]
    D --> E["Policy issue,<br/>debit note"]
    E --> F["Premium collection<br/>and allocation"]
    F --> G["Remittance<br/>to insurers"]
    E --> H["Brokerage<br/>recognition"]
    G --> I["Brokerage<br/>reconciliation"]
    E --> J["Endorsements<br/>and cancellations"]
    E --> K["Claims<br/>advocacy"]
    E --> L["Renewal"]
    L --> B
```

### 2.2 Actors

| Actor | Type | Main interactions |
| --- | --- | --- |
| Broking Executive / Account Manager | Internal staff | Clients, submissions, quotes, placements, renewals |
| Claims Handler | Internal staff | Claim notification, documents, insurer follow-up, settlement |
| Accounts Executive / Finance Approver | Internal staff | Receipts, allocations, remittances, refunds, reconciliation, approvals |
| Branch Manager / Country Head / Regional Head | Internal management | Approvals above limits, MIS dashboards |
| Compliance / Auditor | Internal control | Read-only access, audit trail, regulator returns, access reviews |
| Platform Admin | Internal IT | Master data, users, permissions, country configuration |
| Clients | External | Receive documents, payment links and notices (no portal in scope) |
| Insurers | External partners | Quotes, policy documents, statements, bordereaux, claim updates (API, SFTP, email) |
| Banks and payment providers | External partners | Collections, virtual accounts, statements, payouts |
| Regulators | External | Periodic returns and reports per country |

### 2.3 Scope

**In scope:** the eleven business modules in [section 5](#5-domain-model-and-module-boundaries), integrations with insurers, banks, payment providers, ERPs, email/SMS/WhatsApp, group reporting and AI assistance for staff.

**Out of scope for the first release:** a customer self-service portal and mobile apps. The architecture keeps the door open: the API, identity and BFF patterns allow a portal to be added as another frontend with its own Cognito user pool.

---

## 3. Architecture drivers

### 3.1 Quality attributes (non-functional requirements)

| Attribute | Requirement | How the architecture meets it |
| --- | --- | --- |
| **Data residency** | Each country's personal and financial data stays in the region its regulator expects | Regional cells, account-per-country, SCP region guard rails, regional KMS keys and Cognito pools ([section 8](#8-multi-country-cell-architecture-and-data-residency)) |
| **Financial correctness** | Premium, tax, brokerage and FX amounts are exact and reconcilable | `decimal` Money value object, double-entry immutable ledger, idempotency keys, parity tests against legacy |
| **Auditability** | Who did what, when, before and after, for 7 to 10 years | Append-only audit tables written in the same transaction, S3 Object Lock, CloudTrail organisation trail |
| **Security** | OWASP ASVS 5.0 L2; MAS TRM, APRA CPS 234, IRDAI, RMiT and peers | Defence in depth ([section 13](#13-security-architecture)) |
| **Availability** | 99.9% during each country's business hours | Multi-AZ everything, blue/green deploys, Aurora failover under a minute |
| **Recoverability** | RPO under 1 minute where Global Database is allowed, otherwise minutes; RTO 1 to 4 hours | Aurora PITR and Global Database, AWS Backup Vault Lock, IaC rebuild ([section 16](#16-resilience-backup-and-disaster-recovery)) |
| **Performance** | Screen p95 under 2 s, read API p95 under 300 ms, save p95 under 1 s, monthly renewal batch under 30 min per entity | Regional cells, HybridCache + Valkey, Dapper for heavy reads, background jobs ([section 15](#15-performance-scalability-and-capacity)) |
| **Configurability** | New country, tax, product or template without code forks | Country packs: effective-dated, versioned configuration with maker-checker |
| **Maintainability** | 10+ year lifetime, LTS only | Clean Architecture per module, architecture tests in CI, ADRs |
| **Usability** | WinForms-level keyboard speed, dense grids, multi-tab work | AG Grid / MUI X, keyboard maps, saved views, autosave, WCAG 2.2 AA |
| **Cost efficiency** | Lower run cost than Citrix + Windows + Oracle | Managed services, Graviton ARM64, Fargate Spot for non-prod, scheduled non-prod shutdown |

### 3.2 Constraints

- The team's skills and the legacy business logic are in **C#**; staying on .NET avoids rewriting the rules.
- The client's chosen cloud is **AWS**.
- Users are **internal B2B staff** (a few hundred to a few thousand), not consumers.
- Every core component must be an **LTS or enterprise-supported** release.
- Oracle stays live until the database phase of each country's migration.

### 3.3 Assumptions to confirm

The [open questions](Target-Tech-Stack.md#open-questions-for-the-client) in the tech stack doc apply. This architecture assumes:

1. Each country is a separate legal entity with its own licence, general ledger and bank accounts.
2. Singapore, the Philippines, Vietnam and any other countries without a residency requirement or AWS region are served from the Singapore hub cell.
3. India, Australia, Japan and other residency-bound countries get their own cell.
4. Mainland China is out of scope (it would need the separate AWS China partition).

---

## 4. System context (C4 level 1)

```mermaid
flowchart LR
    subgraph Staff["Internal users, per country"]
        U1["Broking, Claims and<br/>Accounts staff"]
        U2["Managers, Compliance,<br/>Auditors, Admins"]
    end

    IDP["Corporate identity<br/>Entra ID, Okta or AD<br/>per country company"]

    P(["Insurance Broking Platform<br/>regional cells on AWS"])

    subgraph Market["Insurance market"]
        INS["Insurers<br/>API, SFTP, email"]
        REI["Co-insurers and<br/>reinsurers"]
        LA["Surveyors and<br/>loss adjusters"]
    end

    subgraph Money["Money movement"]
        PSP["Adyen, Stripe and<br/>regional gateways"]
        BANK["Cash-management banks<br/>APIs, host-to-host files"]
        RAILS["Local rails: PayNow, UPI, DuitNow,<br/>PromptPay, QRIS, FPS, PayTo"]
    end

    subgraph Corp["Corporate systems"]
        ERP["ERPs per entity: SAP, NetSuite,<br/>Dynamics 365, Xero, MYOB, Tally"]
        M365["Microsoft 365<br/>SharePoint"]
        SAN["Sanctions screening<br/>World-Check, Dow Jones"]
        ESIGN["E-signature: Docusign,<br/>Singpass, Aadhaar eSign"]
    end

    subgraph Out["Outbound parties"]
        CL["Clients<br/>email, SMS, WhatsApp,<br/>payment links"]
        REG["Regulators<br/>MAS, APRA, IRDAI, BNM, OJK"]
        GRP["Group reporting<br/>Singapore hub"]
    end

    U1 & U2 -->|"browser, HTTPS"| P
    IDP <-->|"OIDC federation"| P
    P <-->|"quotes, policies,<br/>statements, claims"| Market
    P <-->|"payment links, webhooks,<br/>virtual accounts, payouts"| Money
    PSP --- RAILS
    P <-->|"journals, screening,<br/>documents, signatures"| Corp
    P -->|"documents, notices,<br/>returns, permitted data"| Out
```

---

## 5. Domain model and module boundaries

### 5.1 Business modules (bounded contexts)

Each module owns its **database schema**, its **domain model** and a **public contract** (commands, queries, integration events). No module reads another module's tables.

| # | Module | Responsibilities | Owns (main aggregates) | Publishes | Consumes |
| --- | --- | --- | --- | --- | --- |
| 1 | **Client & CRM** | Clients, group hierarchies across countries, contacts, KYC/AML, consent, opportunities | Client, ClientGroup, Contact, KycRecord, Consent | `ClientOnboarded`, `KycCompleted`, `KycExpired` | `PolicyBound` (portfolio view) |
| 2 | **Placement & Broking** | Risks, submissions, market approach, quotes, comparison, placement slips, co-insurance panels, binding | Risk, Submission, Quote, Placement, MarketShare | `SubmissionCreated`, `QuoteReceived`, `PlacementBound` | `KycCompleted`, `RenewalDue` |
| 3 | **Policy Administration** | Policies, versions, endorsements, cancellations, renewals, cover notes | Policy, PolicyVersion, Endorsement, Renewal | `PolicyIssued`, `EndorsementApproved`, `PolicyCancelled`, `RenewalDue` | `PlacementBound` |
| 4 | **Claims** | Notification, documents, insurer liaison, reserves (as advised), settlement tracking | Claim, ClaimEvent, ClaimPayment | `ClaimNotified`, `ClaimSettled` | `PolicyIssued` |
| 5 | **Premium Accounting** | Debit/credit notes, tax lines, receipts, allocation, remittance, refunds, ledger | DebitNote, CreditNote, Receipt, Allocation, Remittance, Journal | `DebitNoteIssued`, `ReceiptAllocated`, `RemittanceApproved`, `JournalPosted` | `PolicyIssued`, `EndorsementApproved`, `PolicyCancelled`, `PaymentReceived` |
| 6 | **Brokerage & Commission** | Expected brokerage, fees, producer splits, insurer statement matching | BrokerageEntry, CommissionSplit, InsurerStatement | `BrokerageRecognised`, `BrokerageReconciled` | `DebitNoteIssued`, `RemittancePaid` |
| 7 | **Credit Control** | Ageing, dunning, credit limits, write-offs, premium payment warranties | CreditAccount, DunningCase, WriteOff | `PremiumOverdue`, `WarrantyBreached` | `DebitNoteIssued`, `ReceiptAllocated` |
| 8 | **Payments & Treasury** | Provider abstraction, payment links, mandates, bank statements, payouts, FX, sanctions checks | PaymentIntent, Mandate, BankStatementLine, Payout, FxRate | `PaymentReceived`, `PayoutCompleted`, `FxRatesLoaded` | `RemittanceApproved`, `CreditNoteIssued` |
| 9 | **Master Data** | Country packs, insurers, products/lines, tax rules, rates, numbering series, approval limits, calendars | LegalEntity, Insurer, Product, TaxRule, CountryPack, ApprovalLimit | `MasterDataChanged` | – |
| 10 | **Reporting** | Operational reports, regulator returns, statements, bordereaux, MIS feeds | Report definitions, schedules, extracts | `ReportGenerated` | All business events (projection) |
| 11 | **Platform** (shared) | Identity context, authorization, audit, documents, notifications, workflow, AI gateway | User, Role, Permission, AuditEntry, Document, Template, Notification, WorkflowInstance | `DocumentGenerated`, `NotificationSent` | Commands from all modules |

### 5.2 Context map

```mermaid
flowchart LR
    MD["Master Data"]
    CRM["Client & CRM"]
    PL["Placement & Broking"]
    PA["Policy Administration"]
    CLM["Claims"]
    ACC["Premium Accounting<br/>(ledger)"]
    BRK["Brokerage &<br/>Commission"]
    CC["Credit Control"]
    PAY["Payments &<br/>Treasury"]
    REP["Reporting"]
    PLT["Platform: identity, audit,<br/>documents, notifications,<br/>workflow, AI"]

    MD -. "reference data<br/>(cached, versioned)" .-> CRM & PL & PA & ACC & BRK
    CRM -- "KycCompleted" --> PL
    PL -- "PlacementBound" --> PA
    PA -- "PolicyIssued /<br/>EndorsementApproved /<br/>PolicyCancelled" --> ACC
    PA -- "PolicyIssued" --> CLM
    PA -- "RenewalDue" --> PL
    ACC -- "DebitNoteIssued" --> BRK & CC
    PAY -- "PaymentReceived" --> ACC
    ACC -- "RemittanceApproved" --> PAY
    PAY -- "PayoutCompleted" --> ACC
    ACC -- "ReceiptAllocated" --> CC
    ACC & PA & CLM & BRK -- "all events" --> REP
    PLT --- CRM & PL & PA & CLM & ACC
```

**Rules:**

- **Upstream/downstream** is shown by arrow direction. Downstream modules keep the fields they need from events in their own tables (for example Accounting keeps the policy number and client name on the debit note), so they never call back synchronously during a transaction.
- **Master Data** is a shared kernel of reference data, read through a cached query interface, never by table joins.
- **Synchronous calls** between modules go through the other module's `*.Contracts` interface in-process (for example Placement asks Client & CRM "is KYC valid?"). When a module is split out, the same interface gets an HTTP or gRPC implementation.

### 5.3 Country packs

A **country pack** is a versioned, effective-dated bundle of configuration owned by Master Data. A new country or a changed rule is a new pack version, approved with maker-checker, not a code change.

| Pack element | Examples |
| --- | --- |
| Locale | Languages, number/date/currency formats, time zone, fiscal year, public holidays |
| Currencies | Functional currency, allowed transaction currencies, rounding rules |
| Tax | GST/VAT/SST/consumption tax on premium and brokerage, stamp duty, premium levies, withholding tax |
| Identifiers | Validation patterns for NRIC/UEN, PAN/GSTIN, ABN, MyKad, NPWP, TIN and others |
| Numbering | Policy, debit note, receipt, claim number series per entity |
| Approval limits | Monetary limits per role, in local currency |
| Documents | Template set per document type and language |
| Regulatory | Returns, retention periods, segregated money account rules |
| Channels | SMS sender IDs (for example DLT registration in India), WhatsApp templates, email domains |
| Payments | Enabled providers and rails, mandate types, bank statement formats |

---

## 6. Container architecture (C4 level 2)

One **regional cell**. Every cell has the same containers; only configuration and sizing differ.

```mermaid
flowchart TB
    SPA["Staff browser<br/>React 19 SPA"]
    PIN["Partners calling in<br/>insurers, banks, PSP webhooks"]

    subgraph EDGE["Edge"]
        direction LR
        CF["CloudFront + WAF + Shield"]
        S3W[("S3: SPA bundle")]
    end

    subgraph CELL["Regional cell: one AWS region, Multi-AZ"]
        subgraph IN["Ingress"]
            direction LR
            ALB["Application Load Balancer + WAF"]
            APIGW["API Gateway<br/>partner APIs, mTLS"]
            SFTP["Transfer Family SFTP"]
        end

        subgraph ECS["ECS on Fargate, ARM64: one image, four run modes"]
            direction LR
            GW["gateway-bff<br/>YARP + OIDC BFF"]
            API["api<br/>modular monolith<br/>REST, OpenAPI 3.1"]
            WRK["worker<br/>Wolverine handlers, outbox relay,<br/>Elsa workflows, rendering, adapters"]
            SCH["scheduler<br/>Hangfire jobs"]
        end

        subgraph MSG["Messaging"]
            direction LR
            LMB["Lambda file parsers"]
            SQS["SQS + SNS"]
            EB["EventBridge cell bus"]
        end

        subgraph DATA["Data"]
            direction LR
            AUR[("Aurora PostgreSQL via RDS Proxy<br/>schema per module, RLS")]
            VAL[("ElastiCache for Valkey")]
            S3D[("S3 documents and files<br/>Object Lock")]
        end

        subgraph SVC["Regional services"]
            direction LR
            COG["Cognito user pool"]
            AI["Bedrock + Textract"]
            XC["Secrets Manager, KMS,<br/>CloudWatch, X-Ray, Grafana"]
        end
    end

    POUT["Partners called out<br/>insurer APIs, bank payouts,<br/>PSPs, ERPs, SES, SMS"]

    subgraph LEGACY["Legacy, during migration"]
        LEG["WinForms over Citrix<br/>+ legacy facade"]
        ORA[("Oracle")]
    end

    subgraph GROUP["Group layer, Singapore"]
        LAKE[("Data lake + Redshift")] --> QS["QuickSight"]
    end

    SPA --> CF
    CF --> S3W
    CF -->|"/bff and /api"| ALB
    PIN --> APIGW
    PIN --> SFTP
    ALB --> GW
    APIGW --> API
    GW -->|"migrated routes"| API
    GW -.->|"not yet migrated"| LEG
    GW --> COG
    API --> AUR
    API --> VAL
    API -->|"outbox relay"| SQS
    SFTP --> S3D
    S3D --> LMB --> SQS
    SQS --> WRK
    WRK --> AUR
    WRK --> S3D
    WRK --> EB
    WRK --> AI
    SCH --> AUR
    WRK --> POUT
    LEG --- ORA
    ORA -.->|"DMS CDC"| AUR
    EB -.->|"permitted extracts"| LAKE
```

### 6.1 Containers and run modes

The backend is **one .NET solution and one container image**. The `RUN_MODE` setting picks which hosts start. This keeps one build, one version and one set of tests, while letting each role scale on its own.

| Container | Run mode | Contents | Scales on |
| --- | --- | --- | --- |
| `gateway-bff` | `Gateway` | YARP reverse proxy (strangler routing), OIDC login, HttpOnly session cookie, token storage server-side, anti-forgery, CSP headers | Requests |
| `api` | `Api` | All module endpoints, application layer, domain, EF Core/Dapper, outbox write | CPU, requests |
| `worker` | `Worker` | Wolverine message handlers, outbox relay, Elsa Workflows runtime, QuestPDF/ClosedXML rendering, insurer adapters, AI calls | SQS queue depth |
| `scheduler` | `Scheduler` | Hangfire server: renewals, reminders, statements, FX loads, file imports, purges, in each entity's time zone | Fixed (2 tasks for HA) |
| Lambda functions | – | Small event handlers: parse uploaded SFTP files, react to GuardDuty malware scan results | Events |
| React SPA | – | Static files from S3 through CloudFront | – |

**BFF note:** the BFF is built on ASP.NET Core's OpenID Connect and cookie handlers plus YARP. Duende BFF is a licensed alternative if a ready-made package is preferred.

---

## 7. Module internals and code structure (C4 level 3)

### 7.1 Clean Architecture inside each module

```mermaid
flowchart TB
    subgraph M["Module (for example Policy Administration)"]
        A["API layer<br/>Minimal API endpoints, DTOs,<br/>OpenAPI metadata, versioning"]
        B["Application layer<br/>commands and queries (CQRS-lite),<br/>FluentValidation, authorization,<br/>transactions, outbox"]
        C["Domain layer<br/>entities, value objects (Money, Percentage),<br/>domain rules and events.<br/>No framework code."]
        D["Infrastructure layer<br/>EF Core mappings, Dapper queries,<br/>adapters (insurers, banks, SES)"]
        K["Contracts<br/>public interfaces, integration events"]
    end
    A --> B --> C
    D --> B
    D --> C
    B --> K
    O["Other modules"] -->|"only via"| K
```

**Request pipeline for a command** (decorators around each handler):

`Validation → Authorization (RBAC + ABAC + maker-checker) → Unit of work (transaction, RLS context) → Handler → Domain events → Audit entry + outbox messages (same transaction) → Commit`

### 7.2 Repository layout (monorepo)

```text
broking-platform/
├── src/
│   ├── Hosts/
│   │   ├── Broking.Host/                 # single entry point, RUN_MODE = Gateway | Api | Worker | Scheduler
│   │   └── Broking.AppHost/              # .NET Aspire: local orchestration (Postgres, Valkey, LocalStack, dashboards)
│   ├── BuildingBlocks/
│   │   ├── SharedKernel/                 # Money, Percentage, EntityId, DateRange, Result, domain event base
│   │   ├── Application/                  # pipeline behaviours, ICurrentUser, IEntityContext, idempotency
│   │   ├── Infrastructure/               # outbox, audit interceptor, RLS interceptor, HybridCache, Serilog masking
│   │   └── Testing/                      # Testcontainers fixtures, builders, Verify settings
│   └── Modules/
│       ├── Clients/       {Clients.Api, Clients.Application, Clients.Domain, Clients.Infrastructure, Clients.Contracts}
│       ├── Placement/     {...}
│       ├── Policy/        {...}
│       ├── Claims/        {...}
│       ├── Accounting/    {...}
│       ├── Brokerage/     {...}
│       ├── CreditControl/ {...}
│       ├── Payments/      {...  + Adapters/Adyen, Adapters/Stripe, Adapters/Xendit, Adapters/Razorpay, Banks/*}
│       ├── MasterData/    {...}
│       ├── Reporting/     {...}
│       └── Platform/      {Identity, Audit, Documents, Notifications, Workflow, AiGateway}
├── web/
│   ├── apps/shell/                       # React app shell: layout, routing (TanStack Router), auth session, tabs
│   ├── packages/ui/                      # design system on MUI v7, AG Grid wrappers, Storybook
│   ├── packages/api-client/              # generated by Orval from OpenAPI (TanStack Query hooks + Zod schemas)
│   ├── packages/i18n/                    # i18next resources: en, ja, ko, zh-Hant, zh-Hans, th, id, ms, vi
│   └── features/{clients,placement,policy,claims,accounting,...}
├── tests/
│   ├── Architecture.Tests/               # ArchUnitNET: module boundaries, layer rules
│   ├── Parity.Tests/                     # characterization tests against legacy outputs
│   ├── e2e/                              # Playwright + axe-core
│   └── perf/                             # k6 scripts
├── infra/
│   ├── terraform/modules/{landing-zone, cell, network, data, observability, edge}
│   └── terraform/live/{sg-hub,in,au,jp,...}/{dev,test,uat,preprod,prod}
├── db/migrations/                        # EF Core migration bundles, reviewed as SQL
└── docs/{adr, architecture, runbooks, rules-catalogue}
```

### 7.3 Architecture fitness functions (run in CI)

| Rule | Tool |
| --- | --- |
| A module references other modules only through `*.Contracts` | ArchUnitNET / NetArchTest |
| The Domain layer references no ASP.NET Core, EF Core or AWS packages | ArchUnitNET |
| No module SQL touches another module's schema | Separate DB roles per module schema in integration tests |
| Every money-moving endpoint requires an `Idempotency-Key` | Endpoint metadata test |
| Every command handler is covered by an authorization policy | Reflection test |
| OpenAPI changes are backward compatible within a version | OpenAPI diff in CI |
| p95 latency of top 10 flows within targets | k6 thresholds |

---

## 8. Multi-country cell architecture and data residency

### 8.1 Cell topology

```mermaid
flowchart TB
    subgraph Global["Global (no personal data)"]
        DNS["Route 53<br/>*.broking.example"]
        CFG["CloudFront + WAF<br/>SPA bundle"]
        DIR["Cell directory<br/>email domain → cell<br/>(no personal data)"]
    end

    subgraph SG["Singapore hub cell (ap-southeast-1)"]
        SGE["Entities: Singapore,<br/>Philippines, Vietnam, ..."]
        SGDB[("Aurora: multi-entity,<br/>RLS by entity_id")]
    end

    subgraph IN["India cell (ap-south-1)"]
        INE["Entity: India"]
        INDB[("Aurora: single entity")]
        INDR[("DR: ap-south-2<br/>Hyderabad")]
    end

    subgraph AU["Australia cell (ap-southeast-2)"]
        AUE["Entity: Australia"]
        AUDB[("Aurora: single entity")]
        AUDR[("DR: ap-southeast-4<br/>Melbourne")]
    end

    subgraph MORE["Other cells as needed"]
        JP["Japan: Tokyo / Osaka"]
        MY["Malaysia, Indonesia,<br/>Thailand, HK, Korea, Taiwan, NZ"]
    end

    subgraph GRP["Group reporting (Singapore)"]
        LAKE[("Data lake:<br/>aggregated or<br/>pseudonymised only")]
    end

    DNS --> CFG
    CFG --> DIR
    DIR -->|"sg.broking.example"| SG
    DIR -->|"in.broking.example"| IN
    DIR -->|"au.broking.example"| AU
    DIR --> MORE
    INDB -. "Aurora Global DB<br/>(in-country)" .-> INDR
    AUDB -. "Aurora Global DB<br/>(in-country)" .-> AUDR
    SG & IN & AU & MORE -. "permitted extracts only" .-> LAKE
```

### 8.2 How a user reaches their cell

1. The user opens `app.broking.example`. CloudFront serves the SPA, which contains no data.
2. The SPA asks for the user's work email. The **cell directory** (a small global lookup of email domain or country company to cell, holding no personal data) returns the cell hostname, for example `in.broking.example`.
3. The browser is sent to the cell's `gateway-bff`, which starts OIDC login with that cell's Cognito user pool, which federates to that country company's identity provider.
4. From then on all API traffic goes to the cell's hostname.
5. **Strict-residency cells**: if a regulator objects to TLS ending at CloudFront edge locations outside the country, the cell's API hostname points straight to the regional ALB with AWS WAF (optionally behind AWS Global Accelerator), and only the static SPA uses CloudFront.

### 8.3 Residency controls

| Control | Implementation |
| --- | --- |
| Account isolation | Control Tower OU per cell; separate prod and non-prod accounts per cell; shared `log-archive`, `security-tooling`, `network` and `backup` accounts (per region where residency requires) |
| Region guard rails | SCPs deny all actions outside the cell's approved regions (except global services such as IAM, Route 53, CloudFront) |
| Keys | Customer-managed KMS keys per cell and data class (database, documents, backups, logs); multi-Region keys only between in-country regions |
| Identity | One Cognito user pool per cell |
| Logs | CloudWatch Logs stay in-region; central view through CloudWatch cross-account observability and Managed Grafana, with PII already masked |
| AI | Bedrock in-region inference only for residency-bound cells; cross-region inference profiles only where allowed |
| Cross-border placements | The data model keeps client home entity, placing entity and insurer country separate; a cross-border event shares only the fields the other entity needs |
| Group data | Each cell publishes a defined, reviewed extract (aggregates or pseudonymised facts) to the group lake; Lake Formation governs access |
| Evidence | AWS Config conformance packs and Audit Manager produce per-country evidence |

### 8.4 Cross-cell events

Cross-cell communication is rare and explicit. Examples: a Singapore-placed risk for an Indonesian client, or group-level insurer master data. They go through **EventBridge cross-account, cross-region event buses** with an allow-list of event types and a schema that is reviewed by each country's compliance team. A cell never queries another cell's database.

---

## 9. AWS deployment architecture

### 9.1 Account structure (AWS Organizations + Control Tower)

```mermaid
flowchart TB
    ROOT["Management account<br/>Organizations, Control Tower,<br/>IAM Identity Center"]
    ROOT --> SEC["Security OU"]
    ROOT --> INF["Infrastructure OU"]
    ROOT --> WL["Workloads OU"]
    ROOT --> SBX["Sandbox OU"]

    SEC --> LOG["log-archive<br/>CloudTrail org trail, Config,<br/>Security Lake"]
    SEC --> AUD["security-tooling<br/>GuardDuty, Security Hub,<br/>Inspector, Macie, Detective (delegated admin)"]
    SEC --> BKP["backup<br/>AWS Backup vaults with Vault Lock"]

    INF --> NET["network<br/>Transit Gateway, Direct Connect / VPN,<br/>Route 53, Network Firewall"]
    INF --> SHR["shared-services<br/>ECR, CI/CD roles, cell directory"]

    WL --> CSG["Cell SG OU"]
    WL --> CIN["Cell IN OU"]
    WL --> CAU["Cell AU OU"]
    WL --> CGRP["Group data OU"]

    CSG --> SGP["sg-prod"]
    CSG --> SGN["sg-nonprod"]
    CIN --> INP["in-prod"]
    CIN --> INN["in-nonprod"]
    CAU --> AUP["au-prod"]
    CAU --> AUN["au-nonprod"]
    CGRP --> GDP["group-data-prod"]
```

### 9.2 Network topology of one cell

```mermaid
flowchart TB
    subgraph VPC["Cell VPC (3 Availability Zones)"]
        subgraph PUB["Public subnets"]
            ALB["ALB + WAF"]
            NAT["NAT gateways"]
        end
        subgraph APP["Private app subnets"]
            ECS["ECS Fargate tasks<br/>gateway-bff, api, worker, scheduler"]
            LMB["Lambda (VPC)"]
        end
        subgraph DATA["Isolated data subnets (no internet route)"]
            AUR[("Aurora writer / readers")]
            PRX["RDS Proxy"]
            VAL[("Valkey")]
        end
        VPCE["VPC endpoints / PrivateLink:<br/>S3, SQS, SNS, Secrets Manager, KMS,<br/>ECR, CloudWatch, Bedrock, Textract, STS"]
        NFW["AWS Network Firewall<br/>egress allow-list (insurers, banks, PSPs)"]
    end
    TGW["Transit Gateway"]
    OFF["Country offices<br/>Direct Connect / Site-to-Site VPN"]
    VA["AWS Verified Access<br/>admin and support tools"]

    ALB --> ECS
    ECS --> PRX --> AUR
    ECS --> VAL
    ECS --> VPCE
    ECS --> NFW --> NAT
    VPC --- TGW --- OFF
    VA --> ECS
```

**Network rules:**

- Databases and caches are in isolated subnets with security groups that allow only the app tasks and RDS Proxy.
- AWS service traffic stays on VPC endpoints; outbound internet traffic is only to an allow-list of insurer, bank and payment provider domains through AWS Network Firewall.
- Admin tools (Hangfire dashboard, Elsa designer, Grafana) are reachable only through AWS Verified Access with device posture checks, not through the public ALB.
- Connectivity to legacy Oracle and country offices is through Transit Gateway with Direct Connect or Site-to-Site VPN.

### 9.3 Per-cell AWS components

| Layer | Service | Configuration |
| --- | --- | --- |
| Edge | CloudFront, AWS WAF, Shield Advanced (prod) | Managed rule groups, bot control, rate rules, geo rules per cell |
| Ingress | ALB | HTTPS only, TLS 1.3 policy, ACM certificates, mTLS listener for bank connections |
| Compute | ECS on Fargate, ARM64 | Blue/green deploys, target tracking autoscaling, Fargate Spot for non-prod and batch |
| Data | Aurora PostgreSQL (latest supported major), RDS Proxy | Multi-AZ, encrypted with cell KMS key, IAM auth for migrations, Performance Insights / Database Insights |
| Cache | ElastiCache for Valkey | Multi-AZ, encryption in transit and at rest, auth |
| Messaging | SQS (with DLQs), SNS, EventBridge | One queue per consumer per event type, DLQ alarms, 14-day retention on DLQs |
| Storage | S3 | Buckets: `documents` (Object Lock compliance mode), `files-inbound`, `files-outbound`, `exports` (7-day lifecycle), `lake-extracts`; Block Public Access at account level |
| File exchange | AWS Transfer Family | SFTP endpoint per partner, keys per partner, writes into `files-inbound` |
| Partner APIs | API Gateway | Usage plans, API keys plus OAuth client credentials, mTLS where banks require |
| Identity | Cognito user pool (Plus tier for passkeys and adaptive auth) | OIDC federation per country IdP |
| Secrets | Secrets Manager, KMS | Rotation for DB credentials, provider keys per entity |
| AI | Bedrock, Textract | In-region model access, Bedrock Guardrails |
| Observability | CloudWatch, X-Ray / Application Signals, Managed Grafana, Synthetics | Per-cell dashboards and alarms |
| Config and flags | AWS AppConfig | Feature flags, kill switches, country pack rollout |

---

## 10. Data architecture

### 10.1 Database layout

- **One Aurora PostgreSQL cluster per cell.** The hub cell holds several entities; a residency cell holds one.
- **One schema per module:** `clients`, `placement`, `policy`, `claims`, `accounting`, `brokerage`, `credit`, `payments`, `masterdata`, `reporting`, `platform`, plus `audit` and `outbox`.
- **One database role per module** with rights only on its own schema; the `api` and `worker` hosts open connections per module role, which makes "no cross-module joins" a database fact and not only a coding rule.
- **Reporting** reads from Aurora read replicas and a denormalised `reporting` schema refreshed from events; it never queries write tables directly.

### 10.2 Core entity model

```mermaid
erDiagram
    LEGAL_ENTITY ||--o{ BRANCH : has
    LEGAL_ENTITY ||--o{ CLIENT : "home entity of"
    CLIENT_GROUP ||--o{ CLIENT : groups
    CLIENT ||--o{ CONTACT : has
    CLIENT ||--o{ KYC_RECORD : has
    CLIENT ||--o{ RISK : owns
    RISK ||--o{ SUBMISSION : "placed via"
    SUBMISSION ||--o{ QUOTE : receives
    INSURER ||--o{ QUOTE : offers
    SUBMISSION ||--o| PLACEMENT : "bound as"
    PLACEMENT ||--o{ MARKET_SHARE : "co-insurance panel"
    INSURER ||--o{ MARKET_SHARE : "takes share"
    PLACEMENT ||--|| POLICY : creates
    POLICY ||--|{ POLICY_VERSION : "versioned by"
    POLICY_VERSION ||--o| ENDORSEMENT : "created by"
    POLICY_VERSION ||--o{ DEBIT_NOTE : bills
    DEBIT_NOTE ||--o{ TAX_LINE : includes
    DEBIT_NOTE ||--o{ BROKERAGE_ENTRY : earns
    RECEIPT ||--o{ ALLOCATION : "allocated by"
    ALLOCATION }o--|| DEBIT_NOTE : settles
    REMITTANCE ||--o{ REMITTANCE_LINE : contains
    REMITTANCE_LINE }o--|| DEBIT_NOTE : pays
    INSURER ||--o{ REMITTANCE : receives
    POLICY ||--o{ CLAIM : "claimed under"
    CLAIM ||--o{ CLAIM_PAYMENT : settles
    JOURNAL ||--|{ JOURNAL_LINE : "balanced lines"
    FX_RATE ||--o{ JOURNAL_LINE : "converts"
    DOCUMENT }o--o| POLICY : "attached to"
    DOCUMENT }o--o| CLAIM : "attached to"
```

### 10.3 Modelling patterns

| Pattern | Design |
| --- | --- |
| **Tenant isolation** | `entity_id uuid not null` on every business table; RLS policies; EF Core global query filters for branch and portfolio |
| **Identifiers** | UUID v7 primary keys (time-ordered, index friendly); human-readable business numbers from per-entity sequences configured by the country pack (for example `SG-DN-2027-000123`) |
| **Policy versioning (bitemporal)** | `policy` holds stable identity; each `policy_version` has *valid time* (`effective_from`, `effective_to`) and *record time* (`recorded_at`, `superseded_at`). The policy "as it stood on date X, as we knew it on date Y" can be rebuilt for audit and claims |
| **Flexible risk data** | Line-specific risk fields in `risk_details jsonb`, validated against a JSON Schema per product version (stored in Master Data); GIN indexes on the fields used in search |
| **Money** | `numeric(19,4)` amount + `char(3)` currency on every money column; rounding per currency rules at defined points only; never floating point |
| **Multi-currency** | Each ledger line stores transaction, functional (entity) and group reporting amounts, plus `fx_rate_id` |
| **Audit** | `created_at/by`, `modified_at/by` on every table; full before/after JSON in `audit.audit_entry` for regulated tables, written by an EF Core interceptor in the same transaction |
| **Soft state, hard history** | Business records move through statuses; financial records are never updated or deleted, only reversed |
| **Partitioning** | `journal_line`, `audit_entry`, `notification` and `outbox` partitioned by month or year |
| **Retention and erasure** | `retention_until` per record from the country pack; scheduled jobs anonymise personal data after retention ends while keeping financial totals |

### 10.4 Row-level security

```sql
-- Business tables are owned by a migration role; the app roles are not owners, so RLS always applies.
ALTER TABLE policy.policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE policy.policy FORCE ROW LEVEL SECURITY;

CREATE POLICY entity_isolation ON policy.policy
    USING (entity_id = ANY (string_to_array(current_setting('app.entity_ids', true), ',')::uuid[]))
    WITH CHECK (entity_id = current_setting('app.current_entity_id', true)::uuid);
```

The `RlsConnectionInterceptor` sets `app.entity_ids` (entities the user may read) and `app.current_entity_id` (the entity the user is working in) with `set_config(..., true)` at the start of every transaction, from the validated token claims. Writes are only allowed into the current entity. Session-level `SET` commands can pin RDS Proxy connections, so the context is transaction-scoped and the RDS Proxy pinning metric is monitored.

### 10.5 Double-entry ledger

All money is recorded in `accounting.journal` and `accounting.journal_line`. Lines are immutable; corrections are reversals plus new postings. A deferred constraint trigger checks that each journal balances to zero per currency.

```sql
CREATE TABLE accounting.journal_line (
    id                 uuid PRIMARY KEY,               -- UUID v7
    journal_id         uuid NOT NULL REFERENCES accounting.journal(id),
    entity_id          uuid NOT NULL,
    account_code       text NOT NULL,                  -- chart of accounts per entity (country pack)
    party_type         text,                           -- CLIENT | INSURER | BANK | TAX_AUTHORITY
    party_id           uuid,
    source_type        text NOT NULL,                  -- DEBIT_NOTE | RECEIPT | REMITTANCE | ...
    source_id          uuid NOT NULL,
    currency           char(3) NOT NULL,
    amount_txn         numeric(19,4) NOT NULL,         -- signed: debit +, credit -
    amount_functional  numeric(19,4) NOT NULL,
    amount_group       numeric(19,4) NOT NULL,
    fx_rate_id         uuid,
    posted_at          timestamptz NOT NULL,
    accounting_date    date NOT NULL
) PARTITION BY RANGE (accounting_date);
```

**Illustrative postings** (net remittance model; the actual accounts and tax treatment come from each country pack and finance sign-off). A policy with gross premium 10,000, 9% tax on premium, 15% brokerage and 9% tax on brokerage:

| Step | Debit | Credit | Amount |
| --- | --- | --- | --- |
| 1. Debit note issued | Client receivable | Insurer payable | 10,900 |
| 2. Brokerage recognised | Insurer payable | Brokerage income | 1,500 |
| | Insurer payable | Tax payable on brokerage | 135 |
| 3. Client pays into premium account | Premium bank (segregated) | Client receivable | 10,900 |
| 4. Net remittance to insurer | Insurer payable | Premium bank (segregated) | 9,265 |
| 5. Brokerage transferred out when rules allow | Operating bank | Premium bank (segregated) | 1,635 |

Balances (client outstanding, insurer payable, unremitted premium, earned brokerage) are **derived from the ledger**, which makes the three-way reconciliation (provider settlement, bank statement, ledger) a query.

### 10.6 Supporting stores

| Store | Use |
| --- | --- |
| ElastiCache for Valkey | HybridCache L2 for master data, permission sets, country packs; idempotency keys; rate-limit counters; SignalR backplane |
| PostgreSQL full-text + `pg_trgm` | Client, policy and claim search in Latin-script countries |
| Amazon OpenSearch Service (optional per cell) | Search for Japanese, Korean, Chinese and Thai text with language analyzers, fed from events |
| pgvector in Aurora | Embeddings for document and wording search (AI module) |
| S3 data lake + Glue + Athena; Redshift Serverless | Group analytics on permitted extracts |

### 10.7 Data lifecycle

```mermaid
flowchart LR
    A["Create<br/>(validated, audited)"] --> B["Active<br/>Aurora + S3 Standard"]
    B --> C["Closed<br/>policy or claim ended"]
    C --> D["Archive<br/>S3 Glacier Instant /<br/>Deep Archive,<br/>Object Lock retained"]
    D --> E["Retention ends<br/>(country pack)"]
    E --> F["Anonymise personal data,<br/>keep financial aggregates"]
    E --> G["Delete documents<br/>after lock expiry"]
```

---

## 11. Key business flows

### 11.1 Quote to bind to policy issue

```mermaid
sequenceDiagram
    autonumber
    actor BE as Broking Executive
    participant UI as React SPA
    participant GW as gateway-bff
    participant PL as Placement module
    participant CRM as Client & CRM
    participant WK as worker
    participant INS as Insurer adapters
    participant AI as AI gateway (Bedrock)
    participant PA as Policy module
    participant ACC as Accounting module
    participant DOC as Documents

    BE->>UI: Create submission for client risk
    UI->>GW: POST /api/v1/submissions
    GW->>PL: Command (user, entity, locale)
    PL->>CRM: IsKycValid(clientId) via Contracts
    CRM-->>PL: Valid
    PL-->>UI: 201 Submission created
    BE->>UI: Approach market (3 insurers)
    PL->>WK: SubmissionSentToMarket (outbox)
    WK->>DOC: Render placement slip (QuestPDF)
    WK->>INS: Send via API / SFTP / email
    INS-->>WK: Quotes back (API or email with PDF)
    WK->>AI: Extract quote fields (Textract + Claude)
    AI-->>WK: Structured quote with confidence
    WK->>PL: QuoteReceived (draft, needs confirmation)
    BE->>UI: Confirm values, compare quotes, select panel
    UI->>GW: POST /api/v1/placements/{id}/bind (Idempotency-Key)
    GW->>PL: Bind (maker-checker if above limit)
    PL-->>PA: PlacementBound (outbox → SQS)
    PA->>PA: Create Policy + Version 1
    PA-->>ACC: PolicyIssued
    ACC->>ACC: Debit note, tax lines, journal postings
    ACC-->>DOC: DebitNoteIssued
    DOC->>DOC: Render schedule + debit note, store in S3 (Object Lock)
    DOC-->>BE: In-app notification: documents ready
```

### 11.2 Endorsement with approval

```mermaid
sequenceDiagram
    autonumber
    actor AM as Account Manager
    actor AP as Approver
    participant PA as Policy module
    participant WF as Elsa workflow
    participant ACC as Accounting
    participant N as Notifications

    AM->>PA: Request endorsement (add location, +premium)
    PA->>PA: Validate (within policy period, product rules)
    PA->>WF: Start EndorsementApproval (amount, limit)
    WF->>N: Task to approver (in-app + email)
    AP->>WF: Approve (re-authentication required)
    WF->>WF: Check segregation of duties (requester ≠ approver)
    WF->>PA: Approved
    PA->>PA: New PolicyVersion (effective-dated)
    PA-->>ACC: EndorsementApproved (additional premium)
    ACC->>ACC: Additional debit note and postings
```

### 11.3 Premium receipt to insurer remittance

```mermaid
sequenceDiagram
    autonumber
    participant BANK as Bank / PSP
    participant PAY as Payments module
    participant ACC as Accounting
    participant CC as Credit Control
    actor AE as Accounts Executive
    actor FA as Finance Approver
    participant SAN as Sanctions screening
    participant ERP as Entity ERP

    BANK->>PAY: Webhook / virtual account credit / camt.053 file
    PAY->>PAY: Verify signature, confirm with provider API, dedupe
    PAY-->>ACC: PaymentReceived
    ACC->>ACC: Auto-match by virtual account or reference, else queue for manual allocation
    ACC-->>CC: ReceiptAllocated (update ageing)
    AE->>ACC: Prepare remittance batch for insurer
    ACC->>FA: Maker-checker approval (dual above threshold)
    FA->>ACC: Approve
    ACC-->>PAY: RemittanceApproved
    PAY->>SAN: Screen payee
    SAN-->>PAY: Clear
    PAY->>BANK: Payout via bank API / pain.001 file
    BANK-->>PAY: Status report (pain.002)
    PAY-->>ACC: PayoutCompleted
    ACC->>ERP: Journal export (daily)
```

### 11.4 Renewal cycle (background)

```mermaid
sequenceDiagram
    autonumber
    participant SCH as Hangfire (entity time zone)
    participant PA as Policy module
    participant PL as Placement
    participant N as Notifications
    participant AI as AI gateway

    SCH->>PA: Daily 02:00 local: find policies expiring in 90/60/30 days
    PA-->>PL: RenewalDue (batch, idempotent per policy and cycle)
    PL->>PL: Create renewal submission (copy risk, prior terms)
    PL->>AI: Renewal risk score and coverage gap hints (optional)
    PL->>N: Task to account manager + renewal notice to client
    Note over SCH,N: Target: monthly renewal batch under 30 minutes per entity
```

---

## 12. API and integration architecture

### 12.1 API standards

| Topic | Standard |
| --- | --- |
| Style | Resource-oriented REST, JSON, OpenAPI 3.1 generated by ASP.NET Core; browsed with Scalar |
| Versioning | URL versioning `/api/v1/...` via Asp.Versioning; breaking changes only in a new version; old version kept 12 months for partners |
| Errors | RFC 9457 Problem Details with a stable `code` per business error and a `traceId` |
| Context | Entity and locale from the token; `X-Entity-Id` header selects the working entity for multi-entity users and is checked against the token |
| Idempotency | `Idempotency-Key` header required on money-moving POSTs; stored with the response hash for 24 h |
| Concurrency | `ETag` / `If-Match` for optimistic concurrency on updates |
| Lists | Cursor pagination, filter and sort parameters, maximum page size; large exports as async jobs (`202 Accepted` + job resource) |
| Rate limits | ASP.NET Core rate limiter per user and per partner; API Gateway usage plans for partners |
| Client generation | Orval generates TanStack Query hooks and Zod schemas for the SPA |

### 12.2 Representative endpoints

| Module | Endpoints |
| --- | --- |
| Client & CRM | `GET/POST /clients`, `GET /clients/{id}`, `POST /clients/{id}/kyc`, `GET /client-groups/{id}/portfolio` |
| Placement | `POST /submissions`, `POST /submissions/{id}/market-approach`, `POST /submissions/{id}/quotes`, `POST /placements/{id}/bind` |
| Policy | `GET /policies/{id}?asOf=2027-03-31`, `POST /policies/{id}/endorsements`, `POST /policies/{id}/cancel`, `GET /renewals?dueWithin=60d` |
| Claims | `POST /claims`, `POST /claims/{id}/events`, `POST /claims/{id}/payments` |
| Accounting | `GET /debit-notes`, `POST /receipts`, `POST /receipts/{id}/allocations`, `POST /remittances`, `POST /remittances/{id}/approve` |
| Payments | `POST /payment-links`, `POST /webhooks/{provider}` (partner-facing), `POST /bank-statements/import` |
| Documents | `POST /documents` (upload), `GET /documents/{id}/link` (presigned URL), `POST /documents/render` |
| Platform | `GET /me`, `GET /approvals/inbox`, `GET /audit?recordType=&recordId=` |

### 12.3 Event-driven integration

```mermaid
flowchart LR
    subgraph TX["One database transaction"]
        H["Command handler"] --> DB[("Module tables")]
        H --> AU[("audit_entry")]
        H --> OB[("outbox")]
    end
    OB --> R["Outbox relay<br/>(Wolverine, in worker)"]
    R --> SNS["SNS topic per event type"]
    SNS --> Q1["SQS: accounting.policy-issued"]
    SNS --> Q2["SQS: claims.policy-issued"]
    SNS --> Q3["SQS: reporting.policy-issued"]
    Q1 --> C1["Accounting handler<br/>(inbox dedupe)"]
    Q2 --> C2["Claims handler"]
    Q3 --> C3["Reporting projection"]
    Q1 -. "after N retries" .-> DLQ["DLQ + alarm"]
    R --> EB["EventBridge (cell bus)<br/>cross-cell allow-list, data lake"]
```

**Delivery guarantees:** the outbox gives at-least-once publishing; every consumer keeps an **inbox table** of processed message IDs, so handling is effectively exactly-once. Ordering is per aggregate (message group ID = aggregate ID on SQS FIFO queues for ledger-affecting events; standard queues elsewhere).

**Event envelope** (CloudEvents-style):

```json
{
  "id": "0193f2a8-7c1e-7b3a-9f10-2b6c4d1e9a77",
  "type": "policy.policy-issued.v1",
  "source": "cell-sg/policy",
  "time": "2027-04-01T03:15:22Z",
  "entityId": "b7f6...-sg",
  "correlationId": "c-8d1e...",
  "causationId": "0193f2a8-...",
  "dataSchema": "schemas/policy/policy-issued/v1.json",
  "data": { "policyId": "...", "versionNo": 1, "clientId": "...", "currency": "SGD", "grossPremium": "10000.00" }
}
```

Event schemas are versioned JSON Schemas in the repo, checked in CI for backward compatibility.

### 12.4 Integration catalogue

| Partner | Pattern | Technology | Notes |
| --- | --- | --- | --- |
| Insurers with APIs | Sync request/response + webhooks | Typed `HttpClient` adapter per insurer behind `IInsurerGateway`, Polly v8 resilience, Pact contract tests | ACORD-aligned internal contracts |
| Insurers without APIs | File exchange | AWS Transfer Family SFTP → S3 → Lambda parser → SQS → worker | CSV, Excel, fixed-width; per-insurer mapping config |
| Insurers by email | Inbound email | SES inbound → S3 → AI triage → attach to policy or claim | Staff confirm |
| Payment providers | Hosted checkout, webhooks | `IPaymentProvider` adapters: Adyen, Stripe, 2C2P, Xendit, Razorpay | No card data stored (out of PCI DSS scope) |
| Banks | APIs, host-to-host | ISO 20022 `pain.001` / `pain.002`, `camt.053`, MT940; mTLS | Virtual accounts for auto-matching |
| ERPs | Outbound journals | ERP adapter per entity (API or nightly file) | Each entity's GL stays in its ERP |
| Directories | OIDC federation | Cognito ↔ Entra ID / Okta / AD FS | Joiners and leavers handled by each country's IT |
| Messaging | Outbound | SES (email), AWS End User Messaging (SMS, WhatsApp) | Sender IDs per country |
| E-signature | API + webhooks | Docusign / Acrobat Sign; Singpass, Aadhaar eSign | PAdES on PDFs |
| Sanctions | Sync API | World-Check / Dow Jones | Before every payout and at onboarding |
| Microsoft 365 | API | Microsoft Graph | Optional co-editing; final copies always to S3 |

---

## 13. Security architecture

### 13.1 Authentication flow (BFF)

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant SPA as React SPA
    participant BFF as gateway-bff
    participant COG as Cognito (cell)
    participant IDP as Country IdP (Entra ID / Okta)
    participant API as api

    U->>SPA: Open app
    SPA->>BFF: GET /bff/user (no session)
    BFF-->>SPA: 401
    SPA->>BFF: GET /bff/login
    BFF->>COG: OIDC authorize (code + PKCE)
    COG->>IDP: Federated sign-in
    IDP-->>COG: Assertion (after MFA / passkey)
    COG-->>BFF: Authorization code
    BFF->>COG: Exchange code for tokens
    BFF-->>SPA: Set-Cookie: __Host-session (HttpOnly, Secure, SameSite=Strict)
    SPA->>BFF: GET /api/v1/... (cookie + anti-forgery header)
    BFF->>API: Forward with access token (5 to 15 min JWT)
    API->>API: Validate JWT, load permissions (cached), set RLS context
    API-->>SPA: Response
```

Tokens never reach the browser. Refresh happens in the BFF. Approving payments or changing permissions triggers step-up re-authentication.

### 13.2 Authorization model

```mermaid
flowchart LR
    T["Token claims:<br/>user, entities, roles"] --> P["Permission set<br/>(from DB, cached)"]
    P --> R["RBAC:<br/>role → permissions"]
    P --> A["ABAC:<br/>entity, branch, line of business,<br/>portfolio, approval limit"]
    R & A --> D{"ASP.NET Core<br/>policy decision"}
    D --> MC["Maker-checker and<br/>segregation of duties rules"]
    D --> RLS["PostgreSQL RLS<br/>(entity)"]
    D --> QF["EF Core query filters<br/>(branch, portfolio)"]
```

- **Roles:** Broking Executive, Account Manager, Claims Handler, Accounts Executive, Finance Approver, Branch Manager, Country Head, Regional Head, Compliance, Admin, Auditor (read-only).
- **Attributes:** legal entity, branch, line of business, client portfolio, approval limit in local currency.
- **Maker-checker** on financial and master-data changes, enforced in the application layer; **segregation of duties** rules such as "creator cannot approve".
- **Amazon Verified Permissions** (Cedar) is the alternate if rules become very dynamic or need review by non-developers.
- **Quarterly access reviews** are one report per entity from the Platform module.

### 13.3 Data protection

| Data class | Examples | Protection |
| --- | --- | --- |
| Restricted | National IDs, bank account numbers, health data (group medical) | Application-level envelope encryption with KMS data keys; masked in UI by default (reveal is permissioned and audited); never logged |
| Confidential | Client names, policy terms, premiums, claims | Encrypted at rest with cell KMS keys; RLS; access logged for sensitive records |
| Internal | Master data, templates | Encrypted at rest |
| Public | SPA bundle | Integrity via CloudFront, CSP and subresource integrity |

Encryption in transit: TLS 1.3 preferred, TLS 1.2 minimum, HSTS. Keys: customer-managed per cell and data class, rotation enabled; AWS CloudHSM or an external key store only where a regulator requires keys outside AWS.

### 13.4 Threat model summary (STRIDE)

| Threat | Example | Main controls |
| --- | --- | --- |
| **Spoofing** | Stolen staff credentials | SSO with MFA / passkeys, adaptive authentication, session limits, GuardDuty anomaly detection |
| **Tampering** | Altered payee bank details before remittance | Maker-checker on payee master data, step-up auth, sanctions screening, audit trail, immutable ledger |
| **Repudiation** | "I did not approve that refund" | Signed-in identity on every action, append-only audit in the same transaction, CloudTrail |
| **Information disclosure** | Malaysia user reads Australian records; PII in logs | RLS, ABAC, Serilog masking, Macie on S3, presigned URLs with short expiry |
| **Denial of service** | Bot floods the login endpoint | CloudFront, WAF rate rules, Shield Advanced, ASP.NET Core rate limiter |
| **Elevation of privilege** | Admin grants themselves approver rights | Permission changes need a second admin, IAM Identity Center for engineers, no standing production access (break-glass with approval) |
| **Supply chain** *(addition)* | Compromised NuGet or npm package | Dependabot, SCA gate, SBOM (CycloneDX) per build, signed images, pinned base images |
| **AI-specific** *(addition)* | Prompt injection via an insurer email | Bedrock Guardrails, tool permissions equal to the user's, human confirmation of every extracted value |

### 13.5 Secure software supply chain

Additions to the tech stack doc that are now standard practice:

- **SBOM** (CycloneDX) generated per build and stored with the release.
- **Build provenance** with GitHub artifact attestations; container images signed (AWS Signer or Sigstore cosign) and verified before deployment.
- **Policy as code** for Terraform (Trivy config scanning or Checkov) and for Kubernetes-style task definitions; failing policies block the merge.
- Minimal, pinned base images (Microsoft's chiseled .NET images on ARM64), rebuilt weekly.

### 13.6 Regulatory control mapping

| Requirement (examples) | Where it is met |
| --- | --- |
| Named accounts, MFA, least privilege, access reviews (MAS TRM, APRA CPS 234, IRDAI, RMiT) | Cognito federation, ABAC, access review report |
| Data residency and cross-border rules (DPDP, PIPA, PDP Law, APPI and others) | Cells, SCPs, regional KMS and Cognito, controlled group extracts |
| Logs kept in-country for 180 days (CERT-In, India) | In-region CloudWatch and S3 retention per country pack |
| Incident reporting within tight deadlines (for example 6 hours for CERT-In) | Security Hub findings → Incident Manager runbooks per country |
| Tested business continuity (APRA CPS 230, MAS, BNM) | Quarterly restore tests, yearly failover drill, measured RPO/RTO |
| Material outsourcing notification (MAS, APRA, BNM, OJK) | Compliance workstream before each country's cutover; AWS Artifact evidence |
| Tamper-proof records | S3 Object Lock, Backup Vault Lock, immutable ledger |

---

## 14. Observability and audit

```mermaid
flowchart LR
    subgraph App["ECS tasks and Lambda"]
        SL["Serilog JSON logs<br/>(PII masking enricher)"]
        OT["OpenTelemetry SDK<br/>traces + metrics"]
    end
    ADOT["ADOT collector<br/>(sidecar)"]
    CWL["CloudWatch Logs"]
    XR["X-Ray / Application Signals"]
    AMP["Managed Prometheus"]
    AMG["Managed Grafana<br/>per cell + regional ops view"]
    ALM["CloudWatch alarms"]
    SNS["SNS"]
    ONC["Incident Manager / PagerDuty,<br/>Teams / Slack"]
    S3A[("S3 log archive<br/>per country retention")]

    SL --> CWL
    OT --> ADOT --> XR & AMP
    CWL --> AMG
    XR --> AMG
    AMP --> AMG
    CWL --> S3A
    CWL & AMP --> ALM --> SNS --> ONC
```

| Signal | What we watch |
| --- | --- |
| Golden signals | Request rate, error rate, p95/p99 latency per endpoint and per cell |
| Business signals | Policies bound per hour, unallocated receipts, failed webhooks, remittances awaiting approval, stuck renewal batches |
| Messaging | Queue depth, age of oldest message, DLQ count, outbox lag |
| Database | CPU, connections, RDS Proxy pinning, slow queries, replica lag |
| Security | Failed logins, permission changes, GuardDuty and Security Hub findings |
| Synthetic | CloudWatch Synthetics canaries for login and key screens in each cell |

Every log line and span carries `correlationId`, `userId`, `entityId`, `module`, `cell` and `environment`. Trace sampling keeps 10% of normal traffic and 100% of errors. The **business audit trail** is separate from technical logs: it lives in Aurora (`audit` schema) and is exported to S3 with Object Lock for long-term retention.

**Service level objectives (per cell, business hours):**

| SLO | Target | Error budget per month |
| --- | --- | --- |
| Availability of core APIs | 99.9% | About 43 minutes |
| Read API latency | 95% under 300 ms | – |
| Payment webhook processing | 99.9% within 2 minutes | – |
| Outbox delivery lag | 99% under 30 s | – |

---

## 15. Performance, scalability and capacity

### 15.1 Caching strategy

| Data | Cache | Invalidation |
| --- | --- | --- |
| Master data, country packs, tax rules | HybridCache (in-memory L1 + Valkey L2), output caching on GET endpoints | `MasterDataChanged` event clears tagged entries |
| Permission sets | HybridCache, 5 minutes | `PermissionsChanged` event |
| Reference lists in the SPA | TanStack Query with long stale times | ETag revalidation |
| Records being edited | Not cached; ETag for concurrency | – |

### 15.2 Scaling model

- **api** scales on CPU and request count (target tracking); **worker** scales on SQS queue depth; **scheduler** is fixed at two tasks (Hangfire distributed locks).
- Aurora readers serve reports and heavy lists; RDS Proxy pools connections across scaling tasks.
- Non-production scales to zero at night in each time zone; Aurora Serverless v2 for non-prod and small cells.

### 15.3 Indicative starting sizes per cell

Starting points to refine with k6 tests and discovery data (peak legacy users × 2).

| Component | Small cell (for example NZ, Taiwan) | Medium cell (for example Singapore hub, India, Australia) |
| --- | --- | --- |
| gateway-bff | 2 tasks × 0.5 vCPU / 1 GB | 2–4 tasks × 0.5 vCPU / 1 GB |
| api | 2 tasks × 1 vCPU / 2 GB | 3–8 tasks × 1 vCPU / 2 GB |
| worker | 1–2 tasks × 1 vCPU / 2 GB | 2–6 tasks × 1 vCPU / 2 GB |
| scheduler | 2 tasks × 0.5 vCPU / 1 GB | 2 tasks × 1 vCPU / 2 GB |
| Database | RDS for PostgreSQL Multi-AZ or Aurora Serverless v2 | Aurora PostgreSQL, Graviton memory-optimised writer + 1–2 readers |
| Cache | ElastiCache Serverless for Valkey | Valkey cluster, 2 nodes Multi-AZ |

### 15.4 Performance engineering

- k6 scripts for the top 10 flows run in CI against a production-sized, masked test database, from load generators in several APAC regions.
- BenchmarkDotNet on premium, tax and brokerage calculation hot paths.
- EXPLAIN plan reviews for new queries on large tables; Dapper projections for lists; no N+1 queries (EF Core logging in tests fails on query count thresholds).
- Frontend: code-split per module, grid virtualisation, prefetch on hover, bundle size budget in CI.

---

## 16. Resilience, backup and disaster recovery

### 16.1 Failure modes

| Failure | Effect | Handling |
| --- | --- | --- |
| One task crashes | None visible | ECS replaces it; ALB health checks (`/health/ready`) |
| One Availability Zone fails | Brief errors | Multi-AZ tasks, Aurora failover under a minute, Valkey failover |
| Insurer API down | Quotes delayed | Polly retries with backoff, circuit breaker, queue and retry later, user sees "pending at insurer" |
| Payment provider webhook lost | Receipt not auto-posted | Scheduled reconciliation polls the provider and the bank statement |
| Queue consumer bug | Messages pile up | DLQ, alarm, replay tool after fix; outbox keeps the source of truth |
| Bad deployment | Errors after release | Blue/green with automatic rollback on alarms; feature flags (AppConfig) as kill switches |
| Region failure (two-region countries) | Cell unavailable | Promote Aurora Global Database secondary in the in-country DR region, deploy from Terraform, switch DNS |
| Region failure (single-region countries) | Cell unavailable | Restore from backups in another region only if the law allows; otherwise wait for region recovery within agreed RTO (documented risk accepted by the country) |
| Ransomware or compromised admin | Data deletion attempt | Backup Vault Lock in a separate backup account, S3 Object Lock, no standing admin access |

### 16.2 Recovery targets

| Tier | Components | RPO | RTO |
| --- | --- | --- | --- |
| Tier 1 | Ledger, policies, receipts, remittances | Under 1 minute (Global Database), else 5 minutes (PITR) | 1 to 4 hours |
| Tier 1 | Issued documents | Zero (versioning, Object Lock, replication where allowed) | 1 to 4 hours |
| Tier 2 | Workflows, notifications, search indexes | Minutes | 4 hours (rebuild from events) |
| Tier 3 | Cache, reporting projections | Rebuildable | Hours |

**DR practice:** one runbook per cell; restore test every quarter; full failover drill every year; measured RPO/RTO recorded for regulators.

---

## 17. DevOps and platform engineering

### 17.1 Pipeline

```mermaid
flowchart LR
    PR["Pull request"] --> B["Build .NET + web<br/>(ARM64 image)"]
    B --> T1["Unit, architecture,<br/>component tests"]
    T1 --> T2["Integration tests<br/>(Testcontainers)"]
    T2 --> S["SAST (SonarQube, CodeQL),<br/>SCA, Trivy, IaC policy"]
    S --> PV["Ephemeral preview env<br/>(dev region)"]
    PV --> M["Merge to main"]
    M --> SIGN["SBOM, sign image,<br/>push to ECR (replicated)"]
    SIGN --> D1["Deploy Test<br/>+ Playwright, ZAP, k6"]
    D1 --> D2["Deploy UAT<br/>+ parity tests gate"]
    D2 --> D3["Pre-prod<br/>(prod-like data, masked)"]
    D3 --> CAB{"Release approval"}
    CAB --> P1["Prod: smallest cell first<br/>blue/green"]
    P1 --> P2["Prod: remaining cells<br/>in waves"]
```

### 17.2 Practices

| Area | Practice |
| --- | --- |
| Branching | Trunk-based development, short-lived branches, feature flags for unfinished work |
| Credentials | GitHub Actions OIDC to AWS; no long-lived keys |
| Infrastructure | Terraform module `cell` takes country variables; a new country is a new `live/<country>` folder |
| Database changes | EF Core migration bundles generated as SQL, reviewed, run by the pipeline per cell; expand-and-contract for zero-downtime changes |
| Releases | Every two weeks per cell in waves; hotfix path with the same gates |
| Environments | Dev, Test, UAT, Pre-prod, Prod per cell; preview environments per pull request |
| Developer experience | `dotnet run` on the Aspire AppHost starts the whole platform locally with dashboards |
| Cost (FinOps) | AWS Budgets and Cost Anomaly Detection per account, cost allocation tags (`cell`, `module`, `env`), Compute Savings Plans, Graviton, Fargate Spot, scheduled shutdown of non-prod |

---

## 18. AI architecture

AI is an **optional Platform sub-module (AI gateway)** behind an internal interface (`Microsoft.Extensions.AI` abstractions over the AWS SDK for Bedrock). No business module calls a model directly.

```mermaid
flowchart LR
    MOD["Business modules"] --> GWAI["AI gateway<br/>(Platform module)"]
    GWAI --> POL{"Residency policy<br/>per cell"}
    POL -->|"in-region"| BR["Amazon Bedrock<br/>Claude and other models"]
    POL -->|"documents"| TX["Amazon Textract"]
    GWAI --> GR["Bedrock Guardrails<br/>PII redaction, denied topics"]
    GWAI --> VEC[("pgvector / Bedrock<br/>Knowledge Bases")]
    GWAI --> LOG[("Prompt and output log,<br/>evaluation sets")]
    BR --> HITL["Staff confirm every<br/>extracted value"]
```

| Use case | Phase | Pattern |
| --- | --- | --- |
| Document extraction (quotes, schedules, endorsements, claim bills) | 1 | Textract + Claude structured output → draft record → human confirmation |
| Email triage and attach to policy or claim | 1 | Classification with a low-cost model |
| Quote and wording comparison | 2 | Side-by-side summary with citations to source pages |
| Policy and wording Q&A for staff | 2 | Retrieval-augmented generation over the broker's own documents |
| Letter drafting and translation | 2 | Template + model draft, staff review |
| Renewal risk and coverage gap insights | 3 | Analytics features from the data lake + model explanation |
| Assistant that performs tasks (addition) | 3 | Agent calls platform APIs with the user's own permissions, every write needs explicit user confirmation, full audit |

**Guard rails:** models only see data the user can see; prompts and outputs are logged in the cell; evaluation sets per use case run in CI when prompts or models change; each country's compliance team signs off the model and region before go-live.

---

## 19. Migration architecture and roadmap

### 19.1 Strangler Fig on two axes

1. **By surface:** `gateway-bff` (YARP) fronts both the new API and a thin legacy service facade, so integrations and the new UI move route by route without partners noticing.
2. **By country:** each country cuts over as a whole (all its users and data) once the module set it needs is ready. The smallest country goes first. Other countries keep using the legacy system until their wave.

Country-level cutover avoids long periods of two systems writing the same data. Where a large country needs module-by-module coexistence, the **single-writer rule** applies: each data set has exactly one system that writes it, and the other side gets a one-way copy (AWS DMS CDC from Oracle to Aurora before cutover, or from Aurora back to Oracle for legacy reports after cutover).

```mermaid
flowchart LR
    subgraph Before["Before cutover (per country)"]
        W1["WinForms via Citrix"] --> O1[("Oracle")]
        O1 -- "DMS full load + CDC" --> A1[("Aurora (shadow)")]
        A1 --> PT["Parity and<br/>reconciliation checks"]
    end
    subgraph Cutover["Cutover weekend"]
        F["Freeze legacy writes"] --> L["Final CDC sync,<br/>row counts and checksums<br/>on financial tables"] --> S["Switch users and<br/>integrations (YARP routes,<br/>DNS, Citrix access removed)"]
    end
    subgraph After["After cutover"]
        W2["React SPA"] --> A2[("Aurora (system of record)")]
        O2[("Oracle read-only<br/>archive, then retired")]
    end
    Before --> Cutover --> After
```

### 19.2 Code migration approach

| Legacy asset | Approach |
| --- | --- |
| Business rules in C# (.NET Framework) | Port to .NET 10 with AWS Transform for .NET and AI coding assistants; move into Domain layers; prove with characterization tests |
| Rules in WinForms code-behind | Extract into domain services; rebuild screens in React with matching keyboard flows |
| PL/SQL packages | Convert with AWS DMS Schema Conversion or Ora2Pg; move business logic into C#; keep only set-based data logic in SQL |
| Crystal Reports and SQL extracts | Inventory, retire unused, rebuild in Bold Reports / QuickSight / code |
| Oracle schema | Redesign per module (not 1:1), with a mapping layer in the migration pipeline |

### 19.3 Parity testing

A **parity harness** replays thousands of historical policies, endorsements, cancellations and receipts through both systems and compares premium, tax, brokerage, refund and ledger outputs using Verify snapshot tests. A module cannot be deployed to UAT for a country until its parity suite passes for that country's data.

### 19.4 Indicative roadmap

Durations are indicative and depend on discovery findings and team size.

```mermaid
gantt
    title Indicative modernisation roadmap
    dateFormat YYYY-MM-DD
    axisFormat %b %Y

    section Phase 0 Discovery
    Discovery, rules and report inventory, ADRs        :p0, 2027-01-04, 2027-03-31
    section Phase 1 Foundations
    Landing zone, network, CI/CD, Terraform cell        :p1a, 2027-03-01, 2027-05-31
    Platform module - identity, audit, docs, workflow   :p1b, 2027-04-01, 2027-07-31
    Master Data and country pack engine                 :p1c, 2027-05-01, 2027-07-31
    section Phase 2 Core modules
    Client and CRM, Placement, Policy                   :p2a, 2027-07-01, 2027-12-31
    Ledger, Brokerage, Payments, Credit Control         :p2b, 2027-09-01, 2028-03-31
    Claims and Reporting                                :p2c, 2028-01-01, 2028-04-30
    Parity harness and data migration pipeline          :p2d, 2027-08-01, 2028-03-31
    section Phase 3 Country waves
    Pilot - smallest country                            :p3a, 2028-04-01, 2028-06-30
    Wave 2 - Singapore hub countries                    :p3b, 2028-07-01, 2028-10-31
    Wave 3 - India and Australia cells                  :p3c, 2028-10-01, 2029-02-28
    Wave 4 - remaining countries                        :p3d, 2029-02-01, 2029-07-31
    section Phase 4 Retire and optimise
    Citrix and Oracle decommission per country          :p4a, 2028-07-01, 2029-08-31
    AI phases 2 and 3, .NET 12 LTS upgrade              :p4b, 2028-06-01, 2029-05-31
```

---

## 20. Team topology and governance

### 20.1 Teams

| Team | Type | Owns |
| --- | --- | --- |
| Broking team | Stream-aligned | Client & CRM, Placement, Policy |
| Finance team | Stream-aligned | Accounting, Brokerage, Credit Control, Payments |
| Claims and Reporting team | Stream-aligned | Claims, Reporting, regulator returns |
| Platform team | Platform | Platform module, landing zone, Terraform, CI/CD, observability, developer experience |
| Migration and data team | Complicated subsystem | Oracle conversion, DMS pipelines, parity harness, cutover runbooks |
| Architecture, security and QA | Enabling | ADRs, fitness functions, threat models, test strategy, performance |

Each country has a **country lead** (business) and a **compliance contact** who sign off the country pack, residency setup and cutover.

### 20.2 Governance

- **ADRs** in `docs/adr` for every significant decision (the 14 in the [tech stack doc](Target-Tech-Stack.md#architecture-decisions-to-record-as-adrs) are the first set).
- **Architecture review** every two weeks for new ADRs, cross-module contracts and event schemas.
- **Fitness functions** in CI (section 7.3) enforce boundaries automatically.
- **Definition of done** includes: tests at the right level, OpenAPI updated, audit and authorization covered, dashboards and alarms for new flows, runbook updated, i18n strings added, accessibility check passed.
- **Yearly LTS review:** plan the .NET 12 LTS move (expected November 2027), PostgreSQL major upgrades, React and dependency upgrades as routine work.

---

## 21. Risks and mitigations

| # | Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- | --- |
| 1 | Hidden business rules in WinForms and PL/SQL are missed | High | High | Rules catalogue, characterization tests on real historical data, parity gate per module and country |
| 2 | Regulator objects to cloud outsourcing or residency setup | Medium | High | Early engagement, notifications before material moves, AWS Artifact evidence, cells designed for strict residency |
| 3 | Financial reconciliation breaks at cutover | Medium | High | DMS CDC, checksums on financial tables per entity, dress rehearsals, rollback plan with legacy kept read-write until sign-off |
| 4 | Users reject the web UI as slower than WinForms | Medium | High | Keyboard parity, dense grids, user champions per country, performance budgets, early usability tests |
| 5 | AWS service not yet available in an opt-in region | Medium | Medium | Service availability check per region before committing; fallbacks listed per service (for example OpenSearch, Bedrock) |
| 6 | Modular monolith boundaries erode over time | Medium | Medium | Architecture tests, database roles per module, contract reviews |
| 7 | Commercial licence changes in open-source libraries (as with MediatR, AutoMapper, MassTransit) | Medium | Low | Prefer MIT-licensed choices (Wolverine, Mapperly), track licences in the SBOM, budget for paid tiers |
| 8 | Key person dependency on legacy knowledge | High | Medium | Pair legacy experts with new teams, record rules in the catalogue, AI-assisted code explanation |
| 9 | Cost overrun from many cells | Medium | Medium | Start with 2 to 3 cells, Serverless v2 and RDS for small cells, FinOps tags and budgets per cell |
| 10 | AI extraction errors enter records | Medium | Medium | Human confirmation of every value, confidence thresholds, evaluation sets, audit of AI-sourced fields |

---

## 22. Appendices

### 22.1 ADR template

```markdown
# ADR-NNN: <decision title>

- Status: Proposed | Accepted | Superseded by ADR-MMM
- Date: YYYY-MM-DD
- Deciders: <names / roles>

## Context
<forces, constraints, requirements>

## Decision
<what we chose>

## Alternatives considered
<option, pros, cons, why not>

## Consequences
<positive, negative, follow-up work, fitness function to enforce it>
```

### 22.2 Glossary

| Term | Meaning |
| --- | --- |
| Bordereau (pl. bordereaux) | Periodic schedule of policies, premiums or claims exchanged between broker and insurer |
| Brokerage | Commission an insurer pays the broker, usually a percentage of premium |
| Cell | A complete, independent deployment of the platform in one AWS region |
| Co-insurance | One risk shared by several insurers, each taking a percentage share |
| Country pack | Versioned configuration bundle for one legal entity (tax, locale, numbering, templates, rules) |
| Cover note | Temporary evidence of cover before the policy document is issued |
| Debit note / credit note | Broker's invoice to the client for premium / document reducing it (for example a refund) |
| Endorsement | A change to a policy during its period |
| Maker-checker | One user prepares a change, a different user approves it |
| Net remittance | Paying the insurer the premium minus brokerage the broker keeps |
| Placement slip | Document describing the risk and terms sent to insurers to obtain quotes and lines |
| Premium payment warranty | Condition that premium must be paid within a set period or cover may lapse |
| Segregated (client or insurer) money account | Bank account holding premium on its way to insurers, kept separate from the broker's own money |
| Strangler Fig | Migration pattern where new parts gradually replace the old system behind a routing layer |

### 22.3 Traceability to the tech stack document

| Tech stack section | Architecture sections |
| --- | --- |
| Summary and guiding principles | 1, 3 |
| Running across APAC countries | 8, 9.1, 13.6 |
| Architecture style and backend frameworks | 5, 6, 7 |
| UI and frontend | 6, 7.2, 15.4 |
| API, middleware and integration | 7.1, 12 |
| Authentication and authorization | 13.1, 13.2 |
| Validation and business rules | 5.3, 7.1, 10.3 |
| Security | 9.2, 13 |
| Data model and databases | 10 |
| Document generation, storage and sharing | 6, 9.3, 10.7, 12.4 |
| Payments and finance | 10.5, 11.3, 12.4 |
| Logging, monitoring and auditing | 14 |
| Performance, caching and background jobs | 11.4, 15 |
| Reporting and analytics | 8.3, 10.6 |
| Hosting, DevOps, backup and DR | 9, 16, 17 |
| Testing and quality | 7.3, 17.1, 19.3 |
| AI features | 18 |
| Industry references and decision log | 20.2, 22.1 |
