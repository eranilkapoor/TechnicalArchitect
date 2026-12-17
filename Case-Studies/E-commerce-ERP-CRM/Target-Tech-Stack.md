# Target Tech Stack: Multi-vendor E-commerce ERP and CRM

December 2026 · Based on the [functional specification](Functional-Specification.md) in this folder.

> The same choices arranged by architecture layer are in [Tech stack by layer](Tech-Stack-by-Layer.md). How they fit together is in the [technical architecture](Technical-Architecture.md). Diagrams are in the [diagram gallery](diagrams/README.md).

## Summary and guiding principles

**The recommended target is a TypeScript modular monolith (NestJS) for commerce, ERP and CRM, with a Next.js storefront, React back-office apps, Amazon Aurora PostgreSQL as the system of record, OpenSearch for product search, Valkey for carts and stock counters, and an event backbone on EventBridge and SQS, all on AWS in Mumbai.**

The platform is a multi-vendor marketplace serving B2C shoppers and B2B buyers, with ERP features (inventory, warehouses, procurement, accounting) and CRM features (leads, tickets, segments, loyalty, campaigns), plus a POS for physical stores.

Guiding principles:

1. **Money and stock need ACID.** Orders, stock, payments, settlements and the ledger live in PostgreSQL, not a document store.
2. **Read-heavy and write-critical paths scale separately.** Catalogue browsing and search are cached and served by their own services; checkout, stock and payments are protected and prioritised.
3. **Sellers are tenants.** Every seller sees only its own products, orders, stock and payouts, enforced by the database.
4. **Never oversell, never lose a payment.** Atomic reservations, idempotent checkout, verified webhooks and daily reconciliation.
5. **India compliance built in.** GST invoices and e-invoicing, e-way bills, GST TCS and income tax TDS for marketplace operators, DPDP Act.
6. **Buy commodity, build differentiation.** Use providers for payments, logistics, messaging and campaigns; build catalogue, pricing, orders, settlement and seller experience.

## Stack at a glance

| Concern | Primary choice | Alternate | Licence |
| --- | --- | --- | --- |
| Backend | TypeScript, NestJS 11 on Node.js LTS (24 or 26), ARM64 containers | Medusa 2 (open-source commerce engine on Node.js); Java + Spring Boot | Free |
| Architecture style | Modular monolith (commerce-core) + separately scaled search-api, storefront-bff and workers | Microservices for orders, inventory, search at very high scale | Free |
| Build vs buy | Build on NestJS; reuse patterns from Medusa | Composable SaaS (commercetools, Shopify Plus + marketplace app) | Free / subscription |
| Storefront | Next.js 16 (server components, ISR, edge caching) | Remix / React Router 7 | Free |
| Back-office apps | React 19 + Vite: admin and ERP console, seller center | Angular 21 | Free |
| POS | React PWA, offline-first (IndexedDB), barcode scanning, thermal printing | Native Android POS app | Free |
| Mobile | Expo (React Native) shopper app and delivery app | Flutter | Free |
| UI | shadcn/ui + Tailwind (storefront); AG Grid for back-office grids | MUI v7 | Free / grid licence |
| API | REST with OpenAPI 3.1; GraphQL for the storefront and mobile catalogue (optional) | tRPC inside the monorepo | Free |
| ORM | Prisma or Drizzle | TypeORM, MikroORM | Free |
| System of record | Amazon Aurora PostgreSQL (orders, stock, payments, ledger, CRM), JSONB for product attributes | MongoDB Atlas for catalogue only (original plan) | Pay per use |
| Search | Amazon OpenSearch Service (keyword + vector, facets, synonyms) | Algolia; Typesense | Pay per use |
| Cache and counters | ElastiCache for Valkey (carts, sessions, stock counters, rate limits) | Redis OSS | Pay per use |
| Events | Transactional outbox, Amazon EventBridge + SQS/SNS | Amazon MSK (Kafka) at very high volume | Pay per use |
| Clickstream | Amazon Kinesis Data Streams + Firehose to S3 | Segment / RudderStack | Pay per use |
| Payments | Razorpay (Route for marketplace splits), Stripe Connect (international), UPI, COD | Cashfree (Easy Split), PayU | Per transaction |
| Logistics | Shiprocket (aggregator), Delhivery, BlueDart, India Post; ONDC as an additional channel | Direct courier contracts; ClickPost | Per shipment |
| GST e-invoicing and e-way bill | GST Suvidha Provider API (for example ClearTax, Masters India) | Direct IRP / NIC APIs | Per document |
| Accounting | Internal double-entry ledger; sync to Tally or Zoho Books | NetSuite, SAP Business One | Varies |
| CRM and campaigns | Built-in CRM (customers, tickets, segments, loyalty); MoEngage or WebEngage for campaigns | Customer.io, Braze; Freshdesk / Zendesk for tickets | Subscription |
| Messaging | WhatsApp Business Platform, Amazon SES, SMS via AWS End User Messaging, FCM/APNs push | Twilio, MSG91 | Per message |
| Identity | Amazon Cognito: shopper pool (phone OTP, social, passkeys), staff pool (SSO), seller pool | Auth0, Keycloak | Per monthly active user |
| Hosting | Amazon ECS on Fargate (Graviton), ap-south-1 Mumbai, Multi-AZ | Amazon EKS | Pay per use |
| Edge | CloudFront, AWS WAF with Bot Control, Shield Advanced, Virtual Waiting Room | Cloudflare | Pay per use |
| Images | S3 + Serverless Image Handler (resize, WebP/AVIF) behind CloudFront | Cloudinary, imgix | Pay per use |
| Analytics | S3 data lake + Glue + Athena; Redshift Serverless; dbt; QuickSight embedded for sellers; PostHog for product analytics | Snowflake, BigQuery; Metabase | Pay per use |
| AI | Amazon Personalize (recommendations); Bedrock (Claude) for listing quality, support assistant, semantic search embeddings; SageMaker for demand forecasting and RTO risk | Algolia Recommend; Vertex AI | Pay per use |
| Observability | OpenTelemetry, Pino, CloudWatch, X-Ray, Managed Grafana, Sentry (RUM) | Datadog | Pay per use |
| CI/CD, IaC | GitHub Actions + OIDC; Terraform; pnpm + Turborepo | GitLab CI; AWS CDK | Free tier |
| Testing | Vitest, Testcontainers, Pact, Playwright, k6 | Jest, Cypress, Gatling | Free |
| Backup and DR | Aurora PITR + Global Database (Hyderabad), AWS Backup with vault lock, S3 CRR | Snapshot copy | Pay per use |

