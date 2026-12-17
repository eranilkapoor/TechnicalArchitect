# Tech Stack by Layer: Multi-vendor E-commerce ERP and CRM

> This document arranges the choices in the [target tech stack](Target-Tech-Stack.md) by architecture layer. The reasons are in that document and in the [technical architecture](Technical-Architecture.md). All diagrams are in the [diagram gallery](diagrams/README.md).

The stack has **12 layers**:

- **Layers 1 to 7** handle each request, from the shopper's browser or the seller's console down to the data, plus analytics and AI.
- **Layers 8 to 12** support every layer: identity, security, observability, infrastructure and delivery.

[![Tech stack by layer](diagrams/png/hld-00-tech-stack-by-layer.png)](diagrams/png/hld-00-tech-stack-by-layer.png)

[SVG](diagrams/svg/hld-00-tech-stack-by-layer.svg) · [Mermaid source](diagrams/src/hld-00-tech-stack-by-layer.mmd)

---

## 1. Presentation (UI) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Storefront (B2C and B2B) | Next.js 16 (server components, ISR, edge caching) | Remix / React Router 7 |
| Admin and ERP console | React 19 + Vite SPA | Angular 21 |
| Seller center | React 19 + Vite SPA | – |
| POS | React PWA, offline-first (IndexedDB, background sync), barcode and thermal printer support | Native Android app |
| Mobile apps | Expo (React Native): shopper app, delivery app | Flutter |
| Components | shadcn/ui + Tailwind (storefront); AG Grid (back office) | MUI v7 |
| Data and forms | TanStack Query; React Hook Form + Zod | RTK Query; Formik |
| Charts | Apache ECharts | Recharts |
| Internationalisation | next-intl / i18next; INR first, multi-currency later | FormatJS |

## 2. Edge and API gateway layer

| Component | Primary | Alternate |
| --- | --- | --- |
| CDN | Amazon CloudFront (pages, images, static assets) | Cloudflare, Akamai |
| Protection | AWS WAF with Bot Control and Fraud Control (account takeover), Shield Advanced | Cloudflare |
| Peak control | Virtual Waiting Room on AWS | Queue-it |
| Load balancing | Application Load Balancer | – |
| Storefront aggregation | storefront-bff (NestJS) with response caching | GraphQL gateway |
| Seller and partner APIs | Amazon API Gateway (usage plans per seller) | Kong |
| API style | REST, OpenAPI 3.1, idempotency keys, Problem Details | GraphQL for catalogue |

## 3. Application (backend) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Runtime and framework | Node.js LTS + NestJS 11, ARM64 | Medusa 2; Spring Boot |
| Style | commerce-core modular monolith (12 modules) + search-api + workers | Microservices |
| ORM | Prisma or Drizzle | TypeORM |
| Jobs | BullMQ on Valkey; SQS consumers | – |
| Pricing and promotions | Price lists, tier pricing, coupon and promotion engine | json-rules-engine |
| Tax | GST engine (HSN, rate, place of supply), TCS and TDS in settlement | Third-party tax API |
| Documents | Invoices, credit notes, labels, settlement statements as PDF (React-PDF / Playwright) | Gotenberg |
| Resilience | cockatiel (timeouts, retries, circuit breakers) | opossum |

## 4. Integration and messaging layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Business events | Outbox → Amazon EventBridge + SQS/SNS | Amazon MSK |
| Clickstream | Kinesis Data Streams + Firehose | Segment, RudderStack |
| Payments | Razorpay (Route splits, UPI, cards, EMI), Stripe Connect, COD | Cashfree Easy Split, PayU |
| Logistics | Shiprocket, Delhivery, BlueDart, India Post | ClickPost, direct contracts |
| Channels | ONDC (through a seller-side network participant), Google and Meta feeds | Multi-channel tools (Unicommerce) |
| GST | GST Suvidha Provider for e-invoice (IRN) and e-way bill | Direct NIC APIs |
| Accounting | Tally, Zoho Books | NetSuite, SAP Business One |
| Engagement | WhatsApp Business Platform, SES, SMS, FCM/APNs; MoEngage or WebEngage | Twilio, Braze, Customer.io |
| Support | Built-in tickets | Freshdesk, Zendesk |

