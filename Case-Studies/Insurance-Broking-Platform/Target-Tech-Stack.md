# Target tech stack for the modernized insurance broking platform

Dec 16, 2026 · @Anil

> Converted from the original Word document, kept in [source/Target-Tech-Stack.docx](source/Target-Tech-Stack.docx). The same choices arranged by architecture layer (UI, edge, backend, integration, data, analytics, AI, identity, security, observability, infrastructure, DevOps) are in [Tech stack by layer](Tech-Stack-by-Layer.md).

## Summary and guiding principles

**The recommended target is a web-based modular monolith on .NET 10 LTS (ASP.NET Core) with a React + TypeScript frontend, Amazon Aurora PostgreSQL as the database, Amazon Cognito (or Keycloak) for single sign-on, and AWS as the cloud, deployed as one codebase into several AWS Asia Pacific regions so each country's data stays where its regulator expects.** Every layer below has one primary choice and one alternate, with the reason for each.

The platform being replaced is a 25-year-old WinForms / .NET Framework desktop application on Oracle, delivered to internal B2B staff over Citrix. It has no customer-facing portal, and it serves broking teams across the APAC region. That shapes the choices: the new system needs strong forms, grids, workflow, audit and finance accuracy, multi-country and multi-currency support, and per-country data residency. It does not need consumer-scale traffic.

Seven principles decide every choice in this doc:

- **Reuse the team's C# skills and the existing business logic.** Staying on .NET avoids retranslating premium, brokerage, endorsement and accounting rules into another language.

- **AWS-native managed services first.** Use managed AWS services (Aurora, ECS Fargate, S3, Cognito, SQS) wherever they fit, so the client pays AWS instead of running servers, Citrix and DBAs.

- **One codebase, many countries.** Country rules (currency, tax, language, documents, regulator reports) are configuration, not forks of the code.

- **Data residency by design.** Each country's data lives in the AWS region its rules require, enforced by account and region guard rails, not by developer discipline.

- **Long-term support only.** Every core component is an LTS or enterprise-supported release, because an insurance platform lives 10+ years.

- **Open source first, paid only where it pays back.** Paid licences are limited to the UI grid, a few libraries and AWS services, which save more effort than they cost.

- **Modular monolith first, microservices later.** One deployable with strict module boundaries keeps infrastructure and DevOps cost low; a module can be split out when it has a real scaling reason.

