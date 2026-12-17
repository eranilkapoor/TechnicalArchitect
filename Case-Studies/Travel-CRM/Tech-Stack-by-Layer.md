# Tech Stack by Layer: Travel Management CRM

> This document arranges the choices in the [target tech stack](Target-Tech-Stack.md) by architecture layer. The reasons are in that document and in the [technical architecture](Technical-Architecture.md). All diagrams are in the [diagram gallery](diagrams/README.md).

The stack has **12 layers**:

- **Layers 1 to 7** handle each request, from the browser or phone down to the data, plus analytics and AI.
- **Layers 8 to 12** support every layer: identity, security, observability, infrastructure and delivery.

[![Tech stack by layer](diagrams/png/hld-00-tech-stack-by-layer.png)](diagrams/png/hld-00-tech-stack-by-layer.png)

[SVG](diagrams/svg/hld-00-tech-stack-by-layer.svg) · [Mermaid source](diagrams/src/hld-00-tech-stack-by-layer.mmd)

---

## 1. Presentation (UI) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Agency CRM app | React 19 + TypeScript + Vite | Angular 21 |
| Traveller trip pages | Next.js 16 (server rendering, shareable links) | Astro |
| Vendor portal | React SPA (shared design system) | – |
| Mobile apps | Expo (React Native) for agents and travellers | Flutter |
| Components and styling | shadcn/ui (Radix) + Tailwind CSS | MUI v7, Ant Design |
| Tables and drag-and-drop | TanStack Table; dnd-kit (itinerary builder) | AG Grid |
| Server data / client state | TanStack Query / Zustand | RTK Query / Redux Toolkit |
| Forms and validation | React Hook Form + Zod (shared with the API) | Formik + Yup |
| Rich text and maps | TipTap; Google Maps / Places | Mapbox |
| Internationalisation | i18next, multi-currency formatting | FormatJS |
| Hosting | S3 + CloudFront | Amplify Hosting, Vercel |

## 2. Edge and API gateway layer

| Component | Primary | Alternate |
| --- | --- | --- |
| CDN and edge | Amazon CloudFront | Cloudflare |
| Edge protection | AWS WAF + Shield Standard | Cloudflare WAF |
| DNS and tenant domains | Route 53 wildcard subdomains, custom domains with ACM certificates | Cloudflare for SaaS |
| Load balancing | Application Load Balancer | – |
| Session handling | NestJS Backend-for-Frontend (HttpOnly cookie, tenant resolution) | Tokens in the SPA (not recommended) |
| Partner API and webhooks | Amazon API Gateway (API keys, usage plans) | Kong |
| API style | REST, OpenAPI 3.1, `/api/v1`, Problem Details errors, idempotency keys | GraphQL for mobile |

## 3. Application (backend) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Language and runtime | TypeScript on Node.js LTS (24 or 26), ARM64 | Java 25 + Spring Boot |
| Framework and style | NestJS 11 modular monolith, 13 modules | Microservices later for supplier gateway |
| ORM | Prisma with a tenant client extension | Drizzle, TypeORM |
| Validation | Zod (shared contracts), class-validator where needed | Joi |
| Background jobs | BullMQ on Valkey | SQS-driven workers |
| Booking orchestration | Saga with state in PostgreSQL | AWS Step Functions |
| Pricing and tax | Pricing engine: net cost, markup rules, GST (CGST/SGST/IGST), TCS | Rules engine (json-rules-engine) |
| Resilience | cockatiel (retries, circuit breakers, timeouts, bulkheads) | opossum |
| Documents | React-PDF or Playwright HTML-to-PDF for itineraries, vouchers, invoices | Gotenberg |
| Module boundary checks | dependency-cruiser or eslint-plugin-boundaries in CI | Nx module boundaries |

## 4. Integration and messaging layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Internal events | Transactional outbox → Amazon SQS + SNS | Amazon MQ |
| Schedules | Amazon EventBridge Scheduler | BullMQ repeatable jobs |
| Flights | Amadeus, Travelport, TBO (consolidator) | Other consolidators per market |
| Hotels | Hotelbeds, Expedia Rapid, TBO hotels | Direct hotel contracts |
| Direct vendors | Vendor portal, rate-sheet import (CSV/Excel) | Channel managers |
| Payments | Razorpay (India), Stripe (international), PayPal | Cashfree, PayU |
| Messaging | WhatsApp Business Platform (Cloud API or BSP), Amazon SES, SMS via AWS End User Messaging | Twilio, MSG91 |
| Accounting | Tally, Zoho Books, QuickBooks adapters | CSV journal export |
| GST e-invoicing | GST Suvidha Provider API to the IRP | Manual upload |
| External CRM and leads | HubSpot, Zoho CRM sync; Meta and Google lead ad webhooks | Zapier for small tenants |

