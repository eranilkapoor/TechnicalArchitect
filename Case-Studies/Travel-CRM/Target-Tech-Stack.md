# Target Tech Stack: Travel Management CRM (multi-tenant SaaS)

December 2026 · Based on the [product plan](Plan.md), the [OpenAPI spec](openapi.yaml) and the [database schema](schema.sql) in this folder.

> The same choices arranged by architecture layer are in [Tech stack by layer](Tech-Stack-by-Layer.md). How they fit together is in the [technical architecture](Technical-Architecture.md). Diagrams are in the [diagram gallery](diagrams/README.md).

## Summary and guiding principles

**The recommended target is a multi-tenant SaaS built as a TypeScript modular monolith (NestJS on Node.js LTS) with a React 19 web app, Amazon Aurora PostgreSQL with row-level security per agency, and AWS in the Mumbai region, with supplier, payment and messaging integrations behind adapters.**

The product serves travel agencies, their partner sub-agencies, vendors and travellers, starting in India and growing internationally. The plan phases it from an MVP (leads, bookings, invoices) to supplier APIs, an itinerary builder, a vendor portal, mobile apps and AI.

Guiding principles:

1. **One language across the stack (TypeScript).** A small team can work on web, API, workers and mobile without switching languages, and types are shared from the API contract.
2. **Modular monolith first.** One deployable with strict module boundaries. Extract a service only when its scaling or release cadence really differs (the supplier gateway is the first candidate).
3. **Multi-tenant by design.** Every row, cache key, file and log line carries the tenant. Isolation is enforced by the database, not only by code.
4. **Suppliers are unreliable; design for it.** Timeouts, circuit breakers, caching of search results, idempotent bookings and compensation for partial failures.
5. **Never touch card data.** Hosted checkouts keep the platform in the lightest PCI DSS scope (SAQ A).
6. **Managed services over self-run servers.** A small team should operate product features, not clusters.

## Stack at a glance

