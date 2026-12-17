# Technical Architecture: Travel Management CRM (multi-tenant SaaS)

| | |
| --- | --- |
| **Status** | Draft for architecture review |
| **Date** | December 2026 |
| **Based on** | [Target tech stack](Target-Tech-Stack.md) (by layer: [Tech stack by layer](Tech-Stack-by-Layer.md)), [product plan](Plan.md), [OpenAPI spec](openapi.yaml), [database schema](schema.sql) |
| **Scope** | A SaaS CRM for travel agencies: leads, customers, itineraries and quotes, bookings with suppliers, invoices and payments, partners and vendors, offers, communication, reporting and AI |

> All diagrams, in PNG and SVG, are in the [diagram gallery](diagrams/README.md).

---

## Contents

1. [Executive summary](#1-executive-summary)
2. [Business context](#2-business-context)
3. [Architecture drivers](#3-architecture-drivers)
4. [System context](#4-system-context)
5. [Modules and boundaries](#5-modules-and-boundaries)
6. [Container architecture](#6-container-architecture)
7. [Multi-tenancy](#7-multi-tenancy)
8. [Data architecture](#8-data-architecture)
9. [Key business flows](#9-key-business-flows)
10. [API and integration architecture](#10-api-and-integration-architecture)
11. [Security architecture](#11-security-architecture)
12. [Deployment architecture](#12-deployment-architecture)
13. [Observability](#13-observability)
14. [Performance and scalability](#14-performance-and-scalability)
15. [Resilience and disaster recovery](#15-resilience-and-disaster-recovery)
16. [DevOps and quality](#16-devops-and-quality)
17. [AI architecture](#17-ai-architecture)
18. [Roadmap](#18-roadmap)
19. [Risks and mitigations](#19-risks-and-mitigations)
20. [Architecture decisions](#20-architecture-decisions)

---

## 1. Executive summary

The Travel Management CRM is a **multi-tenant SaaS** for travel agencies and destination management companies (DMCs). Each agency (a tenant) manages leads, travellers, day-by-day itineraries, quotes, bookings with suppliers, GST-compliant invoices and payments, while partner sub-agencies and vendors work in their own portals.

The architecture is:

- a **TypeScript modular monolith** (NestJS) with 13 modules, deployed as a small set of containers on **ECS Fargate**;
- **Aurora PostgreSQL** with **row-level security** so one agency can never see another's data;
- a **supplier gateway** with one adapter per supplier (GDS, consolidators, hotel bedbanks, direct contracts), protected by caching, timeouts and circuit breakers;
- a **booking saga** that holds, pays and confirms multi-segment trips and compensates when a supplier fails;
- **event-driven** background work through a transactional outbox and SQS;
- **WhatsApp-first** communication, **hosted payments** (Razorpay, Stripe, PayPal) and **AI** for itinerary drafts and lead scoring;
- **AWS Mumbai** as the primary region, with in-country disaster recovery in Hyderabad.

---

## 2. Business context

### 2.1 What the platform does

An agency receives an enquiry, qualifies it, builds and prices an itinerary, sends versioned quotes, books hotels, flights, transfers and activities with suppliers, collects payment, issues vouchers and invoices, and pays commission to partners. The CRM supports that whole chain and reports on it.

### 2.2 Actors

| Actor | Main needs |
| --- | --- |
| Agency owner / admin | Configure the agency, users, markups, templates; see performance |
| Travel agent / sales rep | Work leads, build itineraries and quotes, book, follow up |
| Partner agency manager | Book under the main agency, earn commission, see their own customers only |
| Accounts / finance | Invoices, payments, refunds, reconciliation, GST and TCS reports |
| Traveller | View the trip, pay, receive vouchers and updates |
| Vendor (hotel, transport, activity, guide) | Maintain rates and availability, confirm bookings |
| Platform operations | Onboard tenants, monitor, support |

### 2.3 Scope by phase

The [product plan](Plan.md) defines four phases. This architecture supports all of them from day one in its structure, while building features phase by phase:

| Phase | Capability |
| --- | --- |
| 1. MVP | Tenancy, users and roles, leads, customers, manual bookings, GST invoices, manual payments, basic reports |
| 2. Core expansion | Supplier APIs (GDS, bedbanks), online payments and reconciliation, itinerary builder v1, vendor management |
| 3. Differentiators | Offers, drag-and-drop itinerary builder, AI recommendations, vendor portal, mobile apps, dashboards |
| 4. Scale | Accounting and CRM integrations, enterprise SSO, silo tenants, compliance audits, multi-currency and multi-language |

---

## 3. Architecture drivers

### 3.1 Quality attributes

| Attribute | Target (to confirm with the business) |
| --- | --- |
| Availability | 99.9% monthly for the CRM; supplier outages must not take the CRM down |
| Latency | p95 under 300 ms for CRM reads; p95 under 1 s for saves; supplier search shows first results within 3 s and completes within 10 s |
| Scale (year 3) | 1,000 tenants, 20,000 users, 2,000 concurrent users, 50,000 bookings per month, peaks during holiday seasons |
| Tenant isolation | No cross-tenant data access, proven by automated tests |
| Security and privacy | DPDP Act 2023, GDPR for EU travellers, PCI DSS SAQ A |
| Cost | Infrastructure cost per tenant falls as tenants grow; supplier API costs controlled by caching |
| Modifiability | New supplier or payment provider = new adapter, no change to business modules |

### 3.2 Constraints

- Small founding team with React and Node.js skills.
- AWS as the cloud; India as the first market.
- Supplier APIs have their own rate limits, certification processes and costs.
- GST e-invoicing and TCS rules apply to Indian invoices.

### 3.3 Assumptions

- Agencies use the web app daily; travellers mostly use shared trip pages and WhatsApp.
- Most tenants are small (5 to 50 users); a few enterprise tenants are much larger.

---

## 4. System context

[![System context](diagrams/png/hld-01-system-context.png)](diagrams/png/hld-01-system-context.png)

| External system | Purpose | Integration |
| --- | --- | --- |
| GDS and consolidators (Amadeus, Travelport, TBO) | Flights, some hotels, fares, ticketing | REST/SOAP APIs through the supplier gateway |
| Hotel bedbanks (Hotelbeds, Expedia Rapid) | Hotel content, availability, booking | REST APIs, content caching |
| Direct vendors | Contracted rates for hotels, transport, activities | Vendor portal, rate sheet import |
| Razorpay, Stripe, PayPal | Payment collection and refunds | Hosted checkout, signed webhooks |
| Tally, Zoho Books, QuickBooks | Accounting | Journal export or API per tenant |
| GST Invoice Registration Portal | B2B e-invoices (IRN, QR code) | Through a GST Suvidha Provider API |
| WhatsApp Business Platform | Quotes, links, vouchers, two-way chat | Cloud API webhooks and templates |
| SES and SMS | Email and SMS notifications | AWS SDK |
| Lead sources | Website forms, Meta and Google lead ads | Webhooks and public lead API |
| HubSpot, Zoho CRM | Sync for agencies that keep another CRM | API sync |
| Google Places | Place details and maps in itineraries | API |

---

## 5. Modules and boundaries

[![Module context map](diagrams/png/hld-03-module-context-map.png)](diagrams/png/hld-03-module-context-map.png)

| Module | Responsibility | Main tables (from [schema.sql](schema.sql), extended) |
| --- | --- | --- |
| Identity & Tenancy | Tenants, users, roles, partners, settings, plans | `tenants`, `users`, `roles`, `partners` |
| Leads & CRM | Lead capture, scoring, assignment, pipeline, tasks | `leads`, `tasks`, `activities_log` |
| Customers & Travellers | Customer accounts, travellers, documents, preferences | `customers`, `travellers` |
| Catalogue | Destinations, hotels, activities, vendors, contract rates, content | `destinations`, `hotels`, `activities`, `vendors`, `contract_rates` |
| Itinerary & Quotes | Day-by-day plans, pricing, markups, quote versions, trip pages | `itineraries`, `itinerary_days`, `itinerary_items`, `quote_versions` |
| Bookings | Booking saga, supplier references, vouchers, amendments | `bookings`, `booking_segments`, `vouchers` |
| Billing | Invoices, GST and TCS, payments, refunds, credit notes, ledger | `invoices`, `payments`, `refunds`, `ledger_entries` |
| Partners & Commission | Partner agencies, commission rules and statements | `commission_rules`, `commission_entries` |
| Offers & Promotions | Promo codes, seasonal and partner offers | `offers` |
| Communication | Templates, WhatsApp inbox, email, SMS, notification log | `notifications`, `conversations` |
| Integration hub | Supplier, payment, accounting and messaging adapters | `integration_providers`, `integration_credentials` |
| Files & Documents | Uploads, generated PDFs, S3 references | `files` |
| Reporting & Audit | Reports, exports, audit trail | `audit_logs`, reporting views |

**Rules:**

- Each module owns its tables (in its own PostgreSQL schema) and exposes a typed service interface and events. Modules never query each other's tables.
- **Itinerary & Quotes** and **Bookings** are the core domain: they are where the product differentiates and get the most design and test effort.
- The **Integration hub** is an anti-corruption layer: supplier-specific models (PNRs, rate keys, booking codes) are translated into the CRM's own `BookingSegment` model.
- Boundaries are enforced in CI with dependency rules (`eslint-plugin-boundaries` or dependency-cruiser).

**Code structure (pnpm + Turborepo monorepo):**

```text
apps/
  web/            React 19 agency app (Vite)
  trip/           Next.js 16 traveller trip pages
  vendor/         Vendor portal
  mobile/         Expo app
  api/            NestJS modular monolith (crm-api, web-bff, worker run modes)
  supplier-gw/    Supplier gateway (NestJS)
packages/
  contracts/      OpenAPI-generated types and Zod schemas
  ui/             Shared design system (shadcn/ui + Tailwind)
  modules/<name>/ domain, application, infrastructure per module
infra/            Terraform
```

---

## 6. Container architecture

[![Container architecture](diagrams/png/hld-02-container-architecture.png)](diagrams/png/hld-02-container-architecture.png)

| Container | Technology | Responsibility | Scaling |
| --- | --- | --- | --- |
| Agency web app | React 19, Vite, S3 + CloudFront | Main CRM UI | CDN |
| Trip pages | Next.js 16 on ECS (or Amplify) | Shareable, branded itinerary and payment pages | CPU-based autoscaling |
| Vendor portal | React SPA | Vendor rates, availability, confirmations | CDN |
| Mobile apps | Expo React Native | Agent and traveller apps | App stores, EAS updates |
| web-bff | NestJS | Session cookie, token handling, tenant resolution from host | Request count |
| crm-api | NestJS modular monolith | All business modules and the REST API | CPU and request count |
| worker | NestJS + BullMQ | Outbox relay, scheduled jobs, PDFs, reconciliation, reports, imports | Queue depth |
| supplier-gateway | NestJS | Supplier adapters, search fan-out, caching, rate limiting | Request count; separate scaling from crm-api |
| notifier | NestJS | WhatsApp, email, SMS sending and delivery receipts | Queue depth |

The same `api` image runs as **crm-api**, **web-bff** or **worker**, selected by an environment variable. This keeps one build while allowing independent scaling.

---

## 7. Multi-tenancy

[![Multi-tenancy model](diagrams/png/hld-04-multi-tenancy-model.png)](diagrams/png/hld-04-multi-tenancy-model.png)

### 7.1 Tenant resolution

- Each tenant has a subdomain (`acme.travelcrm.app`) and optionally a custom domain (managed through CloudFront and ACM certificates).
- The BFF resolves the tenant from the host, sends a tenant hint to the identity provider, and puts `tenant_id`, `partner_id` and roles in the session.

### 7.2 Isolation guard rails

| Layer | Control |
| --- | --- |
| Database | `tenant_id` on every business table; PostgreSQL **row-level security** policies using `current_setting('app.tenant_id')`, set with `SET LOCAL` at the start of each transaction; the application role cannot bypass RLS |
| ORM | Prisma client extension adds the tenant filter and sets the session variable |
| Cache | Keys prefixed `t:{tenant_id}:` |
| Files | S3 prefix per tenant; presigned URLs checked against tenant and role |
| Search | Tenant filter on every OpenSearch query (index alias per tenant for silo tenants) |
| Jobs and events | Every message carries `tenant_id`; workers set the tenant context before processing |
| Logs and traces | `tenant_id` attribute on every log line and span |
| Tests | CI suite tries cross-tenant reads and writes on every endpoint; any success fails the build |

### 7.3 Tiers

| Tier | Model | For | Notes |
| --- | --- | --- | --- |
| Starter, Growth | Pool | Most agencies | Shared cluster and tables, RLS |
| Enterprise | Bridge | Larger agencies, partner networks | Own schema, own KMS key for S3, SSO |
| Dedicated | Silo | Very large or regulated customers | Own Aurora cluster, optionally own region |

**Noisy neighbours:** per-tenant API rate limits, per-tenant supplier search quotas, job queues partitioned by priority, and per-tenant cost metrics to price plans correctly.

---

## 8. Data architecture

### 8.1 Stores

| Store | Purpose |
| --- | --- |
| Aurora PostgreSQL | System of record: all modules, schema per module, RLS |
| ElastiCache for Valkey | Supplier search cache, sessions, rate limits, BullMQ queues |
| OpenSearch | Search over hotels, destinations, activities, customers (from Phase 2) |
| S3 | Files, generated PDFs (itineraries, vouchers, invoices), exports, data lake |

### 8.2 Core entity model

[![Core entity model](diagrams/png/lld-01-entity-model.png)](diagrams/png/lld-01-entity-model.png)

### 8.3 Modelling rules

- **UUID v7 keys** (time-ordered) plus human-readable numbers per tenant (`BK-2027-000123`, invoice numbers in a GST-compliant series per financial year).
- **Money:** `numeric(18,2)` with a currency code; FX rate and source stored on each foreign-currency line.
- **Quote versions are immutable.** A change creates a new version, so the accepted price is always provable.
- **Supplier payloads** (raw request and response) are stored as JSONB with a retention period, for disputes and debugging, with personal data masked.
- **Double-entry ledger** for receipts, refunds, supplier payables and commissions, so balances are derived and reconcilable.
- **Audit:** who changed what and when for bookings, invoices, payments and settings.
- **Retention and erasure:** retention periods per record type (tax records kept as the law requires); personal data of travellers anonymised after the retention period or on a valid erasure request.

### 8.4 Migration from the current schema

The existing [schema.sql](schema.sql) (MySQL 8) maps directly: tables keep their names, `CHAR(36)` becomes `uuid`, `ENUM` becomes check constraints, `partner_id` is complemented by `tenant_id`, and new tables (`quote_versions`, `booking_segments`, `vouchers`, `ledger_entries`, `commission_entries`) are added. Prisma migrations manage all changes from then on.

---

## 9. Key business flows

### 9.1 Lead to booking

[![Lead to booking](diagrams/png/flow-01-lead-to-booking.png)](diagrams/png/flow-01-lead-to-booking.png)

### 9.2 Supplier booking saga

A trip usually combines several suppliers. Bookings run as a **saga**: each step has a compensating action, and the saga state is stored in PostgreSQL so it survives restarts.

[![Supplier booking saga](diagrams/png/flow-02-supplier-booking-saga.png)](diagrams/png/flow-02-supplier-booking-saga.png)

[![Booking state machine](diagrams/png/lld-02-booking-state-machine.png)](diagrams/png/lld-02-booking-state-machine.png)

**Rules:**

- Every supplier call uses an idempotency key; retries never double-book.
- Holds have expiry times; a scheduled job releases or alerts before they expire.
- If confirmation fails after payment, the saga cancels the other segments within their free-cancellation windows, then refunds or re-quotes, and alerts the agent.
- A daily job retrieves the status of open bookings from suppliers to catch changes (schedule changes, hotel cancellations).

### 9.3 Payment and reconciliation

[![Payment and reconciliation](diagrams/png/flow-03-payment-reconciliation.png)](diagrams/png/flow-03-payment-reconciliation.png)

---

## 10. API and integration architecture

### 10.1 API standards

- REST with OpenAPI 3.1 (evolving the existing [openapi.yaml](openapi.yaml)), `/api/v1` versioning, RFC 9457 Problem Details errors.
- Cursor pagination, filtering and sorting on list endpoints; `Idempotency-Key` header on money-moving and booking POSTs.
- TypeScript clients and Zod schemas generated from the contract for web, trip pages, vendor portal and mobile.
- **Public partner API** (Phase 4) through Amazon API Gateway: API keys per tenant, usage plans, OAuth client credentials.
- **Outbound webhooks** for tenants (booking confirmed, payment received), signed with HMAC.

### 10.2 Events

| Event | Producer | Consumers |
| --- | --- | --- |
| `LeadCreated`, `LeadConverted` | Leads | Customers, Communication, AI scoring |
| `QuoteSent`, `QuoteAccepted` | Itinerary | Bookings, Communication |
| `BookingConfirmed`, `BookingCancelled` | Bookings | Billing, Partners, Communication, Reporting |
| `PaymentReceived`, `RefundIssued` | Billing | Bookings, Accounting adapter, Communication |
| `VoucherIssued` | Bookings | Communication |

Events are written to an **outbox table** in the same transaction as the business change, relayed to SQS/SNS by the worker, and handled idempotently (processed-message table).

### 10.3 Supplier gateway

| Concern | Design |
| --- | --- |
| Common interface | `search`, `price`, `hold`, `book`, `cancel`, `retrieve` per product type |
| Fan-out search | Parallel calls to enabled suppliers; results streamed to the UI (server-sent events) as they arrive |
| Caching | Search results cached for a few minutes per query; static content (hotel descriptions, images) cached for days |
| Resilience | Timeouts per supplier, retries only for idempotent calls, circuit breaker per supplier, bulkhead (separate connection pools) |
| Rate limits | Token bucket per supplier and per tenant; respect supplier quotas |
| Credentials | Per tenant (agency's own contract) or platform-level; stored in Secrets Manager, referenced from `integration_credentials` |
| Certification | Each supplier certifies the integration; test against sandbox with contract tests (Pact) |
| Egress | Fixed NAT gateway IPs for supplier allow-lists |

---

## 11. Security architecture

### 11.1 Authentication

[![Authentication and tenant isolation](diagrams/png/sec-01-auth-and-tenant-isolation.png)](diagrams/png/sec-01-auth-and-tenant-isolation.png)

- Amazon Cognito with OIDC Authorization Code + PKCE, through the BFF so tokens never reach JavaScript.
- MFA required for owners, admins and finance; passkeys supported.
- Enterprise tenants can bring their own identity provider (SAML or OIDC federation).
- Travellers access trip pages with signed, expiring links and optional OTP; no account needed.
- Vendors and partners have their own user types with restricted scopes.

### 11.2 Authorization

- Roles per tenant: owner, admin, agent, partner manager, finance, vendor, read-only.
- Permissions checked in NestJS guards; data scope enforced by RLS (tenant) and query filters (partner sees only its own customers and bookings).
- Sensitive actions (refunds, markup changes, deleting data) need specific permissions and are audited.

### 11.3 Data protection

| Area | Control |
| --- | --- |
| In transit | TLS 1.2+ everywhere, HSTS |
| At rest | KMS encryption for Aurora, S3, OpenSearch, backups; per-tenant keys for enterprise tenants |
| Passport and ID data | Field-level encryption; masked in UI and logs; access audited |
| Secrets | Secrets Manager with rotation; no secrets in code or images |
| Payments | Hosted checkout only (PCI DSS SAQ A) |
| Edge | AWS WAF managed rules, bot control, rate-based rules; Shield Standard |
| Application | OWASP ASVS Level 2 as the baseline; CSP and security headers; file upload scanning (GuardDuty Malware Protection for S3) |
| Detection | GuardDuty, Security Hub, CloudTrail, Config |

### 11.4 Privacy

- Consent captured for marketing messages (WhatsApp templates need opt-in).
- Data principal requests (access, correction, erasure) handled through an admin workflow.
- Data processing agreements with tenants (the platform is the processor; the agency is the data fiduciary or controller).

---

## 12. Deployment architecture

[![AWS deployment](diagrams/png/infra-01-aws-deployment.png)](diagrams/png/infra-01-aws-deployment.png)

| Item | Choice |
| --- | --- |
| Accounts | AWS Organizations: separate accounts for prod, staging, dev, shared services, logs, security |
| Region | ap-south-1 (Mumbai) primary; ap-south-2 (Hyderabad) DR |
| Network | VPC across 3 AZs; public subnets for ALB and NAT only; private subnets for ECS and data; VPC endpoints for AWS services |
| Compute | ECS on Fargate, ARM64 (Graviton); Fargate Spot for non-prod and batch |
| Database | Aurora PostgreSQL (writer + reader), RDS Proxy; Aurora Serverless v2 for non-prod |
| Edge | CloudFront + WAF in front of the SPAs and ALB; Route 53 wildcard and custom domains |

---

## 13. Observability

[![CI/CD and observability](diagrams/png/ops-01-cicd-and-observability.png)](diagrams/png/ops-01-cicd-and-observability.png)

- **OpenTelemetry** traces and metrics from all services; **Pino** JSON logs with `tenant_id`, `user_id`, `request_id`, personal data redacted.
- **CloudWatch** (logs, metrics, X-Ray traces) and **Managed Grafana** dashboards: per module, per tenant and per supplier (latency, error rate, look-to-book ratio, cost).
- **Sentry** for web and mobile errors and release health.
- **Business monitors:** stuck bookings (paid but not confirmed), holds about to expire, failed webhooks, WhatsApp template rejections, reconciliation differences.
- **SLOs:** CRM availability 99.9%, booking saga completion within 5 minutes for 99% of bookings, supplier search first result within 3 s.

---

## 14. Performance and scalability

| Area | Technique |
| --- | --- |
| Supplier search | Parallel fan-out, streaming results, caching, timeouts per supplier |
| CRM screens | Server-side pagination, indexes on `(tenant_id, …)`, read replica for lists and reports |
| Itinerary builder | Optimistic updates (TanStack Query), autosave of drafts |
| PDFs | Generated asynchronously by the worker, cached in S3 |
| Peaks | Autoscaling on CPU, request count and queue depth; scheduled scale-up before known holiday peaks |
| Database | RDS Proxy pooling; partition audit and supplier log tables by month; move heavy reports to the read replica and data lake |

**Performance tests:** k6 scripts for lead list, itinerary save, search and booking with supplier stubs, run before each release at 2x expected peak.

---

## 15. Resilience and disaster recovery

| Failure | Response |
| --- | --- |
| A supplier is slow or down | Circuit breaker opens; other suppliers still return results; booking saga pauses and alerts |
| Payment webhook lost | Scheduled job polls the provider for pending payments |
| WhatsApp unavailable | Fall back to email and SMS |
| One AZ fails | Multi-AZ ECS and Aurora fail over automatically |
| Region fails | Promote the Aurora Global Database secondary in Hyderabad; scale up pilot-light ECS services; switch DNS |

| Target | Value |
| --- | --- |
| RPO | Under 1 minute (Aurora Global Database) |
| RTO | Under 4 hours for regional failover (pilot light); minutes for AZ failure |
| Backups | Aurora point-in-time restore (35 days); AWS Backup with vault lock for long-term copies; S3 versioning and cross-region replication |
| Drills | Restore test quarterly, regional failover drill yearly |

---

## 16. DevOps and quality

| Practice | Implementation |
| --- | --- |
| Repository | pnpm + Turborepo monorepo |
| CI | GitHub Actions: lint, type-check, Vitest, Testcontainers integration tests, Pact contract tests, SonarQube, CodeQL, Trivy |
| CD | Build ARM64 images once, push to ECR, deploy to staging (Prisma migrations, Playwright, k6), then production with ECS blue/green and canary |
| Infrastructure | Terraform modules per environment; tenant onboarding automated (DNS, tenant record, default data) |
| Feature flags | AWS AppConfig or Unleash, per tenant and per plan, to release features gradually |
| Test data | Synthetic tenants and travellers; no production personal data in lower environments |
| Fitness functions | Module boundary rules, cross-tenant isolation tests, API contract diff checks |

---

## 17. AI architecture

| Use case | Approach |
| --- | --- |
| Itinerary draft from a brief | Bedrock (Claude) generates a structured itinerary (JSON matching the itinerary schema) from the traveller's brief, using only the tenant's catalogue and contracted products retrieved with pgvector; the agent edits and prices it |
| Lead scoring | Gradient-boosted model (SageMaker) trained per tenant group on lead attributes and outcomes; score shown on the lead and used for assignment |
| WhatsApp assistant | Answers traveller questions about their own trip (timings, vouchers, inclusions) from trip data; hands over to an agent for anything else |
| Email and message triage | Classify inbound messages and attach them to the right lead or booking |
| Content | Draft destination descriptions and offer copy for agents to review |

**Guardrails:** AI runs behind an internal AI service (one place for prompts, models, logging and cost limits per tenant); Bedrock Guardrails for PII and topics; structured outputs validated with Zod; prices always come from the pricing engine, never from the model; human review before anything is sent to a traveller.

---

## 18. Roadmap

[![Delivery roadmap](diagrams/png/mig-01-phase-roadmap.png)](diagrams/png/mig-01-phase-roadmap.png)

The roadmap follows the four phases of the [product plan](Plan.md), with architecture work front-loaded into Phase 1: tenancy, RLS, the outbox, the BFF, CI/CD and observability are built before most features.

---

## 19. Risks and mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Supplier certification takes months | Phase 2 delay | Start certification early; begin with consolidators that certify faster; keep manual booking as fallback |
| Supplier API costs (look-to-book penalties) | Margin erosion | Search caching, per-tenant quotas, monitor look-to-book ratio |
| Cross-tenant data leak | Loss of trust, legal liability | RLS, automated isolation tests, security reviews, penetration tests |
| Double bookings or lost payments | Financial loss | Idempotency keys, saga with compensation, daily reconciliation |
| WhatsApp template rejection or number quality issues | Communication failures | Template governance, opt-in records, email and SMS fallback |
| Regulatory change (GST, TCS, DPDP rules) | Rework | Tax rules as configuration, versioned; legal review per release |
| Small team overloaded by operations | Slow delivery | Managed services, automation, modular monolith |

---

## 20. Architecture decisions

| # | Decision | Chosen | Main alternate | Reason |
| --- | --- | --- | --- | --- |
| 1 | Backend | NestJS modular monolith | Spring Boot, microservices | Team skills, one language, simple operations |
| 2 | Database | Aurora PostgreSQL with RLS | Aurora MySQL | Database-enforced tenant isolation, JSONB, pgvector |
| 3 | Tenancy | Pool with bridge and silo tiers | Database per tenant | Cost and simplicity, with an upgrade path |
| 4 | Bookings | Saga with stored state | Step Functions | Fewer moving parts; Step Functions if flows grow complex |
| 5 | Supplier access | Gateway with adapters | iPaaS | Control over caching, cost and resilience |
| 6 | Messaging | WhatsApp first, email and SMS fallback | Email first | Customer behaviour in India |
| 7 | Identity | Cognito via BFF | Auth0, Keycloak | Managed, low cost, AWS-native |
| 8 | Compute | ECS Fargate | EKS | Lowest operational effort |
| 9 | AI | Bedrock behind an internal AI service | Direct provider APIs | Data stays in AWS, model choice, central guardrails |

Record each as an ADR using the [ADR template](../../Solution-Architect-Study-Guide/templates/ADR-Template.md).