## 5. Data layer

| Component | Primary | Alternate |
| --- | --- | --- |
| System of record | Aurora PostgreSQL (schema per module, RLS by seller, JSONB attributes) | MongoDB Atlas (catalogue only) |
| Pooling | RDS Proxy | PgBouncer |
| Search | Amazon OpenSearch Service (keyword + vector) | Algolia, Typesense |
| Cache and counters | ElastiCache for Valkey (cluster mode) | Redis OSS |
| Media and files | S3 + Serverless Image Handler + CloudFront | Cloudinary |
| Change data capture | AWS DMS or Aurora zero-ETL to Redshift | Debezium |

## 6. Analytics and reporting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Data lake | S3 + AWS Glue + Athena | – |
| Warehouse | Amazon Redshift Serverless | Snowflake, BigQuery |
| Transformations | dbt | AWS Glue jobs |
| Seller and management dashboards | Amazon QuickSight embedded (RLS by seller) | Metabase, Superset |
| Product analytics and A/B tests | PostHog | Amplitude, Optimizely |
| Operational reports | Aurora reader replicas, exports to Excel | – |

## 7. AI layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Recommendations | Amazon Personalize | Algolia Recommend, custom models |
| Semantic search | Bedrock embeddings + OpenSearch vector search | – |
| Language models | Amazon Bedrock (Anthropic Claude) | OpenAI, Vertex AI |
| Forecasting | Amazon SageMaker (time-series models such as Chronos) | Statsforecast on Fargate |
| Risk scoring | SageMaker models for COD/RTO risk and seller anomalies | Third-party fraud tools |
| Guardrails | Internal AI service, Bedrock Guardrails, human approval for catalogue changes | – |

---

## 8. Identity and access layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Shoppers | Cognito: phone OTP, Google, Apple, passkeys | Auth0, Firebase Auth |
| Staff | Cognito federated to Entra ID or Google Workspace, MFA | Okta |
| Sellers | Cognito pool with organisations and sub-users, MFA | – |
| Machines | OAuth client credentials (API Gateway, Cognito) | – |
| Authorization | Permission sets per role; RLS by seller; per-seller API scopes | CASL, Verified Permissions |

## 9. Security and compliance layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Encryption and secrets | KMS, Secrets Manager, field-level encryption for bank and ID data | Vault |
| Detection | GuardDuty, Security Hub, CloudTrail, Config, Macie | Wiz |
| AppSec | OWASP ASVS L2; SonarQube, CodeQL, Dependabot, Trivy, OWASP ZAP | Snyk |
| Payments | PCI DSS SAQ A (hosted checkout) | – |
| Regulation | GST (e-invoice, e-way bill, TCS), income tax TDS (194-O), Consumer Protection (E-Commerce) Rules, Legal Metrology, DPDP Act | – |

## 10. Observability layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Instrumentation | OpenTelemetry (ADOT) | – |
| Logs, metrics, traces | Pino → CloudWatch; X-Ray | Datadog |
| Dashboards | Managed Grafana (business and technical SLOs) | CloudWatch dashboards |
| Real user monitoring | Sentry, Core Web Vitals | CloudWatch RUM |
| Alerting | SNS → Slack, PagerDuty | Opsgenie |

## 11. Infrastructure and hosting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Compute | ECS on Fargate (Graviton) | EKS |
| Regions | ap-south-1 Mumbai; ap-south-2 Hyderabad warm standby | – |
| Accounts | AWS Organizations per environment | – |
| Feature flags | AWS AppConfig | LaunchDarkly, Unleash |
| Cost | Savings Plans, Fargate Spot for workers and non-prod, scheduled scale-down, cost per order metric | – |

## 12. DevOps, quality and DR layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Repository | pnpm + Turborepo monorepo | Nx |
| CI/CD | GitHub Actions + OIDC; ECS blue/green with canary | GitLab CI |
| IaC | Terraform | AWS CDK |
| Tests | Vitest, Testcontainers, Pact, Playwright, k6 (peak tests) | Jest, Cypress, Gatling |
| Backup and DR | Aurora PITR + Global Database; AWS Backup vault lock; S3 CRR; game days before sales | – |