| Concern | Primary choice | Alternate | Licence |
| --- | --- | --- | --- |
| Backend language and framework | TypeScript, NestJS 11 on Node.js LTS (24 or 26), ARM64 containers | Java 25 + Spring Boot; Laravel (PHP) | Free |
| Architecture style | Modular monolith, multi-tenant (pool model by default, silo for large tenants) | Microservices for supplier gateway and notifications later | Free |
| Agency web app | React 19 + TypeScript + Vite | Angular 21 | Free |
| Traveller trip pages | Next.js 16 (server rendering for shareable, fast pages) | Astro | Free |
| Mobile apps | Expo (React Native) | Flutter | Free |
| UI components | shadcn/ui (Radix) + Tailwind CSS; TanStack Table; dnd-kit for the drag-and-drop itinerary builder | MUI v7; Ant Design | Free |
| Data fetching and forms | TanStack Query; React Hook Form + Zod | RTK Query; Formik | Free |
| API style | REST, OpenAPI 3.1, versioned (`/api/v1`) | GraphQL for the mobile app | Free |
| ORM and validation | Prisma (with a tenant client extension); Zod schemas shared with the UI | Drizzle ORM; TypeORM | Free |
| Primary database | Amazon Aurora PostgreSQL, row-level security per tenant | Aurora MySQL (closest to the current `schema.sql`) | Pay per use |
| Cache, queues for jobs | Amazon ElastiCache for Valkey; BullMQ for background jobs | Redis OSS; SQS-only jobs | Pay per use |
| Search | Amazon OpenSearch Service (hotels, destinations, activities, customers) | PostgreSQL full-text + pg_trgm for the MVP | Pay per use |
| Events | Transactional outbox, Amazon SQS + SNS, EventBridge for schedules | Amazon MQ (RabbitMQ) | Pay per use |
| Long-running booking saga | Saga state in PostgreSQL driven by the worker | AWS Step Functions | Free / per transition |
| Travel supply | Amadeus (Self-Service, then Enterprise), Travelport, TBO; Hotelbeds, Expedia Rapid for hotels | Consolidator APIs per market; direct vendor contracts | Per transaction / contract |
| Payments | Razorpay (India), Stripe (international), PayPal; UPI | Cashfree, PayU | Per transaction |
| Messaging | WhatsApp Business Platform (Cloud API, directly or via a BSP such as Gupshup or Interakt); Amazon SES; SMS via AWS End User Messaging | Twilio; MSG91 | Per message |
| Accounting | Tally, Zoho Books, QuickBooks adapters | CSV journal export | Varies |
| Documents | PDF itineraries, vouchers and invoices with React-PDF or Playwright (HTML to PDF); stored in S3 | Gotenberg; DocRaptor | Free / paid |
| Identity | Amazon Cognito (tenant claims, MFA, passkeys); SAML/OIDC SSO for enterprise tenants | Auth0; Keycloak; Clerk | Per monthly active user |
| Authorization | RBAC per tenant (owner, admin, agent, partner manager, finance, vendor) plus row-level security | CASL policies; Amazon Verified Permissions | Free |
| Hosting | Amazon ECS on AWS Fargate (Graviton), Mumbai (ap-south-1), Multi-AZ | Amazon EKS; AWS App Runner for the MVP | Pay per use |
| Edge | CloudFront, AWS WAF, Shield, Route 53 (tenant subdomains and custom domains) | Cloudflare | Pay per use |
| Observability | OpenTelemetry, Pino logs, CloudWatch, X-Ray, Managed Grafana; Sentry for web and mobile | Datadog; New Relic | Pay per use |
| CI/CD and IaC | GitHub Actions with OIDC to AWS; Terraform; pnpm + Turborepo monorepo | GitLab CI; AWS CDK | Free tier + minutes |
| Testing | Vitest, Testcontainers, Pact (supplier contracts), Playwright, k6 | Jest; Cypress | Free |
| Code quality and security | SonarQube, CodeQL, Dependabot, Trivy | Snyk | Free / paid |
| Analytics | Embedded Amazon QuickSight for tenant dashboards; S3 + Athena data lake | Metabase (embedded); Superset | Per session / free |
| AI | Amazon Bedrock (Anthropic Claude) for itinerary drafts and assistant; SageMaker for lead scoring; pgvector for retrieval | OpenAI or Azure OpenAI; Vertex AI | Per token |
| Backup and DR | Aurora backups + Aurora Global Database to Hyderabad (ap-south-2); S3 cross-region replication; AWS Backup | Snapshot copy only | Pay per use |

## Key decisions and reasons

### Backend: NestJS modular monolith on Node.js

- The existing plan already lists Node.js, and the founding team's skills are React and Node.js.
- NestJS gives structure (modules, dependency injection, guards, interceptors) that maps directly to bounded contexts and to tenant and role checks.
- Node.js handles the main workload well: many concurrent I/O-bound calls to suppliers, payment providers and messaging APIs.
- **Choose Java and Spring Boot instead** if the team is Java-first or an enterprise buyer requires it. **Avoid Laravel** if the mobile app and AI work are planned in TypeScript, to keep one language.

### Database: Aurora PostgreSQL instead of MySQL

- The current [schema.sql](schema.sql) targets MySQL 8. PostgreSQL is recommended because **row-level security** gives database-enforced tenant isolation, **JSONB** suits supplier payloads and flexible itinerary items, and **pgvector** supports AI retrieval in the same database.
- The schema ports easily: `CHAR(36)` IDs become native `uuid`, `ENUM` columns become check constraints or PostgreSQL enums, and `partner_id` becomes `tenant_id` plus `partner_id`.
- **Keep Aurora MySQL** if the team already has MySQL expertise and is willing to enforce tenant filters only in the application (with tests).

### Multi-tenancy: pool model first, silo when needed