Versions are as of December 2026: .NET 10 is the current LTS (supported to November 2028; .NET 11 is a short-term release), React is at 19.3, and PostgreSQL 18 and 19 are both supported ([.NET support policy](https://dotnet.microsoft.com/platform/support/policy/dotnet-core), [React 19.3](https://react.dev/blog/2026/09/09/react-19-3), [PostgreSQL versioning](https://www.postgresql.org/support/versioning)).

## Running across APAC countries

**Deploy the same platform as regional "cells": one stack per AWS region where a country's rules require local hosting, and a shared hub in Singapore for countries that allow regional hosting.** Each cell has its own database, storage, keys and backups; only aggregated or permitted data flows to a group reporting layer.

### Countries, AWS regions and regulators

AWS Asia Pacific regions as of December 2026 are listed on the [AWS Regions page](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html). Regions launched after March 2019 must be enabled (opted in) per account before use. The regulator and law columns are starting points to confirm with local counsel in each country.

| Country | AWS region for production | Second region for DR | Insurance regulator | Main data protection law |
| --- | --- | --- | --- | --- |
| Singapore (hub) | ap-southeast-1 Singapore | Multi-AZ in region; copy backups elsewhere only if allowed | MAS (Technology Risk Management Guidelines, Outsourcing Guidelines) | PDPA 2012 |
| India | ap-south-1 Mumbai | ap-south-2 Hyderabad | IRDAI (cyber security guidelines); CERT-In directions | DPDP Act 2023 and DPDP Rules |
| Australia | ap-southeast-2 Sydney | ap-southeast-4 Melbourne | APRA (CPS 234, CPS 230), ASIC for broker licensing | Privacy Act 1988 |
| New Zealand | ap-southeast-6 New Zealand | Sydney, if allowed | FMA, RBNZ | Privacy Act 2020 |
| Japan | ap-northeast-1 Tokyo | ap-northeast-3 Osaka | FSA | APPI |
| South Korea | ap-northeast-2 Seoul | Multi-AZ in region | FSC / FSS | PIPA |
| Hong Kong | ap-east-1 Hong Kong | Multi-AZ in region | Insurance Authority | PDPO |
| Taiwan | ap-east-2 Taipei | Multi-AZ in region | FSC | PDPA |
| Malaysia | ap-southeast-5 Malaysia | Multi-AZ in region | Bank Negara Malaysia (RMiT) | PDPA 2010 (amended 2024) |
| Indonesia | ap-southeast-3 Jakarta | Multi-AZ in region | OJK | PDP Law 27/2022 |
| Thailand | ap-southeast-7 Thailand | Multi-AZ in region | OIC | PDPA 2019 |
| Philippines | No AWS region; Singapore hub | Singapore Multi-AZ | Insurance Commission | Data Privacy Act 2012 |
| Vietnam | No AWS region; Singapore hub, subject to local localisation rules | Singapore Multi-AZ | Ministry of Finance | Personal Data Protection Law (2025) |
| Mainland China (if in scope) | AWS China (Beijing / Ningxia), a separate partition run by local partners | Same partition | NFRA | PIPL, cross-border transfer rules |

### What changes in the design for multi-country

- **Tenancy:** a legal entity (country company) is the tenant. Every table carries entity_id, enforced with PostgreSQL row-level security so a Malaysia user can never read Australian records, even in a shared hub database.

- **Country configuration:** currency, tax regime (GST, VAT, SST, consumption tax, stamp duty), number formats, fiscal year, public holidays, document templates, regulator returns, numbering series and approval limits are configured per entity.

- **Multi-currency:** every amount stores its currency; FX rates are captured daily with the rate used stored on each transaction; group reporting converts to a reporting currency (for example USD or SGD).

- **Languages and time zones:** UI in English plus local languages (Japanese, Korean, Traditional and Simplified Chinese, Thai, Bahasa, Vietnamese) via i18next; timestamps stored in UTC and shown in each user's time zone.

- **Cross-border placements:** a risk placed by Singapore with an Australian insurer for an Indonesian client is common. The data model keeps the client's home entity, the placing entity and the insurer's country separate, and only shares the fields each party needs.

- **Guard rails:** AWS Organizations service control policies block resource creation outside approved regions for each country's accounts, so residency can't be broken by accident.

- **Group view:** management dashboards read from a group reporting store that receives only data each country allows to leave (often aggregated or pseudonymised).

## Stack at a glance

One row per concern; the sections below give the reasons.

| Concern | Primary choice | Alternate | Licence cost |
| --- | --- | --- | --- |
| Backend language and framework | C# 14, ASP.NET Core on .NET 10 LTS, ARM64 (Graviton) containers | Java 21/25 LTS + Spring Boot 3 | Free |
| Architecture style | Modular monolith, Clean Architecture per module, Strangler Fig migration, regional cells | Microservices (only for modules that need it) | Free |
| Legacy code modernization | AWS Transform for .NET + AI coding assistants | .NET Upgrade Assistant; manual porting | AWS service / per seat |
| Frontend framework | React 19 + TypeScript + Vite | Angular 21 (LTS releases) | Free |
| UI components and data grid | MUI v7 + MUI X Data Grid Pro, or AG Grid Enterprise | Ant Design + AG Grid; Syncfusion / DevExpress / Telerik | Grid licence per developer |
| Frontend hosting | Amazon S3 + Amazon CloudFront | AWS Amplify Hosting | Pay per use |
| Frontend state and forms | TanStack Query, Zustand, React Hook Form + Zod | Redux Toolkit; Formik + Yup | Free |
| API style | REST (OpenAPI 3.1) with versioning | GraphQL (HotChocolate) for reporting reads; gRPC internally | Free |
| API entry and strangler proxy | Application Load Balancer + YARP | Amazon API Gateway (for partner APIs) | Pay per use / free |
| Messaging and events | Amazon SQS + SNS + EventBridge, via Wolverine or MassTransit | Amazon MQ (RabbitMQ); Amazon MSK (Kafka) | Pay per use |
| Identity and SSO | Amazon Cognito federated to each country's corporate directory | Keycloak 26 on ECS; Okta | Per monthly active user / free |
| Authorization | ASP.NET Core policy-based RBAC + ABAC per entity, branch and limit | Amazon Verified Permissions (Cedar policies) | Free / per request |
| Validation | FluentValidation (server), Zod (client), rules catalogue | DataAnnotations; RulesEngine / NRules for configurable rules | Free |
| Business workflow | Elsa Workflows 3 | AWS Step Functions; Camunda 8 | Free / pay per use |
| Primary database | Amazon Aurora PostgreSQL | Amazon RDS for PostgreSQL; RDS for SQL Server | Pay per use, no DB licence |
| Data access | EF Core 10 + Dapper | Npgsql raw; Marten for event-style data | Free |
| Cache | Amazon ElastiCache for Valkey + HybridCache | ElastiCache for Redis OSS; Amazon MemoryDB | Pay per use |
| Search | PostgreSQL full-text + pg_trgm | Amazon OpenSearch Service | Free / pay per use |
| Document storage | Amazon S3 with Object Lock, lifecycle to Glacier | Amazon EFS for shared files; SharePoint for collaboration | Pay per GB |
| Document generation | QuestPDF + templates | Gotenberg (HTML to PDF); Syncfusion / Aspose | Free under revenue limit / paid |
| OCR and extraction | Amazon Textract + Amazon Bedrock | Amazon Bedrock Data Automation | Per page |
| Payments (APAC) | Adyen or Stripe for multi-country cards and wallets, plus local rails (PayNow, DuitNow, PromptPay, QRIS, UPI, FPS, PayTo) and bank APIs | 2C2P, Xendit, Razorpay per country; Airwallex for cross-border payouts | Per transaction |
| Logging and tracing | Serilog + AWS Distro for OpenTelemetry to CloudWatch (Logs, Application Signals, X-Ray) | Amazon Managed Grafana + Managed Prometheus; Datadog | Pay per GB |
| Background jobs | Hangfire on PostgreSQL | Amazon EventBridge Scheduler + ECS tasks or Lambda; Quartz.NET | Free / pay per use |
| Email, SMS, WhatsApp | Amazon SES + AWS End User Messaging (SMS, WhatsApp) | Local SMS aggregators per country; Twilio | Pay per message |
| Reporting and BI | Amazon QuickSight + paged reports via Bold Reports | Power BI; Apache Superset | Per user / capacity |
| Data platform | S3 data lake + AWS Glue + Amazon Athena; Redshift Serverless when volume grows | Snowflake on AWS; Databricks on AWS | Pay per use |
| Hosting | Amazon ECS on AWS Fargate, multi-AZ, per regional cell | Amazon EKS | Pay per use |
| Landing zone and governance | AWS Control Tower + Organizations, account per country and environment | Custom Organizations setup | Free (pay for resources) |
| Infrastructure as code | Terraform | AWS CDK in C# | Free |
| CI/CD | GitHub Actions with OIDC to AWS | AWS CodePipeline + CodeBuild; GitLab CI | Free tier + minutes |
| Secrets and keys | AWS Secrets Manager + AWS KMS (customer-managed keys per country) | HashiCorp Vault | Pay per use |
| Security services | AWS WAF, Shield, GuardDuty, Security Hub, Inspector, Macie, CloudTrail, Config | Third-party CNAPP (Wiz, Prisma Cloud) | Pay per use |
| Security testing | SonarQube, OWASP ZAP, Dependabot / Snyk, Trivy | Checkmarx; Veracode | Free / paid |
| Testing | xUnit, Testcontainers, Playwright, k6, Verify (snapshot) | NUnit; Cypress; JMeter | Free |
| Backup and DR | AWS Backup with Vault Lock, Aurora point-in-time restore, S3 replication within allowed regions | AWS Elastic Disaster Recovery; Veeam / Commvault | Pay per GB |
| AI | Amazon Bedrock (Anthropic Claude and other models), with in-region inference where available | Self-hosted open models on Amazon SageMaker | Per token |

## Architecture style and backend frameworks

**Primary: ASP.NET Core on .NET 10 LTS, built as a modular monolith with Clean Architecture inside each module.**

Each business domain is one module with its own folder, its own database schema and a public contract (interfaces, commands, integration events). Modules never read each other's tables. The proposed modules are Client & CRM, Placement & Broking, Policy Administration, Claims, Premium Accounting, Brokerage & Commission, Credit Control, Reporting, Master Data, and a shared Platform module (identity, audit, documents, notifications, workflow).

Inside a module the layers are:

- **API layer**: Minimal API endpoints or controllers, request/response DTOs, OpenAPI metadata.

- **Application layer**: use cases as commands and queries (CQRS-lite), validation, transactions, authorization checks.

- **Domain layer**: entities and value objects (Policy, Endorsement, DebitNote, Money, Percentage), domain rules, domain events. No framework code here, so rules can be unit-tested in milliseconds.

- **Infrastructure layer**: EF Core mappings, Dapper queries, external adapters (insurer APIs, payment gateway, email/SMS).

Supporting libraries:

| Need | Primary | Alternate | Why |
| --- | --- | --- | --- |
| Command/query dispatch | Plain handler interfaces, or Wolverine | MediatR (now commercially licensed for larger companies) | Avoids a licence and keeps the pipeline simple |
| Object mapping | Mapperly (compile-time source generator) | Manual mapping | Fast, no runtime reflection; AutoMapper went commercial in 2025 |
| Resilience | Microsoft.Extensions.Http.Resilience (Polly v8) | Polly directly | Retries, timeouts, circuit breakers for insurer and bank calls |
| Architecture guard rails | ArchUnitNET or NetArchTest in CI | NDepend | Fails the build if one module references another's internals |
| Local orchestration | .NET Aspire | Docker Compose | One command starts API, Postgres, Redis, RabbitMQ and dashboards for developers |

**Why .NET 10:** it is the LTS release (supported to November 2028), it runs on Linux ARM64 containers on AWS Graviton, which removes Windows Server licence cost and is typically 20% or more cheaper than x86 for the same work, and AWS Transform for .NET can automate much of the port from .NET Framework, and it is consistently among the fastest web frameworks in the TechEmpower benchmarks. Most importantly, the legacy C# business logic can be ported rather than rewritten. Plan the move to .NET 12 LTS (expected November 2027) as a routine upgrade.

**Alternate: Java 21/25 LTS with Spring Boot 3.** This is the most common enterprise insurance stack worldwide, with a large talent pool across APAC. Choose it only if the client mandates Java or the team is Java-first, because it means rewriting all C# logic.

**Why not microservices from day one:** ten-plus services would need a service mesh, distributed tracing, per-service pipelines and more cloud spend, for a few hundred internal users. The modular monolith gives the same boundaries; any module (for example Reporting or Document generation) can be lifted into its own service later with little code change because it already talks through contracts and events.

## UI and frontend

**Primary: a single-page application in React 19 + TypeScript, built with Vite, served as static files behind the gateway.** Staff use it in a browser, so Citrix is no longer needed.

The legacy users live in dense data-entry screens and grids, so the frontend stack is chosen for forms, grids and keyboard speed rather than for marketing-site features like server rendering.

| Concern | Primary | Alternate | Why |
| --- | --- | --- | --- |
| Framework | React 19 + TypeScript | Angular 21 | Largest talent pool; the client already has React code |
| Build tool | Vite | Rspack | Sub-second hot reload, simple config |
| Routing | TanStack Router (type-safe) | React Router 7 | Type-checked routes and URL search params for filters |
| Server data | TanStack Query | RTK Query | Caching, retries, background refresh, optimistic updates |
| Client state | Zustand (small, local) | Redux Toolkit | Most state is server data; little global state remains |
| Forms | React Hook Form + Zod | Formik + Yup | Fast on 100-field proposal forms; Zod schemas shared with validation |
| Component library | MUI v7 (Material) | Ant Design 5; Fluent UI 2 (Microsoft look) | Mature, accessible, themeable to the client's brand |
| Data grid | AG Grid Enterprise or MUI X Data Grid Pro | Syncfusion / DevExpress / Telerik grids | Excel-like grids with grouping, pinning, export, 100k rows virtualised. Users coming from WinForms expect this |
| Charts | Apache ECharts or MUI X Charts | Recharts; Highcharts (paid) | Dashboards and MIS |
| Rich text / letters | TipTap | Quill | Editing letters and notes |
| API client | Orval or openapi-typescript generated from the backend's OpenAPI | Hand-written fetch | Backend contract changes break the build, not production |
| Internationalisation | i18next | FormatJS | English plus Japanese, Korean, Chinese, Thai, Bahasa and Vietnamese; per-locale number, date and currency formats |
| Design system docs | Storybook | Ladle | Shared, reviewed components across teams |
| Micro-frontends (later) | Module Federation via Rspack | single-spa | Only if separate teams own separate areas |

**Screen design rules for a broking back-office:** keyboard shortcuts and tab order matching the old WinForms screens, saved grid views per user, multi-tab work (open several policies at once), autosave of drafts, and WCAG 2.2 AA accessibility.

**Why React over Angular:** React has a bigger hiring pool across APAC and the client already runs some React. **Choose Angular instead** if the team is mostly backend C# developers: Angular's opinionated structure (modules, dependency injection, RxJS, built-in forms) feels familiar to them and enforces consistency in large teams. Both are fully enterprise-ready; the key is one framework only.

**Alternate for a .NET-only team: Blazor (.NET 10).** It lets C# developers write UI without JavaScript and suits internal tools. It has a smaller component ecosystem and hiring pool, so treat it as a second choice.

## API, middleware and integration

**Primary: REST APIs described in OpenAPI 3.1, entering through an Application Load Balancer and YARP, with asynchronous integration over Amazon SQS, SNS and EventBridge.**

### API design standards

- **Style:** resource-oriented REST, JSON, /api/v1/... URL versioning via Asp.Versioning. Errors in RFC 9457 Problem Details format so the UI shows consistent messages.

- **Contract:** OpenAPI document generated by ASP.NET Core's built-in OpenAPI support; Scalar or Swagger UI for browsing. The React client is generated from it.

- **Entity context:** every request carries the user's legal entity and locale from the token, so APIs never mix countries.

- **Idempotency keys** on every money-moving POST (receipts, remittances, refunds), so a retry never posts a payment twice.

- **Pagination, filtering and sorting** standard across list endpoints; large exports run as background jobs.

- **Rate limiting** with ASP.NET Core's built-in rate limiter, per user and per partner.

**Alternates:** GraphQL with HotChocolate for read-heavy dashboards where screens combine many entities; gRPC for internal high-volume service-to-service calls if modules are split out later. Don't use them as the main API, because REST is simpler to secure, cache and give to insurers.

### Middleware pipeline (ASP.NET Core, in order)

- Forwarded headers (from ALB / CloudFront) and HTTPS redirection, HSTS

- Correlation ID (from header or new) pushed into logs and traces

- Global exception handler returning Problem Details

- Security headers (CSP, X-Content-Type-Options, frame-ancestors)

- CORS (only the platform's own origins)

- Rate limiter

- Authentication (JWT bearer from Cognito or Keycloak), then authorization policies

- Entity and locale resolution (sets the row-level security context and culture)

- Request logging (Serilog), with PII masking

- Output caching for master-data endpoints

- Endpoint, then a transaction and audit behaviour around each command

### Entry points and gateway

| Option | Role | When |
| --- | --- | --- |
| **CloudFront + AWS WAF + Application Load Balancer + YARP (primary)** | CloudFront serves the React app and routes /api to the ALB in the user's regional cell; YARP routes migrated screens/APIs to the new platform and the rest to legacy | Throughout the Strangler Fig migration and after |
| Amazon API Gateway (alternate) | Partner-facing APIs with API keys, usage plans, throttling, request validation | When insurers, banks or aggregators call the platform |
| Kong / Apigee | Same, cloud-neutral | Existing enterprise standard |

### Messaging and integration

| Need | Primary | Alternate | Why |
| --- | --- | --- | --- |
| Internal events between modules | Wolverine (MIT licence) or MassTransit, with a transactional outbox on PostgreSQL, over SQS and SNS | Amazon EventBridge buses for cross-cell events | Events like PolicyBound or PremiumReceived reach Accounting exactly once, even if a queue is down. MassTransit v8 is open source; its newer major version moves to a commercial licence, so budget for it or use Wolverine |
| Message broker | Amazon SQS + SNS (serverless, pay per message, no servers) | Amazon MQ for RabbitMQ; Amazon MSK (Kafka) | Kafka is for very high throughput or event streaming; overkill for internal users |
| Insurer and bank file exchange | AWS Transfer Family (managed SFTP into S3), files parsed by background jobs | AWS B2B Data Interchange (EDI); MuleSoft | Many APAC insurers and banks still exchange CSV, Excel or fixed-width files |
| Insurer APIs | Typed HttpClient adapters with resilience policies, one per insurer behind a common interface | Integration platform (MuleSoft, Boomi) | A new insurer or country is a new adapter, not a code change |
| Email, SMS and WhatsApp | Amazon SES for email; AWS End User Messaging for SMS and WhatsApp, with sender IDs registered per country | Local aggregators (for example DLT-registered SMS in India); Twilio | Renewal notices, OTPs, claim updates. Avoid Amazon Pinpoint, which AWS is retiring |
| Accounting / ERP posting | Outbound events to an ERP adapter per entity (SAP, Oracle NetSuite, Microsoft Dynamics 365, Xero, MYOB, Tally) | Nightly journal file | Each country company keeps its GL in its own finance system |

Industry standards for insurer data: **ACORD** data standards are the global reference for insurance message formats, and the London market and Australian brokers use them widely. Most APAC insurer integrations are custom, so model internal contracts on ACORD terms where possible.

## Authentication and authorization

**Primary: OpenID Connect single sign-on through Amazon Cognito, federated to each country company's corporate directory (Microsoft Entra ID, Okta or Active Directory), with MFA enforced and role-based plus attribute-based authorization in the API.**

### Authentication

- **Protocol:** OpenID Connect Authorization Code flow with PKCE. Tokens are short-lived JWT access tokens (5 to 15 minutes) with refresh tokens.

- **Backend-for-Frontend (BFF) pattern:** the browser holds only a secure, HttpOnly, SameSite session cookie; a small ASP.NET Core BFF keeps tokens server-side. This is the current OWASP-recommended way to keep tokens out of JavaScript.

- **Federation per country:** each country company often runs its own directory. Cognito (or Keycloak) acts as the broker: users pick or are routed to their company's identity provider, so joiners and leavers are handled by each company's IT in one place.

- **Regional user pools:** Cognito user pools are regional, so place one per cell (for example Mumbai for India, Sydney for Australia) to keep identity data in-country.

- **MFA:** authenticator app, passkeys or FIDO2 security keys for privileged roles (finance approvers, admins). Cognito supports passkeys and adaptive authentication in its Plus tier.

- **Service-to-service and partner APIs:** OAuth 2.0 client credentials; mutual TLS for bank connections (supported by ALB and API Gateway).

- **Engineers and support staff:** AWS IAM Identity Center for console and command-line access, with short-lived credentials and no shared IAM users.

- **Session controls:** idle timeout, concurrent-session limits, location rules for admin access, forced re-authentication before approving payments.

| Option | Best when | Cost | Trade-off |
| --- | --- | --- | --- |
| **Amazon Cognito (primary)** | AWS-first, want fully managed, regional data residency | Priced per monthly active user; a few thousand staff costs little | Admin console and customisation are more limited than Keycloak |
| Keycloak 26 on ECS (alternate) | Need rich admin, many realms per country, fine-grained flows, or portability off AWS | Free licence; you run, patch and scale it | Ops effort and HA setup |
| Okta Workforce / Microsoft Entra ID as the only IdP | The group already standardises on one directory for all countries | Per user per month | Less control per country |

### Authorization

A broking platform needs more than roles. A user may see only their own entity's and branch's clients, approve credit notes only below a limit, and never approve their own transaction.

- **Roles (RBAC):** Broking Executive, Account Manager, Claims Handler, Accounts Executive, Finance Approver, Branch Manager, Country Head, Regional Head, Compliance, Admin, Auditor (read-only).

- **Attributes (ABAC):** legal entity / country, branch, line of business, client portfolio, monetary approval limit in local currency.

- **Regional roles:** a regional head may read across entities only where the data may leave its country; the policy engine checks that.

- **Maker-checker:** every financial or master-data change needs a second user to approve; enforced in the application layer, not the UI.

- **Segregation of duties:** rule checks such as "creator cannot approve" and "same user cannot both receipt and remit".

- **Implementation:** ASP.NET Core policy-based authorization with custom requirements, plus PostgreSQL row-level security by entity and EF Core global query filters by branch. Permissions are stored in the database and editable by admins.

- **Alternate:** Amazon Verified Permissions, which stores Cedar policies outside the code and evaluates them per request. Worth it if permission rules become very dynamic or need audit by non-developers.

**Why this matters:** MAS TRM, APRA CPS 234, IRDAI and the other APAC regulators all expect named accounts, MFA, least privilege, and periodic access reviews. Central SSO makes the quarterly access review one report per entity instead of a hunt through each application.

## Validation and business rules

**Primary: validate in three layers (UI, API, domain), with FluentValidation on the server, Zod in the browser, and a Business Rules Catalogue that records every rule and where it is implemented.**

| Layer | Tool | What it checks | Example |
| --- | --- | --- | --- |
| UI (browser) | Zod schemas + React Hook Form | Format, required fields, ranges, cross-field basics; instant feedback | Per-country ID and tax number formats (PAN/GSTIN, NRIC/UEN, ABN, MyKad, NPWP, TIN), policy end date after start date |
| API (application) | FluentValidation 12 | Same rules again (never trust the client) plus database-dependent checks | Insurer exists and is active; client KYC complete before binding |
| Domain | Value objects and entity methods | Invariants that must always hold | Money never mixes currencies; brokerage percentage within the limits configured for that insurer and line; endorsement cannot exceed policy period |
| Database | Constraints, foreign keys, check constraints, unique indexes | Last line of defence | No two debit notes with the same number |

**Configurable rules:** rates, brokerage percentages, GST/VAT/SST and stamp duty rates per country, short-period cancellation scales and approval limits change often. Keep them as **versioned, effective-dated data** in Master Data tables, editable by authorised users with maker-checker, rather than in code. For rule sets that business analysts must edit themselves, use **Microsoft RulesEngine** (JSON-based, free) as the alternate, or **NRules** for complex rule chains.

**Shared rule definitions:** generate Zod schemas from the OpenAPI contract (for example with Orval) so the UI and API agree on lengths, formats and enums without hand-copying.

**Money and dates:** use decimal with explicit rounding rules (never double), a Money value object with currency, and DateOnly for policy dates; store timestamps in UTC and display them in each user's time zone.

**Why this approach:** the legacy system's rules are scattered across WinForms code-behind and PL/SQL. Centralising them in the domain layer, with a catalogue, makes them testable and auditable, and lets you prove with characterization tests that the new system computes the same premium, GST and brokerage as the old one.

## Security

**Primary: a defence-in-depth baseline mapped to OWASP ASVS 5.0 Level 2 and the AWS Well-Architected security pillar, built on AWS-native security services, with each country's regulator requirements tracked as controls and security checks automated in the CI/CD pipeline.**

| Area | Primary (AWS) | Alternate | Why |
| --- | --- | --- | --- |
| Account structure | AWS Control Tower + Organizations: separate accounts per country cell and environment, a log archive account, a security tooling account | Custom Organizations setup | Blast radius is one country and one environment |
| Region guard rails | Service control policies that deny any resource outside each country's approved regions | Manual review | Enforces data residency automatically |
| Encryption in transit | TLS 1.3 everywhere (TLS 1.2 minimum), certificates from AWS Certificate Manager, HSTS | mTLS inside the cluster via a service mesh | Standard for financial data |
| Encryption at rest | AWS KMS customer-managed keys per country and data class (database, S3, backups, logs) | AWS CloudHSM; external key store (XKS) where a regulator demands keys outside AWS | Each country company controls rotation and revocation |
| Field-level protection | Encrypt national IDs and bank account numbers with KMS envelope encryption in the app; mask in UI and logs | pgcrypto in PostgreSQL | Privacy laws restrict storing and showing these |
| Secrets | AWS Secrets Manager with automatic rotation; IAM roles for tasks (no passwords in config) | HashiCorp Vault | Removes credentials from code and servers |
| Edge protection | AWS WAF (managed rule groups, bot control) on CloudFront and ALB; AWS Shield Standard, Shield Advanced for production | Cloudflare | Blocks common attacks before they reach the app |
| Network | Private subnets, VPC endpoints / PrivateLink for AWS services, no public database, AWS Network Firewall for egress control; AWS Verified Access for staff and admin access without a VPN | Site-to-site VPN or Direct Connect to country offices | Internal-only users make a private network simple |
| Threat detection | Amazon GuardDuty (including runtime and S3 malware protection), AWS Security Hub, Amazon Detective | Third-party CNAPP (Wiz, Prisma Cloud) | Detects compromised credentials, crypto-mining, data exfiltration |
| Vulnerability management | Amazon Inspector for ECR images, Lambda and EC2; Trivy in CI | Snyk Container | Blocks images with critical CVEs |
| Sensitive data discovery | Amazon Macie on S3 buckets | Manual classification | Finds PII in documents and exports that shouldn't be there |
| Audit and compliance | AWS CloudTrail organisation trail, AWS Config with conformance packs, AWS Audit Manager, Amazon Security Lake | Splunk; Sumo Logic | Evidence for regulators and auditors in one place |
| Code scanning (SAST) | SonarQube + GitHub CodeQL | Checkmarx; Veracode | Catches injection and insecure code early |
| Dependency scanning (SCA) | Dependabot / GitHub Advanced Security, dotnet list package --vulnerable, npm audit | Snyk; Mend | Most breaches come through outdated libraries |
| Dynamic testing (DAST) | OWASP ZAP in pipeline against test environment | Burp Suite Enterprise | Finds runtime issues |
| Penetration testing | Independent tester before go-live and yearly, accredited where a country requires it (for example CERT-In empanelled in India, CREST in Singapore and Australia) | Same | Regulators and clients ask for the report |

**Application-level controls:** parameterised queries only (EF Core/Dapper); output encoding (React does this by default); Content Security Policy and Trusted Types; anti-forgery on cookie-authenticated calls; file upload checks (type sniffing, size limits, GuardDuty Malware Protection for S3); no sensitive data in URLs; audit of every read of sensitive records.

**Regulatory frameworks to map controls to (confirm each with the country's compliance team):**

- Singapore: MAS Technology Risk Management Guidelines, MAS Outsourcing Guidelines and Notice on Cyber Hygiene, PDPA.

- Australia: APRA CPS 234 (information security) and CPS 230 (operational risk, including material service providers), Privacy Act.

- India: IRDAI Information and Cyber Security Guidelines, CERT-In directions (incident reporting within 6 hours, 180 days of logs kept in India), DPDP Act 2023.

- Malaysia: BNM Risk Management in Technology (RMiT), PDPA. Indonesia: OJK IT rules, PDP Law. Hong Kong: IA cyber security guideline, PDPO. Japan: FSA guidelines, APPI.

- Cloud outsourcing: several regulators (MAS, APRA, BNM, OJK) expect notification or approval before material workloads move to a cloud provider. AWS publishes user guides for many of them in AWS Artifact.

- Certifications to aim for: ISO 27001 and SOC 2 Type II for the platform operator; AWS's own reports are available in AWS Artifact.

**Why:** a broker holds client PII, financial and health data (for group health and life), and insurer money in segregated accounts across many countries. A breach is both a regulatory and a reputational risk in each of them, and these controls are what auditors check first.

## Data model and databases

**Primary: Amazon Aurora PostgreSQL, one cluster per regional cell (Multi-AZ), one schema per module, entity-level row-level security, accessed through EF Core 10 for writes and Dapper for heavy reads. Oracle stays in place until the database phase of the migration.**

### Database choices

| Option | Strengths | Weaknesses | Verdict |
| --- | --- | --- | --- |
| **Amazon Aurora PostgreSQL (primary)** | No database licence; storage replicated six ways across three AZs; failover in under a minute; up to 15 read replicas; Aurora Global Database for cross-region DR; Serverless v2 scales non-prod down | Costs more than plain RDS for small, steady loads | Best fit for production cells with finance data |
| Amazon RDS for PostgreSQL (alternate) | Cheaper for small countries; same PostgreSQL engine and tools | Slower failover, fewer replicas | Use for small cells (for example New Zealand or Taiwan) |
| Amazon RDS for SQL Server | T-SQL familiar to .NET teams | SQL Server licence included in the hourly price, much higher cost | Only if the client insists on SQL Server |
| Oracle on Amazon RDS (transition) | Lift the existing Oracle to AWS first, retire Citrix sooner | Oracle licence cost continues | Optional stepping stone, not the target |

Use the newest PostgreSQL major version Aurora supports at build time (PostgreSQL 18 and 19 are the current community releases); Aurora usually adds a major version some months after the community release.

### Data model principles

- **Core entities:** Legal Entity, Client (and group hierarchy across countries), Contact, KYC record, Insurer, Product / Line of Business, Risk, Submission, Quote, Policy, Policy Version, Endorsement, Co-insurance Share, Debit Note, Credit Note, Receipt, Allocation, Remittance, Brokerage Entry, Claim, Claim Payment, FX Rate, Tax Rule, Document, User, Branch.

- **Entity isolation:** entity_id on every business table, enforced by PostgreSQL row-level security; the hub database holds several entities, a residency-bound cell holds one.

- **Policy versioning:** each endorsement creates a new policy version (effective-dated), so the policy as it stood on any date can be rebuilt. This is what auditors and claims need.

- **Double-entry ledger** for premium and brokerage money, per entity and currency: immutable journal lines, never updated, only reversed. Balances are derived. This makes reconciliation with insurers and banks provable.

- **Multi-currency:** transaction currency, entity functional currency and group reporting currency stored on each line, with the FX rate and its source.

- **Tax:** tax lines computed per country rule (GST in India, Singapore, Australia and New Zealand; SST in Malaysia; VAT in Indonesia, Thailand, the Philippines and Vietnam; consumption tax in Japan) plus stamp duty and insurance premium taxes where they apply.

- **Audit columns and history:** created/modified by and at on every table, plus full change history for regulated tables (EF Core interceptors writing to audit tables).

- **Flexible risk details:** line-specific risk fields (marine, property, motor fleet, group health, cyber) as validated **JSONB** columns with JSON Schema, instead of hundreds of nullable columns.

- **Identifiers:** UUID v7 (time-ordered) keys plus human-readable business numbers per entity (policy no., debit note no.) from sequences.

- **Retention and erasure:** retention dates per record by country rule; anonymisation jobs for personal data whose retention has ended.

### Supporting data stores

| Need | Primary | Alternate |
| --- | --- | --- |
| Cache | Amazon ElastiCache for Valkey (lower price than Redis OSS, same protocol) | ElastiCache for Redis OSS; in-memory HybridCache only |
| Search (clients, policies, documents) | PostgreSQL full-text + pg_trgm fuzzy search; CJK and Thai text needs extra tokenisers | Amazon OpenSearch Service, which has language analyzers for Japanese, Korean, Chinese and Thai |
| Reporting / analytics | Aurora read replica, then an S3 data lake with Athena or Redshift Serverless | Snowflake on AWS |
| Change data capture | Aurora zero-ETL integration with Amazon Redshift, or AWS DMS ongoing replication | Debezium on Amazon MSK |

### Oracle to PostgreSQL migration tooling

**AWS DMS Schema Conversion** (with generative AI assistance) or **Ora2Pg** (free) for schema and PL/SQL conversion; **AWS DMS** for data copy with ongoing replication (change data capture) so cutover takes minutes; AI-assisted conversion of PL/SQL into C# domain code, reviewed by developers; automated row-count and checksum reconciliation of financial tables per entity before cutover. Migrate one country at a time, starting with a smaller one.

**Why Aurora PostgreSQL:** Oracle licence and support is usually the biggest recurring cost in these platforms. Aurora removes it, gives managed HA, backups and patching, and runs in every AWS APAC region. Moving business logic out of PL/SQL and into C# also makes it testable and portable. The AWS Migration Acceleration Program (MAP) can fund part of an Oracle-to-Aurora migration; ask the AWS account team.

## Document generation, storage and sharing

**Primary: store every document in Amazon S3 in the country's own region (metadata in Aurora), generate documents with QuestPDF from versioned per-country templates, and share them through short-lived presigned links, never as raw email attachments of sensitive files.**

A broker handles thousands of documents: proposal forms, KYC, placement slips, quotes, cover notes, policy schedules, endorsements, debit/credit notes, receipts, claim papers and surveyor or loss adjuster reports, in several languages.

### Storage

| Need | Primary (AWS) | Alternate | Why |
| --- | --- | --- | --- |
| File storage | Amazon S3 bucket per cell; S3 Intelligent-Tiering, then Glacier Instant / Deep Archive after the policy or claim closes | Amazon EFS for shared working files | Cents per GB; lifecycle rules cut cost automatically |
| Tamper-proof retention | S3 Object Lock in compliance mode with retention per document type and country | AWS Backup Vault Lock for backup copies | Regulators require records kept unaltered for years; periods differ by country |
| Replication | S3 Replication to a second region only where the country allows (for example Sydney to Melbourne, Mumbai to Hyderabad, Tokyo to Osaka) | Same-region copies across AZs (S3 default) | DR without breaking residency |
| Metadata and indexing | Document table in Aurora: type, entity, client, policy, claim, language, version, hash, uploader, retention date | A DMS such as Alfresco or M-Files on AWS | Fast search and linking to business records |
| Malware scanning | Amazon GuardDuty Malware Protection for S3 on upload | ClamAV container | Uploads from clients and insurers are a common attack vector |
| PII discovery | Amazon Macie | Manual classification | Flags documents with personal data stored in the wrong place |
| Text extraction and OCR | Amazon Textract, with Amazon Bedrock models for languages and layouts Textract handles less well | Amazon Bedrock Data Automation; Tesseract (free) | Reads scanned KYC, policy schedules and claim bills; feeds search and AI |
| Collaboration on working files | SharePoint / OneDrive via Microsoft Graph, if the group uses Microsoft 365 | Google Drive API | Only if staff co-edit slips and wordings; final versions still land in S3 |

### Generation

| Need | Primary | Alternate |
| --- | --- | --- |
| PDFs (policy schedules, debit notes, statements) | QuestPDF (C# fluent layout; free community licence for companies under USD 1M revenue, paid above), with embedded CJK and Thai fonts | Gotenberg (HTML to PDF via headless Chromium, free); Syncfusion or Aspose (paid) |
| Word letters and slips | Templates with OpenXML SDK | Aspose.Words |
| Excel exports and statements | ClosedXML (free) | EPPlus (paid licence); Syncfusion XlsIO |
| Electronic signatures | Docusign or Adobe Acrobat Sign across countries; PAdES signatures on PDFs | National schemes where required: Sign with Singpass (Singapore), Aadhaar eSign or DSC (India), local certificate authorities elsewhere |

### Sharing

- **Inside the platform:** documents open in an in-browser viewer (PDF.js) with access checked on every request.

- **To clients and insurers:** S3 presigned URLs issued by the API (24 to 72 hours), optional OTP, every download logged.

- **Email:** send links instead of attachments for sensitive files; password-protect PDFs only where the recipient can't use links.

- **Bulk exchange with insurers:** AWS Transfer Family SFTP endpoints per insurer, writing straight into S3.

**Why:** keeping files out of the database keeps Aurora small and backups fast, S3 storage classes cut cost sharply for old records, and Object Lock gives auditors proof that issued documents weren't changed.

## Payments and finance

**Primary: a payments module behind one internal interface, with a multi-country acquirer (Adyen or Stripe) for cards and wallets, local real-time payment rails per country, regional bank APIs for insurer remittances and refunds, and an internal double-entry ledger per entity that reconciles every transaction.**

The platform has no customer portal, but it still moves money in many currencies: premium collected from clients (bank transfer, cheque, real-time payments, payment links), remittance to insurers, refunds on cancellation, and brokerage received from insurers. Most APAC regulators require premium held for insurers to sit in segregated client or insurer money accounts; confirm each country's rules.

| Flow | Primary | Alternate | Why |
| --- | --- | --- | --- |
| Online collection (payment links, cards, wallets) | Adyen or Stripe: one contract and API across Singapore, Australia, New Zealand, Japan, Hong Kong, Malaysia, Thailand and more | Regional gateways: 2C2P (Southeast Asia), Xendit (Indonesia, Philippines, Malaysia, Thailand, Vietnam), Razorpay or PayU (India) | Staff send a link from the policy screen; a webhook confirms payment and auto-receipts |
| Local real-time rails | PayNow (Singapore), DuitNow (Malaysia), PromptPay (Thailand), QRIS (Indonesia), UPI (India), FPS (Hong Kong), PayTo and NPP (Australia), InstaPay (Philippines), VietQR (Vietnam), via the acquirer or bank | Direct bank integration per country | Cheapest and fastest way corporate clients pay in each market |
| Recurring premiums (instalments) | Direct debit mandates: PayTo / BECS (Australia), eGIRO (Singapore), e-NACH / UPI AutoPay (India), FPX direct debit (Malaysia) | Card on file via the acquirer | Repeat collections without manual chasing |
| Bank receipts | Virtual accounts per client from the regional cash-management bank for automatic matching | Daily statement import (MT940 / camt.053 / CSV) with matching rules | Removes manual allocation, the biggest accounts workload |
| Remittance to insurers and refunds | Regional bank APIs (for example HSBC, Citi, Standard Chartered, DBS, or local banks) or host-to-host payment files in ISO 20022 pain.001 | Payout platforms such as Airwallex or Wise Business for cross-border | Bulk, auditable payouts with maker-checker approval in the platform |
| FX | Rates from the bank or a rates API captured daily per entity; realised and unrealised FX gains posted to the ledger | Manual rate tables | Multi-currency premiums and cross-border placements |
| Brokerage reconciliation | Import insurer statements and bordereaux, match against expected brokerage in the ledger | Manual upload with matching UI | Finds unpaid or short-paid brokerage |
| GL posting | Journal export or API to each entity's ERP (SAP, NetSuite, Dynamics 365, Xero, MYOB, Tally) | Built-in GL for small entities | Accounting stays in each company's finance system of record |

**Engineering rules for payments:**

- Never store card data. The acquirer's hosted checkout keeps the platform out of PCI DSS scope.

- Verify webhook signatures; treat webhooks as "maybe" and confirm by calling the provider's API.

- Idempotency keys on every payment request; the outbox pattern for ledger postings.

- A payment state machine (Created, Pending, Captured, Failed, Refunded, Reversed), with every transition logged.

- Daily automated three-way reconciliation per entity: provider settlement report, bank statement and internal ledger.

- Maker-checker and limits in local currency on all outgoing payments; dual approval above a threshold.

- Sanctions screening of payees before payouts (for example via a screening API such as LSEG World-Check or Dow Jones), since cross-border payouts are in scope of AML rules.

**Why a payments abstraction:** no single provider covers every APAC country and rail well, and fees and terms change. One interface with an adapter per provider lets each country use the best local option and switch later without touching business code.

## Logging, monitoring and auditing

**Primary: instrument everything with OpenTelemetry through the AWS Distro for OpenTelemetry (ADOT), write structured logs with Serilog, and send them to Amazon CloudWatch in each cell's own region. Keep the business audit trail separate, in the database.**

| Kind | Purpose | Primary (AWS) | Alternate | Retention |
| --- | --- | --- | --- | --- |
| Technical logs | Debug errors and incidents | Serilog (JSON) to CloudWatch Logs; Logs Insights for queries; archive to S3 | Amazon OpenSearch Service; Grafana Loki; Datadog | Per country rule, for example 180 days in India (CERT-In) |
| Metrics | Health, latency, error rate, queue depth, business KPIs | CloudWatch metrics, or Amazon Managed Service for Prometheus | Datadog; New Relic | 13 months |
| Traces | Follow one request across API, DB, queue and insurer call | OpenTelemetry to AWS X-Ray / CloudWatch Application Signals | Grafana Tempo; Jaeger | 7 to 30 days |
| Dashboards | Per module and per country | Amazon Managed Grafana over CloudWatch and Prometheus in every cell | CloudWatch dashboards | n/a |
| Business audit trail | Who did what to which record, before and after values | Append-only audit tables in Aurora, written in the same transaction | Event store (Marten); export to S3 with Object Lock | As long as the record (often 7 to 10 years; confirm per country) |
| Security events | Logins, permission changes, failed access, AWS API calls | CloudTrail + Security Hub, centralised in Amazon Security Lake | Splunk; Microsoft Sentinel | Per security policy |

**Practices:**

- Every log line carries correlation ID, user ID, entity, module and environment; never PII, passwords, tokens, national IDs or bank numbers (masking enricher in Serilog). Masked logs can then be viewed centrally without breaking residency.

- Logs stay in their cell's region; CloudWatch cross-account observability and Managed Grafana give the regional operations team one view without copying raw data across borders.

- .NET Aspire dashboard for developers locally.

- Alerts on symptoms users feel: error rate, p95 latency, failed payment webhooks, stuck renewal batch, queue backlog. Route through Amazon SNS to Teams/Slack and on-call (AWS Incident Manager or PagerDuty). Follow-the-sun support across APAC time zones.

- Health check endpoints (/health/live, /health/ready) for ECS and the load balancer.

- Trace sampling (for example 10% plus all errors), log levels and CloudWatch log class (Infrequent Access for verbose logs) to keep bills predictable.

- CloudWatch Synthetics canaries on login and key screens in every cell.

**Why OpenTelemetry on AWS:** ADOT is AWS's supported OpenTelemetry build, so you get native CloudWatch and X-Ray integration today, and can switch to Grafana or Datadog later by changing an exporter, not code.

## Performance, caching and background jobs

**Primary: set measurable targets, serve users from the AWS region nearest them, cache master data with HybridCache over ElastiCache for Valkey, push slow work to background jobs, and load-test with k6 before every major release.**

### Targets to agree with the business

| Measure | Target |
| --- | --- |
| Screen load (p95), measured in each country | Under 2 seconds |
| API response for reads (p95) | Under 300 ms |
| Save of a policy or endorsement (p95) | Under 1 second |
| Concurrent users | Peak legacy users × 2 per cell (confirm in discovery) |
| Renewal batch for a month, per entity | Under 30 minutes |
| Availability | 99.9% during each country's business hours |

### Techniques

| Area | Primary (AWS) | Alternate |
| --- | --- | --- |
| Latency across APAC | Each country's users hit their own cell; CloudFront edge locations across Asia Pacific serve the static app; hub countries without a region use Singapore | AWS Global Accelerator for countries far from their cell |
| Caching | HybridCache (.NET 9+) with ElastiCache for Valkey as the shared layer; output caching for master data; ETags for unchanged records | ElastiCache Serverless; in-memory only for a single task |
| Database | Right indexes, EXPLAIN plan reviews, Dapper for heavy list and report queries, RDS Proxy for connection pooling, partitioning by year for ledger and audit tables, Aurora read replicas for reports | Materialized views refreshed by jobs |
| API | Async all the way, response compression, pagination, projection to DTOs | Server-sent events or SignalR for live job progress |
| Frontend | Code-splitting per module, grid virtualisation, TanStack Query caching, prefetch on hover | Service worker for repeat loads |
| Compute | ECS on Fargate with Graviton (ARM64); target tracking autoscaling on CPU and queue depth; scale down overnight in each time zone | EC2 with Savings Plans for steady load |

### Background jobs and workflow

| Need | Primary | Alternate | Why |
| --- | --- | --- | --- |
| Scheduled and batch jobs | Hangfire with PostgreSQL storage, running in its own ECS service, schedules in each entity's time zone | Amazon EventBridge Scheduler triggering ECS tasks or AWS Lambda; Quartz.NET | Renewal notices, premium reminders, statements, insurer file imports, FX rate loads, data purges |
| Long-running business workflows with human steps | Elsa Workflows 3 (.NET, visual designer) | AWS Step Functions (serverless, pay per transition); Camunda 8 | Claim lifecycle, approvals, placement with several insurers, endorsements needing sign-off |
| Notifications | Notification module with per-country, per-language templates and channels (email via SES, SMS and WhatsApp via AWS End User Messaging, in-app via SignalR) | Novu (open source) | One place for all outbound messages and their logs |

**Performance testing:** k6 scripts for the top 10 flows in CI against a production-sized test database, run from load generators in several APAC regions; profiling with dotnet-counters / dotnet-trace; BenchmarkDotNet for premium and brokerage calculation hot paths.

**Why:** the old Citrix setup often feels slow because every screen does many round trips to Oracle, often from a far-away data centre. Regional cells, caching master data, moving batch work off the request path and paging lists give a visible speed-up with little extra infrastructure cost.

## Reporting and analytics

**Primary: operational reports inside the app from Aurora read replicas, MIS dashboards in Amazon QuickSight embedded in the platform, pixel-perfect statutory and statement reports from a paged-report engine, and a group data lake on S3 fed only with data each country allows to leave.**

| Report type | Examples | Primary | Alternate |
| --- | --- | --- | --- |
| Operational lists in screens | Renewals due, outstanding premium, pending claims | AG Grid with server-side filtering and Excel export | MUI X Data Grid |
| MIS dashboards | Business by country, insurer, account manager, branch, line; brokerage trend; loss ratios | Amazon QuickSight (embedded, row-level security by entity and branch; pay per reader session or capacity) | Power BI; Apache Superset or Metabase (free, self-hosted) |
| Paged / statutory reports | Regulator returns per country, statements of account, bordereaux, ageing | Bold Reports or Telerik Reporting (RDLC-compatible, replaces Crystal Reports) | Generated with QuestPDF + ClosedXML in code |
| Ad-hoc analysis | Finance and management questions | Amazon Athena over the data lake, or QuickSight Q (natural-language questions) | Excel connected to the reporting schema |
| Group data platform | Cross-country history, analytics, AI | S3 data lake per cell + AWS Glue catalog + Athena; Redshift Serverless for the group warehouse; AWS Lake Formation for column and row permissions | Snowflake on AWS; Databricks on AWS |

**Design rules:** reports never query the live write database; a reporting schema with denormalised views (star schema for premium, brokerage, claims facts) keeps MIS fast and stable. Group dashboards in the Singapore hub read aggregated or pseudonymised data replicated from each cell, and personal data stays in its country unless the law allows transfer. All amounts carry both local and group reporting currency.

**Why:** legacy Crystal Reports and direct-SQL extracts are a large hidden part of these systems. Inventory them in discovery, retire the unused ones, and rebuild the rest on one reporting layer that works across countries.

## Hosting, DevOps, backup and DR

**Primary: Linux ARM64 containers on Amazon ECS with AWS Fargate, Multi-AZ in every regional cell, on an AWS Control Tower landing zone, everything defined in Terraform and deployed through GitHub Actions.**

### Hosting

| Option | Fit | Cost profile |
| --- | --- | --- |
| **Amazon ECS on Fargate (primary)** | Serverless containers: no servers or Kubernetes to run, native ALB, IAM roles per task, autoscaling | Lowest ops cost for a small team; Fargate Spot for non-prod and batch |
| Amazon EKS (alternate) | Full Kubernetes control, many teams, service mesh, portability | Needs a platform engineer; EKS Auto Mode reduces node work |
| AWS Lambda | Event handlers, file parsers, small scheduled tasks | Pay per request; good alongside ECS, not for the main app |
| On-premises or AWS Outposts | Only if a country insists on its own data centre | Highest people cost |

**Regional cell layout:** each cell is a set of AWS accounts (prod, non-prod) in its region with its own VPC, ECS cluster, Aurora cluster, ElastiCache, S3 buckets, KMS keys and Cognito user pool. The Singapore hub cell serves countries without residency rules or without an AWS region. Start with two or three cells (for example Singapore hub, India, Australia) and add more as countries migrate. Opt-in regions (Jakarta, Malaysia, Thailand, Hong Kong, Taipei, New Zealand, Melbourne, Hyderabad) must be enabled per account first, and some AWS services reach them later, so check service availability per region before committing.

### DevOps toolchain

| Need | Primary | Alternate |
| --- | --- | --- |
| Source control and CI/CD | GitHub + GitHub Actions with OIDC federation into AWS (no long-lived keys) | AWS CodePipeline + CodeBuild; GitLab |
| Infrastructure as code | Terraform with one module per cell, so a new country is a new set of variables | AWS CDK in C# (familiar to .NET developers); CloudFormation |
| Container registry | Amazon ECR with cross-region replication to each cell | GitHub Container Registry |
| Environments | Dev, Test, UAT, Pre-prod, Prod per cell; ephemeral preview environments per pull request in one dev region | Fewer for budget: Dev, UAT, Prod |
| Release strategy | ECS blue/green deployments; roll out cell by cell (smallest country first); feature flags via AWS AppConfig | Unleash; LaunchDarkly |
| Database changes | EF Core migrations bundled and run by the pipeline per cell, reviewed as SQL | DbUp; Flyway; Liquibase |
| Cost control | AWS Budgets and Cost Anomaly Detection per account, Compute Savings Plans, Graviton, Fargate Spot for non-prod, scheduled shutdown of non-prod per time zone | FinOps tools (CloudZero, Vantage) |
| Funding | AWS Migration Acceleration Program (MAP) credits and AWS Transform for .NET to cut migration effort | Partner-funded proof of concept |

### Backup and disaster recovery

Countries with two AWS regions (India, Australia, Japan) can fail over to a second in-country region. Countries with one region rely on its three Availability Zones, and copy backups out of the country only where the law allows.

| Item | Primary approach | Target |
| --- | --- | --- |
| Aurora PostgreSQL | Continuous backup with point-in-time restore (up to 35 days); AWS Backup for long-term copies; Aurora Global Database to the second in-country region where one exists | RPO under 1 minute with Global Database, otherwise minutes; RTO 1 to 4 hours (agree with business) |
| Documents (S3) | Versioning, Object Lock, S3 Replication to the allowed DR region | No loss of issued documents |
| Cache and queues | Rebuildable; SQS is regional and Multi-AZ by design | Minutes |
| Configuration and infrastructure | Everything in Git + Terraform, so a cell can be recreated in another region | Hours |
| Backup protection | AWS Backup Vault Lock (WORM) and a separate backup account, so ransomware or a compromised admin can't delete backups | No loss |
| Secrets and keys | Secrets Manager replication and KMS multi-Region keys only within allowed regions | No loss |
| Alternate tooling | AWS Elastic Disaster Recovery for any remaining servers; Veeam, Commvault or Rubrik | Same targets |

**DR practice:** write the runbook per cell, run a restore test every quarter and a full failover drill every year, and record the measured RPO/RTO. Untested backups are the most common audit finding, and APRA CPS 230, MAS and BNM all expect tested business continuity plans.

**Why AWS and Fargate:** AWS has one of the widest regional footprints in APAC (14 Asia Pacific regions, plus AWS China), which is what makes per-country residency practical. Managed services give HA, patching and backups out of the box, replacing much of the Citrix, Windows and Oracle DBA effort the client pays for today.

## Testing and quality

**Primary: a test pyramid led by fast domain unit tests, integration tests on real PostgreSQL via Testcontainers, characterization tests that compare new and legacy outputs, and Playwright end-to-end tests for the critical journeys.**

| Test type | Primary | Alternate | What it proves |
| --- | --- | --- | --- |
| Unit (domain rules) | xUnit v3 + Shouldly / AwesomeAssertions | NUnit; MSTest | Premium, GST, brokerage, refunds compute correctly |
| Characterization / parity | Verify (snapshot testing) fed with real legacy cases | ApprovalTests | New system gives the same numbers as the legacy one for thousands of past policies |
| Integration | Testcontainers (PostgreSQL, Redis, RabbitMQ) + WebApplicationFactory | Docker Compose test env | API, database and messaging work together |
| Contract | Pact for insurer/bank adapters; OpenAPI diff in CI | Schemathesis | Integrations don't break silently |
| Frontend unit / component | Vitest + React Testing Library | Jest | Forms and components behave |
| End-to-end | Playwright | Cypress | Quote-to-bind, endorsement, receipt-to-remittance, claim flows |
| Performance | k6 | JMeter; NBomber | Targets in the performance section |
| Security | ZAP, SonarQube, dependency scans | Burp Suite | OWASP risks |
| Accessibility | axe-core in Playwright | Lighthouse CI | WCAG 2.2 AA |

**Quality gates in CI:** build, tests, coverage on domain code (aim for 80%+ there, not everywhere), SonarQube quality gate, architecture tests, vulnerability scan, and no deploy to UAT without passing parity tests for the migrated module.

**Test data:** masked copies of production data (names, national IDs, phone, bank details replaced) so testers use realistic cases without exposing PII.

## AI features

**Primary: add AI as a separate, optional module behind an internal interface, starting with document extraction and assistant features that save staff time, using Amazon Bedrock with in-region inference where the country requires it, and pgvector in Aurora for search.**

Modern broker platforms are adding AI mainly to cut manual data entry. Good first use cases for this platform:

- **Document extraction:** read insurer quotes, policy schedules, endorsements and claim bills (in English and local languages) into structured fields for staff to confirm (Amazon Textract + a Bedrock model).

- **Quote comparison:** summarise and compare several insurer quotes and wordings side by side.

- **Email triage:** classify incoming insurer and client emails and attach them to the right policy or claim.

- **Policy and wording Q&A:** answer staff questions over the broker's own documents (retrieval-augmented generation).

- **Translation:** draft client letters in local languages from English templates, reviewed by staff.

- **Renewal and cross-sell insights:** flag at-risk renewals and coverage gaps from history.

| Need | Primary (AWS) | Alternate |
| --- | --- | --- |
| LLM | Amazon Bedrock with Anthropic Claude models; other Bedrock models for cheap classification | Self-hosted open models on Amazon SageMaker for strict residency |
| Where inference runs | In-region inference where offered (Bedrock runs Claude models in-region in Singapore and Seoul, for example); geographic or global cross-region inference only where the country's rules accept data leaving the region | A residency-bound cell calls only its local endpoint |
| .NET integration | AWS SDK for .NET behind Microsoft.Extensions.AI abstractions (swap providers without code changes) | Semantic Kernel / Microsoft Agent Framework |
| Retrieval | pgvector in Aurora, or Amazon Bedrock Knowledge Bases | Amazon OpenSearch Service vector search |
| Guardrails | Amazon Bedrock Guardrails (PII redaction, denied topics), human confirmation of every extracted value, prompt and output logging, evaluation sets | Custom filters |

**Data residency:** Bedrock model and feature availability differs by region and changes often; check the [Bedrock inference profile list](https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support) and the [Seoul and Singapore in-region announcement](https://aws.amazon.com/blogs/machine-learning/introducing-anthropic-models-on-amazon-bedrock-for-in-region-inference-in-seoul-and-singapore/) before go-live, and get each country's compliance sign-off.

**AI for the migration itself:** AWS Transform for .NET automates porting .NET Framework code to modern .NET on Linux, and coding assistants (Claude Code, Kiro, GitHub Copilot) speed up porting WinForms code-behind, converting PL/SQL to C#, writing characterization tests and drafting diagrams from code. Developers still review every change.

## Industry references and decision log

### What enterprise insurance platforms have in common

The internal stacks of large brokers such as Marsh, Aon, WTW and Gallagher are not public, so this doc does not claim to copy them. The public direction of the insurance software market is clear, though, and this stack follows it:

- **Cloud SaaS and web front ends** replacing desktop and Citrix clients. Broker management systems such as Applied Epic, Vertafore AMS360 and Acturis are delivered as browser-based cloud products.

- **Core insurance suites on mainstream enterprise stacks:** Guidewire on Java, and Duck Creek on .NET. Both .NET and Java are proven at insurance scale.

- **Regional cloud deployments for data residency**, common among insurers and brokers operating across APAC as privacy and outsourcing rules tighten.

- **API-first and event-driven integration** between brokers, insurers and banks, with ACORD as the global data standard.

- **Managed open-source databases** (PostgreSQL, Aurora) replacing proprietary licences where possible.

- **Zero Trust security**, central SSO, OpenTelemetry observability, and **AI for document intake** as standard expectations.

### Architecture decisions to record as ADRs

Record each as an Architecture Decision Record so the client signs off once and the reasons stay with the code.

| # | Decision | Chosen | Main alternate | Deciding reason |
| --- | --- | --- | --- | --- |
| 1 | Backend platform | .NET 10 LTS on Graviton | Java + Spring Boot | Reuse C# logic and skills |
| 2 | Architecture style | Modular monolith + Strangler Fig, regional cells | Microservices | Cost, team size, residency |
| 3 | Cloud | AWS, APAC regions per country | Azure / Google Cloud | Client preference; APAC region coverage |
| 4 | Frontend | React + TypeScript on S3 + CloudFront | Angular | Existing React code, hiring pool |
| 5 | Database | Aurora PostgreSQL | RDS for PostgreSQL / SQL Server | No licence; managed HA |
| 6 | Identity | Amazon Cognito federated to country directories | Keycloak on ECS | Managed, regional, low cost |
| 7 | Compute | ECS on Fargate | EKS | Lowest ops effort |
| 8 | Messaging | SQS + SNS + EventBridge via Wolverine or MassTransit | Amazon MQ / MSK | Serverless, pay per message |
| 9 | Observability | ADOT + CloudWatch + Managed Grafana | Datadog | AWS-native, vendor-neutral code |
| 10 | Documents | S3 with Object Lock + QuestPDF | DMS product | Cost, residency, tamper-proofing |
| 11 | Payments | Provider abstraction: Adyen/Stripe + local rails + bank APIs | Single provider | No one provider covers all of APAC |
| 12 | Data grid | AG Grid or MUI X (paid) | Free grid | WinForms users need Excel-like grids |
| 13 | Workflow | Elsa Workflows | AWS Step Functions | Native .NET, visual designer |
| 14 | AI | Amazon Bedrock, in-region where required | SageMaker-hosted models | Managed, residency controls |

### Open questions for the client

- Which countries are in scope, in what order, and does each have a separate legal entity and licence?

- Which countries require in-country hosting, and which accept the Singapore hub? Has each regulator been notified of cloud outsourcing where required?

- Is mainland China in scope? It needs the separate AWS China partition and its own setup.

- Does each country company run its own directory (Entra ID, Okta, AD), or is there one group directory?

- Which banks hold the premium accounts in each country, and do they offer APIs?

- Which ERP holds each entity's general ledger, and what is the group reporting currency?

- What are the required retention periods for policy, financial and claim records per country?

- Does the client have an AWS Enterprise Agreement, credits or MAP funding?

### Sources

- [.NET and .NET Core support policy](https://dotnet.microsoft.com/platform/support/policy/dotnet-core)

- [PostgreSQL versioning policy](https://www.postgresql.org/support/versioning)

- [React 19.3 release](https://react.dev/blog/2026/09/09/react-19-3)

- [AWS Regions list](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html)

- [Anthropic models on Amazon Bedrock for in-region inference in Seoul and Singapore](https://aws.amazon.com/blogs/machine-learning/introducing-anthropic-models-on-amazon-bedrock-for-in-region-inference-in-seoul-and-singapore/)

Other product, regulatory and pricing facts come from general knowledge as of mid-2026. Check licence terms, AWS service availability per region, and each country's rules with vendors and local counsel before committing.