## 5. Data layer

| Component | Primary | Alternate |
| --- | --- | --- |
| System of record | Aurora PostgreSQL, schema per module, RLS per tenant | Aurora MySQL |
| Connection pooling | RDS Proxy | PgBouncer |
| Cache, sessions, queues | ElastiCache for Valkey | Redis OSS |
| Search | Amazon OpenSearch Service | PostgreSQL full-text + pg_trgm (MVP) |
| Files | S3 (tenant prefixes, lifecycle rules) | – |
| Supplier logs | JSONB tables partitioned by month, masked | S3 + Athena |
| Vectors for AI | pgvector in Aurora | OpenSearch vector search |

## 6. Analytics and reporting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Operational reports | SQL views on the Aurora read replica | – |
| Tenant dashboards | Amazon QuickSight embedded (row-level security by tenant) | Metabase embedded |
| Platform analytics | S3 data lake + AWS Glue + Athena | Snowflake, BigQuery |
| Product analytics | PostHog | Mixpanel, Amplitude |
| Exports | Excel (ExcelJS) and PDF | – |

## 7. AI layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Language models | Amazon Bedrock (Anthropic Claude) | OpenAI, Azure OpenAI |
| AI access | Internal AI service: prompts, logging, cost limits per tenant | Direct calls (not recommended) |
| Retrieval | pgvector over catalogue and packages | Bedrock Knowledge Bases |
| Lead scoring | Amazon SageMaker (gradient boosting) | BigQuery ML |
| Guardrails | Bedrock Guardrails, Zod-validated structured output, human review | Custom filters |
| Use cases | Itinerary drafts, lead scoring, WhatsApp trip assistant, message triage, content drafts | – |

---

## 8. Identity and access layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Identity provider | Amazon Cognito (tenant claims, MFA, passkeys) | Auth0, Keycloak, Clerk |
| Enterprise SSO | SAML / OIDC federation per tenant | – |
| Traveller access | Signed, expiring trip links with optional OTP | Customer accounts |
| Authorization | Roles per tenant + NestJS guards + RLS + partner scope | CASL, Amazon Verified Permissions |

## 9. Security and compliance layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Encryption | KMS for all stores; per-tenant keys for enterprise; field-level encryption for passport data | – |
| Secrets | AWS Secrets Manager | HashiCorp Vault |
| Threat detection | GuardDuty, Security Hub, CloudTrail, Config, Inspector | Wiz |
| Application security | OWASP ASVS Level 2; SonarQube, CodeQL, Dependabot, Trivy, OWASP ZAP | Snyk |
| Payments | PCI DSS SAQ A (hosted checkout only) | – |
| Privacy | DPDP Act 2023, GDPR: consent, rights requests, retention, breach process | – |

## 10. Observability layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Instrumentation | OpenTelemetry (ADOT) | – |
| Logs | Pino JSON → CloudWatch Logs | Grafana Loki, Datadog |
| Metrics and traces | CloudWatch, X-Ray | Prometheus, Tempo |
| Dashboards | Amazon Managed Grafana (per tenant, per supplier) | CloudWatch dashboards |
| Frontend and mobile | Sentry | Datadog RUM |
| Alerting | SNS → Slack; PagerDuty | Opsgenie |

## 11. Infrastructure and hosting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Compute | ECS on Fargate, Graviton | EKS; App Runner for the MVP |
| Regions | ap-south-1 Mumbai primary, ap-south-2 Hyderabad DR | – |
| Accounts | AWS Organizations, account per environment | – |
| Registry | Amazon ECR | GitHub Container Registry |
| Feature flags | AWS AppConfig | Unleash, LaunchDarkly |
| Cost | Budgets, Cost Anomaly Detection, Savings Plans, Fargate Spot for non-prod, per-tenant cost allocation | – |

## 12. DevOps, quality and DR layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Repository | pnpm + Turborepo monorepo | Nx |
| CI/CD | GitHub Actions with OIDC to AWS | GitLab CI |
| Infrastructure as code | Terraform | AWS CDK |
| Database migrations | Prisma Migrate | Atlas |
| Tests | Vitest, Testcontainers, Pact, Playwright, k6 | Jest, Cypress |
| Release | ECS blue/green with canary, feature flags per tenant | – |
| Backup and DR | Aurora PITR + Global Database, AWS Backup with vault lock, S3 replication | Snapshot copies |