## Key decisions and reasons

### PostgreSQL instead of MongoDB as the system of record

The original specification proposes MongoDB with optional RDS for accounting. The recommendation is **one PostgreSQL system of record** because:

- orders, stock, payments, settlements and the ledger need multi-row ACID transactions and constraints;
- product attributes vary by category, and **JSONB** with JSON Schema validation covers that without a second database;
- reporting, joins and row-level security for sellers are much simpler;
- one database means one backup, one DR plan and one skill set.

Keep **MongoDB Atlas** as an alternate only for the catalogue if the team strongly prefers documents; never for money or stock.

### Modular monolith with a few separately scaled services

- **commerce-core** holds all business modules (catalogue, pricing, cart, orders, inventory, payments, fulfilment, settlement, ledger, procurement, CRM, sellers).
- **search-api** and **storefront-bff** are separate because browsing traffic is 50 to 100 times checkout traffic and is served mostly from cache and OpenSearch.
- **Workers** (invoices, settlements, imports, indexing, integrations, notifications) scale on queue depth.
- Split a module into its own service only with evidence (for example inventory or orders at very high peak volume).

### Payments with marketplace splits

- **Razorpay Route** (or Cashfree Easy Split) moves each seller's share to a linked account with a hold until the return window closes; **Stripe Connect** does the same internationally.
- The platform never stores card data (PCI DSS SAQ A).
- **Cash on delivery** is supported with risk scoring (address quality, history) to reduce return-to-origin (RTO) losses.

### Logistics through an aggregator first

Shiprocket (or a similar aggregator) gives many couriers through one API: rate shopping, AWB, labels, tracking and reverse pickup. Direct courier contracts come later for the highest-volume lanes. **ONDC** is an additional sales channel via a seller-side network participant.

### India marketplace compliance

| Requirement | Design response |
| --- | --- |
| GST invoices per seller (the seller is the supplier) | Invoice series per seller GSTIN; HSN codes and GST rates per variant; place-of-supply rules |
| GST e-invoicing (IRN, QR) for B2B above the turnover threshold | GSP API; store IRN and signed QR |
| E-way bill for consignments above the value limit | Generated at shipment creation through the GSP |
| GST TCS by e-commerce operators (CGST Act section 52) | Deducted in settlement; monthly GSTR-8 data from reports |
| Income tax TDS by e-commerce operators (section 194-O) | Deducted in settlement; certificates to sellers |
| Platform commission invoices to sellers | Monthly GST invoice from the platform to each seller |
| Consumer Protection (E-Commerce) Rules 2020 | Seller details, country of origin, return and grievance information on listings; grievance officer workflow |
| Legal metrology (packaged goods) | Mandatory declarations as required attributes per category |
| DPDP Act 2023 | Consent, purpose limitation, rights requests, breach process, data in India |

Rates and thresholds change; keep them as dated configuration, not code, and confirm with a tax adviser.

## Architecture decisions to record as ADRs

| # | Decision | Chosen | Main alternate |
| --- | --- | --- | --- |
| 1 | Backend | NestJS modular monolith | Medusa 2; microservices |
| 2 | System of record | Aurora PostgreSQL | MongoDB + RDS |
| 3 | Search | OpenSearch | Algolia |
| 4 | Storefront | Next.js 16 | Remix |
| 5 | Payments | Razorpay Route + Stripe Connect | Cashfree Easy Split |
| 6 | Logistics | Aggregator (Shiprocket) first | Direct couriers |
| 7 | Stock reservation | Valkey atomic counters + PostgreSQL truth | Database row locks only |
| 8 | Events | EventBridge + SQS with outbox | MSK (Kafka) |
| 9 | Identity | Cognito, separate pools per user type | Auth0 |
| 10 | Compute | ECS Fargate | EKS |
| 11 | Recommendations | Amazon Personalize | Custom models |

## Open questions

- Inventory model: will the platform hold stock in its own warehouses (fulfilment by platform), or only sellers (fulfilment by seller), or both?
- B2B scope: credit terms, quotations, GST input credit flows, bulk ordering?
- Expected peak (orders per minute) during festive sales?
- Which marketplaces and channels to sync (ONDC, Amazon, Flipkart) for multi-channel sellers?
- Is international selling (multi-currency, cross-border shipping) in scope?
