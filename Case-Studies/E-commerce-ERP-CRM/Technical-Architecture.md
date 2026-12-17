# Technical Architecture: Multi-vendor E-commerce ERP and CRM

| | |
| --- | --- |
| **Status** | Draft for architecture review |
| **Date** | December 2026 |
| **Based on** | [Target tech stack](Target-Tech-Stack.md) (by layer: [Tech stack by layer](Tech-Stack-by-Layer.md)), [functional specification](Functional-Specification.md) |
| **Scope** | A multi-vendor marketplace for B2C and B2B with integrated ERP (inventory, warehouses, procurement, accounting), CRM (customers, leads, tickets, loyalty, campaigns), POS, logistics and seller settlement, starting in India |

> All diagrams, in PNG and SVG, are in the [diagram gallery](diagrams/README.md).

---

## Contents

1. [Executive summary](#1-executive-summary)
2. [Business context](#2-business-context)
3. [Architecture drivers](#3-architecture-drivers)
4. [System context](#4-system-context)
5. [Modules and boundaries](#5-modules-and-boundaries)
6. [Container architecture](#6-container-architecture)
7. [Data architecture](#7-data-architecture)
8. [Catalogue and search](#8-catalogue-and-search)
9. [Key business flows](#9-key-business-flows)
10. [API and integration architecture](#10-api-and-integration-architecture)
11. [Security architecture](#11-security-architecture)
12. [Deployment architecture](#12-deployment-architecture)
13. [Performance, peak sales and scalability](#13-performance-peak-sales-and-scalability)
14. [Observability](#14-observability)
15. [Resilience and disaster recovery](#15-resilience-and-disaster-recovery)
16. [DevOps and quality](#16-devops-and-quality)
17. [AI architecture](#17-ai-architecture)
18. [Roadmap](#18-roadmap)
19. [Risks and mitigations](#19-risks-and-mitigations)
20. [Architecture decisions](#20-architecture-decisions)

---

## 1. Executive summary

The platform lets many sellers sell to consumers and businesses through a web storefront, mobile app, POS and partner channels, while the operator runs catalogue moderation, orders, warehouses, procurement, accounting, seller payouts and customer relationships in one system.

The architecture is:

- a **NestJS modular monolith** (commerce-core) with 12 business modules, plus separately scaled **storefront-bff**, **search-api** and **workers** on ECS Fargate;
- **Aurora PostgreSQL** as the single system of record, with **row-level security by seller**;
- **OpenSearch** for search, **Valkey** for carts and atomic stock counters, **S3 + CloudFront** for images;
- an **event backbone** (outbox, EventBridge, SQS) linking orders, inventory, fulfilment, settlement, ledger and CRM;
- **marketplace payments with split settlement** (Razorpay Route, Stripe Connect), **logistics through an aggregator**, and **GST e-invoicing, e-way bills, TCS and TDS** built in;
- a **peak-sale design** (waiting room, pre-scaling, degradable features) for festive and flash sales;
- **AWS Mumbai** primary with warm-standby DR in Hyderabad.

---

## 2. Business context

### 2.1 Actors

| Actor | Main needs |
| --- | --- |
| B2C shopper | Find products fast, pay easily, track orders, return easily |
| B2B buyer | Price lists, bulk orders, GST invoices with input credit, credit terms |
| Seller / vendor | List products, manage stock and orders, see payouts and performance |
| Warehouse staff | Receive, store, pick, pack, transfer, count stock |
| Delivery partner | Assigned deliveries, proof of delivery, COD collection |
| Store cashier | Fast billing, barcode scanning, works offline |
| Admin, finance, support, marketing | Moderation, accounting, reconciliation, tickets, campaigns, reports |

### 2.2 Capabilities

From the [functional specification](Functional-Specification.md): user and role management, seller management, catalogue, inventory and warehouses, orders and returns, CRM, procurement, sales and POS, accounting, reports, logistics, marketing and promotions, security and audit, system administration.

---

## 3. Architecture drivers

### 3.1 Quality attributes

| Attribute | Target (to confirm) |
| --- | --- |
| Availability | 99.95% for browse and checkout; 99.9% for back office |
| Latency | Product page p95 under 200 ms at the edge; search p95 under 150 ms; checkout API p95 under 500 ms; admin p95 under 300 ms |
| Peak | 10x normal traffic during festive sales; target 2,000 orders per minute at peak (year 3), 50,000 concurrent shoppers |
| Correctness | Zero overselling beyond agreed buffers; every payment matched to an order; daily reconciliation without manual differences |
| Seller isolation | A seller never sees another seller's data |
| Compliance | GST, e-invoicing, e-way bill, TCS, TDS, Consumer Protection (E-Commerce) Rules, DPDP Act, PCI DSS SAQ A |
| SEO and Core Web Vitals | LCP under 2.5 s, INP under 200 ms, CLS under 0.1 on mobile |

### 3.2 Constraints

- India-first; INR primary, multi-currency later.
- Team skilled in React and Node.js (from the original plan).
- AWS as the cloud.

---

## 4. System context

[![System context](diagrams/png/hld-01-system-context.png)](diagrams/png/hld-01-system-context.png)

| External system | Purpose | Integration |
| --- | --- | --- |
| Razorpay Route, Stripe Connect, UPI | Payment collection, split transfers to sellers, refunds | Hosted checkout, signed webhooks, transfer APIs |
| Banks | Payouts, statements | Through the payment provider; statement import |
| Shiprocket, Delhivery, BlueDart, India Post | Rates, AWB, labels, pickups, tracking, returns | REST APIs and tracking webhooks |
| ONDC | Additional buyer apps as a sales channel | Through a seller-side network participant (Beckn protocol) |
| GST IRP and e-way bill system | IRN and QR for B2B invoices; e-way bills | GST Suvidha Provider API |
| Tally, Zoho Books | Accounting sync per legal entity | Journal export or API |
| WhatsApp, SES, SMS, FCM, APNs | Order updates, OTPs, marketing | Provider APIs |
| MoEngage / WebEngage | Campaigns, journeys, segmentation | Event stream and APIs |
| Google Merchant Center, Meta catalogue | Shopping ads and product feeds | Scheduled feeds |

---

## 5. Modules and boundaries

[![Module context map](diagrams/png/hld-03-module-context-map.png)](diagrams/png/hld-03-module-context-map.png)

| Module | Responsibility |
| --- | --- |
| Seller Management | Registration, KYC (PAN, GSTIN, bank verification), agreements, ratings, performance |
| Catalogue | Categories, attribute schemas, products, variants, media, moderation, SEO data |
| Pricing & Promotions | Price lists (retail, wholesale, B2B tiers), coupons, flash sales, bundles, loyalty redemption |
| Cart & Checkout | Carts, addresses, shipping options, final pricing, checkout orchestration |
| Orders | Orders split into sub-orders per seller, lifecycle, cancellations, returns (RMA) |
| Inventory & Warehouse | Stock per variant and location, reservations, transfers, adjustments, batches and expiry, valuation (FIFO / weighted average) |
| Fulfilment & Logistics | Pick lists, packing, courier booking, labels, e-way bills, tracking, reverse logistics |
| Payments | Payment orders, captures, refunds, COD, payment reconciliation |
| Seller Settlement | Commission, fees, TCS, TDS, settlement cycles, payouts, statements |
| Accounting Ledger | Double-entry ledger, chart of accounts, GST registers, bank reconciliation, financial statements |
| Procurement | Suppliers, purchase requisitions, purchase orders, GRN, supplier bills |
| CRM | Customer 360, leads (B2B), tickets, segments, loyalty points, feedback and reviews |

Platform modules used by all: Identity & Access, Notifications, Documents (invoices, labels), Audit, Reporting, Integration hub.

**Rules:** each module owns its PostgreSQL schema; modules communicate through typed interfaces and events; boundary rules are enforced in CI. **Orders, Inventory, Pricing and Settlement** are the core domain and carry the most test investment.

---

## 6. Container architecture

[![Container architecture](diagrams/png/hld-02-container-architecture.png)](diagrams/png/hld-02-container-architecture.png)

| Container | Technology | Responsibility | Scales on |
| --- | --- | --- | --- |
| Storefront | Next.js 16 on ECS behind CloudFront | SEO pages, server components, ISR for product and category pages | Requests |
| Shopper and delivery apps | Expo React Native | Mobile shopping, delivery tasks and proof of delivery | – |
| Seller center, admin console | React 19 SPAs on S3 + CloudFront | Seller and staff operations | CDN |
| POS | React PWA | Offline billing with sync | CDN |
| storefront-bff | NestJS | Aggregates and caches catalogue, prices, availability for the storefront and apps | Requests, CPU |
| search-api | NestJS + OpenSearch client | Search, facets, autocomplete, ranking | Requests |
| commerce-core | NestJS modular monolith | All business modules and the back-office and seller APIs | CPU, requests |
| worker | NestJS + BullMQ / SQS consumers | Invoices, settlements, imports, reports, reconciliation | Queue depth |
| search-indexer | NestJS | Keeps OpenSearch in step with catalogue, price and stock events | Queue depth |
| integration-hub | NestJS | Logistics, GST, accounting, ONDC adapters | Queue depth |
| notifier | NestJS | WhatsApp, email, SMS, push | Queue depth |

---

## 7. Data architecture

### 7.1 Stores

| Store | Data |
| --- | --- |
| Aurora PostgreSQL | Everything transactional: sellers, catalogue, prices, orders, stock, payments, settlements, ledger, procurement, CRM |
| OpenSearch | Search index (denormalised product documents with price, stock flag, rating, embeddings) |
| ElastiCache Valkey | Sessions, carts, stock counters, rate limits, cached product and price fragments |
| S3 | Product images, invoices, labels, exports, data lake (clickstream, CDC) |

### 7.2 Core entity model

[![Core entity model](diagrams/png/lld-01-entity-model.png)](diagrams/png/lld-01-entity-model.png)

### 7.3 Modelling rules

- **Order split:** one customer order has one sub-order per seller (and per fulfilment location). Each sub-order has its own status, shipment, invoice and settlement.
- **Seller isolation:** `seller_id` on seller-owned rows; PostgreSQL row-level security for seller-center sessions.
- **Attributes:** category attribute schemas (JSON Schema) validate the JSONB `attributes` of each variant; frequently filtered attributes are projected into the search index.
- **Money:** `numeric` amounts with currency; GST stored per line (taxable value, rate, CGST, SGST, IGST, cess).
- **Stock:** `on_hand`, `reserved`, `available` per variant and location; every change is an immutable stock movement (receipt, sale, return, transfer, adjustment) so stock is auditable and valuation is reproducible.
- **Ledger:** double-entry journal lines, never updated; balances derived; postings created from events (payment captured, refund, settlement, supplier bill).
- **Audit:** price, stock, refund and payout changes are audited with before and after values.

### 7.4 Inventory reservation

[![Inventory reservation](diagrams/png/lld-03-inventory-reservation.png)](diagrams/png/lld-03-inventory-reservation.png)

- Stock is reserved at checkout, not at add-to-cart.
- The **atomic check-and-decrement** runs in Valkey (a Lua script), so thousands of concurrent checkouts on a flash-sale item cannot oversell.
- PostgreSQL remains the **source of truth**: the reservation row and the commit happen in PostgreSQL transactions; a reconciler expires stale reservations and re-syncs counters.
- For marketplace sellers who sell on other channels too, stock updates from the seller API or channel integrations adjust `on_hand` with a safety buffer.

---

## 8. Catalogue and search

[![Search and catalogue pipeline](diagrams/png/hld-04-search-and-catalogue-pipeline.png)](diagrams/png/hld-04-search-and-catalogue-pipeline.png)

| Concern | Design |
| --- | --- |
| Listing input | Seller center, bulk CSV/Excel upload (processed asynchronously with a per-row error report), seller API |
| Validation | Category attribute schema, mandatory legal fields (country of origin, legal metrology declarations), HSN code and GST rate |
| Moderation | Rules (banned words, price sanity, duplicate detection) plus AI checks (image and text quality); human review queue |
| Images | Originals in S3; resized WebP/AVIF variants generated on demand and cached by CloudFront |
| Indexing | `ProductChanged`, `PriceChanged`, `StockChanged` events update OpenSearch within seconds |
| Search features | Typo tolerance, synonyms (including Hinglish and regional spellings), facets, autocomplete, boosting by availability, rating, conversion and seller quality |
| Semantic search | Product embeddings (Bedrock) stored in OpenSearch for hybrid keyword + vector search |
| Feeds | Google Merchant Center, Meta catalogue, ONDC |

---

## 9. Key business flows

### 9.1 Checkout and payment

[![Checkout and payment](diagrams/png/flow-01-checkout-and-payment.png)](diagrams/png/flow-01-checkout-and-payment.png)

### 9.2 Order lifecycle

[![Order state machine](diagrams/png/lld-02-order-state-machine.png)](diagrams/png/lld-02-order-state-machine.png)

### 9.3 Fulfilment and returns

[![Fulfilment and returns](diagrams/png/flow-03-fulfilment-and-returns.png)](diagrams/png/flow-03-fulfilment-and-returns.png)

### 9.4 Seller settlement

[![Seller settlement](diagrams/png/flow-02-seller-settlement.png)](diagrams/png/flow-02-seller-settlement.png)

**Rules for money flows:**

- Idempotency keys on checkout, payment and refund requests.
- Webhooks verified, de-duplicated and confirmed by API call.
- Seller transfers held until the return window closes, then released in settlement batches with maker-checker approval.
- Daily **three-way reconciliation**: payment provider settlement report, bank statement and internal ledger.
- COD: delivery partner collections recorded per shipment and reconciled against courier remittances.

---

## 10. API and integration architecture

### 10.1 APIs

| API | Consumers | Style |
| --- | --- | --- |
| Storefront API | Storefront, shopper app | REST (optionally GraphQL for catalogue) through storefront-bff, heavy caching |
| Back-office API | Admin console, POS | REST, OpenAPI 3.1 |
| Seller API | Seller center and seller integrations | REST, OAuth client credentials, rate limits per seller, webhooks for orders |
| Partner API | ONDC adapter, marketplaces, B2B buyers' systems | REST through API Gateway |

Standards: `/v1` versioning, RFC 9457 Problem Details, cursor pagination, `Idempotency-Key` headers, signed outbound webhooks.

### 10.2 Events

| Event | Producer | Consumers |
| --- | --- | --- |
| `ProductChanged`, `PriceChanged`, `StockChanged` | Catalogue, Pricing, Inventory | Search indexer, feeds, storefront cache invalidation |
| `OrderPlaced`, `OrderConfirmed`, `OrderCancelled` | Orders | Inventory, Fulfilment, Notifications, CRM, analytics |
| `PaymentCaptured`, `RefundIssued` | Payments | Orders, Ledger, Notifications |
| `ShipmentUpdated`, `Delivered`, `ReturnAccepted` | Fulfilment | Orders, Inventory, Settlement, CRM |
| `SettlementPaid` | Settlement | Ledger, Notifications |
| `GoodsReceived` | Procurement | Inventory, Ledger |

All events use the transactional outbox and idempotent consumers. Clickstream (views, searches, add-to-cart) goes to Kinesis, not the business event bus.

### 10.3 Integration hub

One adapter per provider behind a common interface (logistics, GST, accounting, messaging, ONDC), with timeouts, retries with backoff, circuit breakers, and a dead-letter queue with an operations screen to retry failed calls.

---

## 11. Security architecture

[![Identities, roles and access](diagrams/png/sec-01-roles-and-access.png)](diagrams/png/sec-01-roles-and-access.png)

| Area | Controls |
| --- | --- |
| Shopper identity | Phone OTP, Google and Apple sign-in, passkeys; bot and abuse protection on OTP endpoints |
| Staff identity | SSO with MFA; least-privilege permission sets; access reviews |
| Seller identity | Organisation accounts with sub-users and roles; MFA required for payout and bank changes |
| Data isolation | RLS by `seller_id` for seller sessions; shoppers see only their own data |
| Payments | Hosted checkout only (PCI DSS SAQ A); bank account changes need re-verification and a cooling-off period before payouts |
| Fraud and abuse | WAF Bot Control, rate limits, coupon abuse rules, COD risk scoring, account takeover detection |
| Data protection | TLS everywhere, KMS encryption, field-level encryption for bank and ID data, PII masking in logs |
| Supply chain | SonarQube, CodeQL, Dependabot, Trivy, signed images, SBOMs |
| Detection | GuardDuty, Security Hub, CloudTrail, Config, Macie on S3 |
| Privacy | DPDP Act: consent for marketing, rights requests, retention rules, breach response |

---

## 12. Deployment architecture

[![AWS deployment](diagrams/png/infra-01-aws-deployment.png)](diagrams/png/infra-01-aws-deployment.png)

| Item | Choice |
| --- | --- |
| Accounts | AWS Organizations: prod, staging, dev, shared, logs, security |
| Regions | ap-south-1 Mumbai primary; ap-south-2 Hyderabad warm standby |
| Network | 3-AZ VPC; ALB in public subnets; ECS and data in private subnets; VPC endpoints |
| Compute | ECS on Fargate (Graviton); separate services and autoscaling policies per container |
| Data | Aurora PostgreSQL (writer + readers) with RDS Proxy; Valkey cluster mode; OpenSearch across 3 AZs |
| Edge | CloudFront + WAF Bot Control + Shield Advanced; Virtual Waiting Room for sales |

---

## 13. Performance, peak sales and scalability

[![Peak sale readiness](diagrams/png/ops-01-peak-sale-readiness.png)](diagrams/png/ops-01-peak-sale-readiness.png)

| Technique | Where |
| --- | --- |
| Edge caching and ISR | Product, category and landing pages; price and stock fetched separately and cached for seconds |
| Read scaling | storefront-bff and search-api scale independently; Aurora readers for back-office reads |
| Stock hot spots | Atomic counters in Valkey; per-item purchase limits during sales |
| Waiting room | Admits users at a safe rate when traffic exceeds tested capacity |
| Graceful degradation | Feature flags switch off recommendations, reviews and non-critical widgets under load; checkout and payment keep priority |
| Async work | Invoices, notifications, indexing and settlements run on queues, never in the checkout request |
| Database | Partition orders, stock movements and ledger lines by month; indexes reviewed with query plans; RDS Proxy |
| Testing | k6 at 3x forecast peak before each sale season, from multiple regions |

---

## 14. Observability

- OpenTelemetry traces and metrics, Pino JSON logs with `order_id`, `seller_id`, `request_id`, PII redacted.
- CloudWatch, X-Ray and Managed Grafana dashboards: orders per minute, payment success rate by method, checkout latency, search zero-result rate, stock reservation failures, RTO rate, webhook lag, queue depth.
- Sentry RUM and Core Web Vitals for storefront and app.
- SLOs and burn-rate alerts: checkout availability 99.95%, payment confirmation within 60 s for 99% of payments, search p95 under 150 ms.

---

## 15. Resilience and disaster recovery

| Failure | Response |
| --- | --- |
| Payment provider degraded | Route new payments to the secondary provider; show the methods that work |
| Courier API down | Queue shipment creation and retry; switch courier via the aggregator |
| OpenSearch degraded | Fall back to a cached category browse; search shows a simplified result set |
| Valkey failure | Cluster mode with replicas; carts persisted to PostgreSQL; counters rebuilt from PostgreSQL |
| AZ failure | Multi-AZ everywhere; automatic failover |
| Region failure | Promote Aurora Global Database in Hyderabad; scale up warm-standby services; switch DNS |

| Target | Value |
| --- | --- |
| RPO | Under 1 minute |
| RTO | Under 1 hour (warm standby) |
| Backups | Aurora PITR 35 days; AWS Backup with vault lock; S3 versioning and CRR |
| Drills | Quarterly restore tests; yearly regional failover; game days before sale seasons |

---

## 16. DevOps and quality

| Practice | Implementation |
| --- | --- |
| Monorepo | pnpm + Turborepo: storefront, apps, back-office, core, workers, shared packages |
| CI | Lint, type-check, Vitest, Testcontainers, Pact contracts for providers, SonarQube, CodeQL, Trivy |
| CD | Images built once; staging with Playwright journeys and k6; production with ECS blue/green and canary |
| Releases | Feature flags per seller group and channel; code freeze before sale seasons |
| Data changes | Prisma or Drizzle migrations, expand-and-contract for zero downtime |
| Fitness functions | Module boundary rules, seller-isolation tests, "no synchronous external call in checkout except payment" rule |

---

## 17. AI architecture

| Use case | Approach |
| --- | --- |
| Recommendations | Amazon Personalize trained on clickstream and orders ("similar items", "frequently bought together", personalised ranking) |
| Semantic search | Bedrock embeddings, hybrid search in OpenSearch |
| Listing quality | Bedrock (Claude) suggests titles, attributes and descriptions from seller inputs and images; flags policy issues; seller approves |
| Support assistant | Answers order, delivery and return questions from the customer's own data; creates tickets and hands over to agents |
| Demand forecasting | SageMaker (time-series models such as Chronos) per SKU and warehouse, feeding reorder suggestions in procurement |
| COD and RTO risk | Model scoring address quality and history; decides COD availability and confirmation calls |
| Review summarisation | Bedrock summarises reviews into pros and cons |

Guardrails: an internal AI service centralises prompts, models, cost limits and logging; Bedrock Guardrails for PII; human approval for anything published to the catalogue.

---

## 18. Roadmap

[![Delivery roadmap](diagrams/png/mig-01-roadmap.png)](diagrams/png/mig-01-roadmap.png)

1. **Foundation:** platform, identity, CI/CD, observability, catalogue, pricing, search MVP.
2. **Marketplace MVP (B2C):** checkout, payments, orders, seller onboarding and seller center, logistics, GST invoices, returns, settlement with TCS and TDS. Public launch.
3. **ERP and CRM:** warehouses, procurement and GRN, ledger and accounting sync, tickets, segments, loyalty, campaigns, B2B price lists and credit terms, POS.
4. **Scale and AI:** recommendations, semantic search, ONDC, multi-currency, demand forecasting.

---

## 19. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Overselling during flash sales | Atomic reservations, purchase limits, waiting room, load tests |
| Payment and settlement mismatches | Idempotency, verified webhooks, three-way daily reconciliation, held transfers |
| Tax rule errors (GST, TCS, TDS) | Rules as dated configuration, tax adviser review, automated tests per scenario |
| High RTO and COD losses | Risk scoring, address validation, COD limits, confirmation calls |
| Seller fraud (fake listings, payout account changes) | KYC, moderation, cooling-off on bank changes, anomaly alerts |
| Peak traffic outage | Pre-scaling, degradation flags, game days, war room |
| Search relevance poor | Synonym management, analytics on zero-result searches, relevance tuning, semantic search |

---

## 20. Architecture decisions

| # | Decision | Chosen | Alternate | Reason |
| --- | --- | --- | --- | --- |
| 1 | Backend | NestJS modular monolith + separate read services | Microservices; Medusa | Team skills; independent scaling where needed |
| 2 | System of record | Aurora PostgreSQL | MongoDB + RDS | ACID for money and stock, one store |
| 3 | Search | OpenSearch | Algolia | AWS-native, vector support, cost at scale |
| 4 | Stock reservation | Valkey atomic counters + PostgreSQL truth | Row locks only | Hot-item concurrency |
| 5 | Payments | Razorpay Route + Stripe Connect | Single provider | Marketplace splits, resilience |
| 6 | Logistics | Aggregator first | Direct couriers | Speed to market, coverage |
| 7 | Events | EventBridge + SQS | MSK | Serverless, sufficient volume |
| 8 | Storefront | Next.js 16 | SPA | SEO and Core Web Vitals |
| 9 | Compute | ECS Fargate | EKS | Lower operational effort |
| 10 | Recommendations | Amazon Personalize | Custom ML | Faster time to value |

Record each as an ADR using the [ADR template](../../Solution-Architect-Study-Guide/templates/ADR-Template.md).