- **Pool** (shared tables, `tenant_id` and RLS) for most agencies: cheapest and simplest to operate.
- **Bridge** (schema per tenant) for enterprise customers who want logical separation and their own encryption key.
- **Silo** (dedicated cluster or region) for very large or regulated customers. The same code runs in all three; only the connection routing changes.

### Supplier integration through a gateway with adapters

- Each supplier (Amadeus, Travelport, TBO, Hotelbeds, Expedia Rapid, direct vendors) has its own adapter behind a common interface: search, price, hold, book, cancel, retrieve.
- Search results are cached in Valkey for a few minutes, which cuts supplier costs ("look-to-book" ratios) and latency.
- Note: issuing airline tickets needs IATA accreditation or a consolidator. Most small agencies start through a consolidator such as TBO.

### Payments: hosted checkout and webhooks

- Razorpay for India (UPI, cards, net banking, EMI), Stripe for international cards, PayPal where travellers expect it.
- Card data never touches the platform (PCI DSS SAQ A). Webhooks are verified and confirmed by calling the provider's API.

### Messaging: WhatsApp first

- In India, travellers and agents live on WhatsApp. The WhatsApp Business Platform delivers quotes, payment links, vouchers and reminders with approved templates. Email (SES) and SMS are the fallbacks.

### Hosting: ECS on Fargate in Mumbai

- No servers or Kubernetes to run. Mumbai keeps personal data in India for Indian customers under the Digital Personal Data Protection (DPDP) Act 2023, and Hyderabad provides in-country disaster recovery.
- For an MVP with very few tenants, **AWS App Runner** is simpler still; move to ECS when you need private networking, workers and blue/green releases.

## India-specific requirements

| Requirement | Design response |
| --- | --- |
| GST on tour packages, hotel and air services | Tax engine with HSN/SAC codes, place-of-supply rules, CGST/SGST/IGST split |
| GST e-invoicing for B2B invoices above the turnover threshold | Integration with the Invoice Registration Portal (IRP) through a GST Suvidha Provider; store the IRN and QR code |
| TCS on overseas tour packages (Income Tax Act section 206C(1G)) | Collect and show TCS on invoices; capture the traveller's PAN; quarterly TCS returns from reports |
| DPDP Act 2023 | Consent records, purpose limitation, data principal rights (access, correction, erasure), breach reporting process, data in India |
| GDPR for EU travellers | Same controls as DPDP plus data processing agreements and transfer safeguards |
| PCI DSS | Hosted checkout only (SAQ A); no card data stored |

## Architecture decisions to record as ADRs

| # | Decision | Chosen | Main alternate |
| --- | --- | --- | --- |
| 1 | Backend platform | NestJS on Node.js LTS | Spring Boot |
| 2 | Architecture style | Modular monolith | Microservices |
| 3 | Tenancy model | Pool with RLS, bridge and silo tiers | Database per tenant for all |
| 4 | Database | Aurora PostgreSQL | Aurora MySQL |
| 5 | Supplier integration | Gateway with adapter per supplier | iPaaS |
| 6 | Payments | Razorpay + Stripe + PayPal behind one interface | Single gateway |
| 7 | Identity | Cognito with tenant claims | Auth0, Keycloak |
| 8 | Compute | ECS on Fargate | EKS, App Runner |
| 9 | Search | OpenSearch (after MVP) | PostgreSQL full-text |
| 10 | Mobile | Expo React Native | Flutter |
| 11 | AI | Bedrock behind an internal AI service | Direct vendor APIs |

## Open questions

- Which markets after India, and do any enterprise tenants need data in their own country?
- Will the platform issue airline tickets itself (IATA) or through consolidators?
- Which suppliers are mandatory for the first agencies (hotel bedbank, GDS, local transport)?
- Is a white-label traveller app (agency-branded) required?
- Pricing tiers and their limits (users, bookings, supplier calls) per tenant.
