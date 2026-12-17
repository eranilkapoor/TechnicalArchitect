# Tech Stack by Layer: Insurance Broking Platform (APAC)

> This document arranges the choices in the [target tech stack](Target-Tech-Stack.md) by architecture layer. The reasons for each choice are in that document and in the [technical architecture](Technical-Architecture.md). All diagrams are in the [diagram gallery](diagrams/README.md).

The stack has **12 layers**:

- **Layers 1 to 7** handle each request, from the user's browser down to the data, plus analytics and AI.
- **Layers 8 to 12** support every layer: identity, security, observability, infrastructure, and delivery.

[![Tech stack by layer](diagrams/png/hld-07-tech-stack-by-layer.png)](diagrams/png/hld-07-tech-stack-by-layer.png)

[SVG](diagrams/svg/hld-07-tech-stack-by-layer.svg) · [Mermaid source](diagrams/src/hld-07-tech-stack-by-layer.mmd)

## Contents

| # | Layer | Main technology |
| --- | --- | --- |
| 1 | [Presentation (UI)](#1-presentation-ui-layer) | React 19, TypeScript, MUI, AG Grid |
| 2 | [Edge and API gateway](#2-edge-and-api-gateway-layer) | CloudFront, WAF, ALB, YARP, BFF |
| 3 | [Application (backend)](#3-application-backend-layer) | .NET 10 modular monolith |
| 4 | [Integration and messaging](#4-integration-and-messaging-layer) | SQS, SNS, EventBridge, Wolverine, adapters |
| 5 | [Data](#5-data-layer) | Aurora PostgreSQL, Valkey, S3 |
| 6 | [Analytics and reporting](#6-analytics-and-reporting-layer) | QuickSight, Athena, Redshift Serverless |
| 7 | [AI](#7-ai-layer) | Amazon Bedrock, Textract, pgvector |
| 8 | [Identity and access](#8-identity-and-access-layer) | Cognito, OIDC, RBAC + ABAC |
| 9 | [Security and compliance](#9-security-and-compliance-layer) | Control Tower, KMS, GuardDuty, Security Hub |
| 10 | [Observability](#10-observability-layer) | OpenTelemetry, CloudWatch, Grafana |
| 11 | [Infrastructure and hosting](#11-infrastructure-and-hosting-layer) | ECS on Fargate, regional cells |
| 12 | [DevOps, quality and DR](#12-devops-quality-and-dr-layer) | GitHub Actions, Terraform, test suite, AWS Backup |

---

## 1. Presentation (UI) layer

Browser screens for staff, replacing the WinForms desktop app delivered over Citrix. The stack is chosen for dense forms, Excel-like grids and keyboard speed.

| Component | Primary | Alternate |
| --- | --- | --- |
| Framework | React 19 + TypeScript | Angular 21; Blazor for a .NET-only team |
| Build tool | Vite | Rspack |
| Routing | TanStack Router | React Router 7 |
| Server data | TanStack Query | RTK Query |
| Client state | Zustand | Redux Toolkit |
| Forms and validation | React Hook Form + Zod | Formik + Yup |
| Component library | MUI v7 | Ant Design 5, Fluent UI 2 |
| Data grid | AG Grid Enterprise or MUI X Data Grid Pro | Syncfusion, DevExpress, Telerik |
| Charts | Apache ECharts or MUI X Charts | Recharts, Highcharts |
| Rich text | TipTap | Quill |
| API client | Generated from OpenAPI (Orval or openapi-typescript) | Hand-written fetch |
| Internationalisation | i18next | FormatJS |
| Design system documentation | Storybook | Ladle |
| Hosting | Amazon S3 + CloudFront | AWS Amplify Hosting |
| Micro-frontends (later, if needed) | Module Federation via Rspack | single-spa |

## 2. Edge and API gateway layer

Where requests enter, are protected, are routed to the user's country cell, and are split between the new platform and the legacy system during migration.

| Component | Primary | Alternate |
| --- | --- | --- |
| CDN and edge | Amazon CloudFront | AWS Global Accelerator for distant countries |
| Edge protection | AWS WAF + AWS Shield | Cloudflare |
| Load balancing | Application Load Balancer | – |
| Strangler Fig routing (new or legacy) | YARP reverse proxy | – |
| Session handling | ASP.NET Core Backend-for-Frontend (BFF), tokens kept on the server, HttpOnly cookie in the browser | – |
| Partner APIs (insurers, banks) | Amazon API Gateway | Kong, Apigee |
| API style | REST, OpenAPI 3.1, URL versioning, RFC 9457 Problem Details | GraphQL (HotChocolate) for read-heavy dashboards; gRPC internally |
| Rate limiting | ASP.NET Core rate limiter (per user, per partner) | API Gateway usage plans |

## 3. Application (backend) layer

The business logic: a modular monolith of 10 business modules (Client & CRM, Placement & Broking, Policy Admin, Claims, Premium Accounting, Brokerage & Commission, Credit Control, Payments & Treasury, Master Data, Reporting), each with API, Application, Domain and Infrastructure layers.

| Component | Primary | Alternate |
| --- | --- | --- |
| Language and runtime | C# 14 on .NET 10 LTS, Linux ARM64 (Graviton) | Java 21/25 LTS + Spring Boot 3 |
| Architecture style | Modular monolith, Clean Architecture per module | Microservices, only for modules that need it |
| Command and query handling | Plain handler interfaces, or Wolverine | MediatR (commercial licence) |
| Object mapping | Mapperly (source generator) | Manual mapping |
| Validation | FluentValidation 12 + domain value objects | DataAnnotations |
| Configurable business rules | Versioned, effective-dated master data with maker-checker | Microsoft RulesEngine, NRules |
| Business workflow | Elsa Workflows 3 | AWS Step Functions, Camunda 8 |
| Background jobs | Hangfire on PostgreSQL | EventBridge Scheduler + ECS tasks or Lambda; Quartz.NET |
| Resilience | Microsoft.Extensions.Http.Resilience (Polly v8) | Polly |
| Document generation | QuestPDF (PDF), OpenXML SDK (Word), ClosedXML (Excel) | Gotenberg, Aspose, Syncfusion |
| Architecture rules in CI | ArchUnitNET or NetArchTest | NDepend |
| Local development | .NET Aspire | Docker Compose |

## 4. Integration and messaging layer

Events between modules, and connections to insurers, banks, payment providers, ERPs and messaging channels. For a broker this layer carries the most business risk.

| Component | Primary | Alternate |
| --- | --- | --- |
| Events between modules | Wolverine (or MassTransit) with a transactional outbox in PostgreSQL | – |
| Message broker | Amazon SQS + SNS | Amazon MQ (RabbitMQ), Amazon MSK (Kafka) |
| Events between country cells | Amazon EventBridge | – |
| Insurer APIs | Typed HttpClient adapter per insurer behind a common interface | MuleSoft, Boomi |
| Insurer and bank file exchange | AWS Transfer Family (SFTP into S3) | AWS B2B Data Interchange (EDI) |
| Online payment collection | Adyen or Stripe | 2C2P, Xendit, Razorpay, PayU |
| Local real-time payment rails | PayNow, DuitNow, PromptPay, QRIS, UPI, FPS, PayTo/NPP, InstaPay, VietQR | Direct bank integration |
| Remittances, refunds, payouts | Regional bank APIs, ISO 20022 pain.001 files | Airwallex, Wise Business |
| Email, SMS, WhatsApp | Amazon SES + AWS End User Messaging | Local SMS aggregators, Twilio |
| ERP / general ledger posting | Adapter per entity (SAP, NetSuite, Dynamics 365, Xero, MYOB, Tally) | Nightly journal file |
| Electronic signatures | Docusign, Adobe Acrobat Sign | Singpass, Aadhaar eSign, local certificate authorities |
| Sanctions screening | Screening API (LSEG World-Check, Dow Jones) | – |
| Data standard | ACORD terms for internal contracts | – |

## 5. Data layer

Operational data stores, deployed once per country cell so data stays where each regulator expects.

| Component | Primary | Alternate |
| --- | --- | --- |
| Main database | Amazon Aurora PostgreSQL, one schema per module, row-level security by legal entity | RDS for PostgreSQL (small cells), RDS for SQL Server |
| Data access | EF Core 10 (writes) + Dapper (heavy reads) | Npgsql, Marten |
| Financial records | Double-entry ledger, append-only journal lines | – |
| Flexible risk details | JSONB columns validated by JSON Schema | – |
| Identifiers | UUID v7 + human-readable business numbers | – |
| Cache | Amazon ElastiCache for Valkey + .NET HybridCache | ElastiCache for Redis OSS, MemoryDB |
| Search | PostgreSQL full-text search + pg_trgm | Amazon OpenSearch Service (Japanese, Korean, Chinese, Thai) |
| Document storage | Amazon S3 with Object Lock, lifecycle to Glacier; metadata in Aurora | Amazon EFS; SharePoint for co-editing |
| OCR and extraction | Amazon Textract | Bedrock Data Automation, Tesseract |
| Change data capture | Aurora zero-ETL to Redshift, or AWS DMS | Debezium on MSK |
| Oracle migration | AWS DMS + DMS Schema Conversion | Ora2Pg |

## 6. Analytics and reporting layer

Reports never query the live write database. Group dashboards only receive data each country allows to leave.

| Component | Primary | Alternate |
| --- | --- | --- |
| Operational lists in screens | AG Grid with server-side filtering, from Aurora read replicas | MUI X Data Grid |
| Reporting schema | Denormalised views and star schema (premium, brokerage, claims) | Materialized views |
| MIS dashboards | Amazon QuickSight, embedded, row-level security by entity and branch | Power BI, Apache Superset, Metabase |
| Paged and statutory reports | Bold Reports or Telerik Reporting | QuestPDF + ClosedXML |
| Data lake | S3 + AWS Glue + Amazon Athena, AWS Lake Formation for permissions | Snowflake, Databricks |
| Group data warehouse | Amazon Redshift Serverless | Snowflake |
| Ad-hoc questions | Athena, QuickSight Q | Excel on the reporting schema |

## 7. AI layer

An optional module behind an internal AI gateway, so business modules never call a model directly.

| Component | Primary | Alternate |
| --- | --- | --- |
| Language models | Amazon Bedrock (Anthropic Claude; cheaper models for classification), in-region where required | Open models hosted on Amazon SageMaker |
| .NET integration | Microsoft.Extensions.AI + AWS SDK for .NET | Semantic Kernel, Microsoft Agent Framework |
| Retrieval (RAG) | pgvector in Aurora, or Bedrock Knowledge Bases | OpenSearch vector search |
| Document intake | Amazon Textract + Bedrock | Bedrock Data Automation |
| Guardrails | Bedrock Guardrails (PII redaction, denied topics), human confirmation, prompt and output logging, evaluation sets | Custom filters |
| Use cases | Document extraction, quote comparison, email triage, Q&A over wordings, translation, renewal insights | – |
| AI for the migration | AWS Transform for .NET; Claude Code, Kiro, GitHub Copilot | .NET Upgrade Assistant |

---

## 8. Identity and access layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Sign-in broker | Amazon Cognito, one user pool per cell, federated to each company's directory (Entra ID, Okta, Active Directory) | Keycloak 26 on ECS; Okta or Entra ID alone |
| Protocol | OpenID Connect Authorization Code + PKCE, short-lived JWTs, BFF session cookie | – |
| Multi-factor authentication | Passkeys, FIDO2 keys, authenticator apps; step-up before approving payments | – |
| Authorization | ASP.NET Core policies: roles (RBAC) plus attributes (entity, branch, line, approval limit) (ABAC); maker-checker; segregation of duties | Amazon Verified Permissions (Cedar) |
| Data-level access | PostgreSQL row-level security + EF Core global query filters | – |
| Services and partners | OAuth 2.0 client credentials; mutual TLS for banks | – |
| Engineer access | AWS IAM Identity Center, short-lived credentials | – |

## 9. Security and compliance layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Account governance | AWS Control Tower + Organizations, account per country and environment | Custom Organizations setup |
| Data residency guard rails | Service control policies denying non-approved regions | Manual review |
| Encryption in transit | TLS 1.3 (1.2 minimum), AWS Certificate Manager, HSTS | mTLS via service mesh |
| Encryption at rest | AWS KMS customer-managed keys per country and data class | CloudHSM, external key store (XKS) |
| Field-level protection | KMS envelope encryption of national IDs and bank numbers; masking in UI and logs | pgcrypto |
| Secrets | AWS Secrets Manager with rotation; IAM task roles | HashiCorp Vault |
| Network | Private subnets, VPC endpoints / PrivateLink, AWS Network Firewall, AWS Verified Access | Site-to-site VPN, Direct Connect |
| Threat detection | GuardDuty, Security Hub, Detective | Wiz, Prisma Cloud |
| Vulnerability management | Amazon Inspector, Trivy | Snyk Container |
| Sensitive data discovery | Amazon Macie | Manual classification |
| Audit and evidence | CloudTrail, AWS Config, Audit Manager, Security Lake | Splunk, Microsoft Sentinel |
| Application security testing | SonarQube + CodeQL (SAST), Dependabot (SCA), OWASP ZAP (DAST), independent penetration tests | Checkmarx, Veracode, Snyk, Burp Suite |
| Standards and regulation | OWASP ASVS 5.0 Level 2; MAS TRM, APRA CPS 234 / 230, IRDAI, CERT-In, BNM RMiT, OJK, PDPA, DPDP Act, APPI | – |

## 10. Observability layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Instrumentation | OpenTelemetry via AWS Distro for OpenTelemetry (ADOT) | – |
| Logs | Serilog (JSON, PII masked) to CloudWatch Logs, archived to S3 | OpenSearch, Grafana Loki, Datadog |
| Metrics | CloudWatch metrics, or Amazon Managed Service for Prometheus | Datadog, New Relic |
| Traces | AWS X-Ray / CloudWatch Application Signals | Grafana Tempo, Jaeger |
| Dashboards | Amazon Managed Grafana | CloudWatch dashboards |
| Business audit trail | Append-only audit tables in Aurora, same transaction | Marten event store; S3 with Object Lock |
| Security events | CloudTrail + Security Hub, centralised in Security Lake | Splunk, Sentinel |
| Alerting and on-call | Amazon SNS to Teams or Slack; AWS Incident Manager | PagerDuty |
| Synthetic monitoring | CloudWatch Synthetics canaries | – |
| Local developer view | .NET Aspire dashboard | – |

## 11. Infrastructure and hosting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Compute | Amazon ECS on AWS Fargate, Graviton ARM64, Multi-AZ | Amazon EKS; AWS Lambda for event handlers and file parsers |
| Topology | Regional cells: Singapore hub plus in-country cells (for example India, Australia) | On-premises or AWS Outposts where a country insists |
| Container registry | Amazon ECR with cross-region replication to each cell | GitHub Container Registry |
| Connection pooling | RDS Proxy | – |
| Feature flags | AWS AppConfig | Unleash, LaunchDarkly |
| Cost control (FinOps) | AWS Budgets, Cost Anomaly Detection, Compute Savings Plans, Fargate Spot, scheduled non-prod shutdown | CloudZero, Vantage |
| Migration funding | AWS Migration Acceleration Program (MAP) | Partner-funded proof of concept |

## 12. DevOps, quality and DR layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Source control and CI/CD | GitHub + GitHub Actions, OIDC federation into AWS | AWS CodePipeline + CodeBuild, GitLab CI |
| Infrastructure as code | Terraform, one module per cell | AWS CDK in C#, CloudFormation |
| Database changes | EF Core migration bundles, reviewed as SQL | DbUp, Flyway, Liquibase |
| Release strategy | ECS blue/green, rolled out cell by cell | – |
| Environments | Dev, Test, UAT, Pre-prod, Prod per cell; preview environments per pull request | Dev, UAT, Prod |
| Unit and parity tests | xUnit v3 + Shouldly; Verify snapshot tests against legacy outputs | NUnit, MSTest, ApprovalTests |
| Integration and contract tests | Testcontainers + WebApplicationFactory; Pact | Docker Compose; Schemathesis |
| Frontend and end-to-end tests | Vitest + React Testing Library; Playwright | Jest; Cypress |
| Performance and accessibility tests | k6; axe-core | JMeter, NBomber; Lighthouse CI |
| Quality gates | SonarQube quality gate, coverage on domain code, architecture tests, vulnerability scans | – |
| Backup | AWS Backup with Vault Lock in a separate account; Aurora point-in-time restore | Veeam, Commvault, Rubrik |
| Disaster recovery | Aurora Global Database and S3 replication to a second in-country region where one exists | AWS Elastic Disaster Recovery |

---

## Layers that cross boundaries

- **Integration is separate from the backend** because insurer, bank and payment connections are the riskiest and fastest-changing part of a broking platform. Keeping them as adapters means a new insurer or country is a new adapter, not a change to business code.
- **Payments and documents span layers 3 to 5.** Their rules (ledger postings, templates) live in the backend, their providers in integration, and their storage (ledger tables, S3) in data. Some teams draw them as a separate "business capability services" layer.
- **Identity is separate from security** because it varies per country (a different directory and user pool per cell), while most security controls are the same everywhere.
- **Every layer is deployed per regional cell.** Only the group data platform and the regional operations view sit above the cells, and they receive only data each country allows to leave.
