# Tech Stack by Layer: Stock Broking Platform (India)

> This document arranges the choices in the [target tech stack](Target-Tech-Stack.md) by architecture layer. The reasons are in that document and in the [technical architecture](Technical-Architecture.md). All diagrams are in the [diagram gallery](diagrams/README.md).

The stack has **12 layers**:

- **Layers 1 to 7** handle each request, from the trader's screen through the trading core down to the data, plus analytics and AI.
- **Layers 8 to 12** support every layer: identity, security, observability, infrastructure and delivery.

Layer 3 is the **trading core**, which runs in a Mumbai data centre; most other layers run on AWS Mumbai.

[![Tech stack by layer](diagrams/png/hld-00-tech-stack-by-layer.png)](diagrams/png/hld-00-tech-stack-by-layer.png)

[SVG](diagrams/svg/hld-00-tech-stack-by-layer.svg) · [Mermaid source](diagrams/src/hld-00-tech-stack-by-layer.mmd)

---

## 1. Presentation (UI) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Web trading terminal | React 19 + TypeScript + Vite; Web Workers decode ticks off the main thread | Angular 21 |
| Charts | TradingView Advanced Charts (broker licence) or Lightweight Charts | ChartIQ |
| Mobile apps | Flutter (Android first, iOS) | Expo React Native |
| Back-office and risk consoles | React + AG Grid | – |
| Streaming client | Binary WebSocket protocol with LTP, quote and full-depth modes | Server-sent events |
| State | Zustand + TanStack Query | Redux Toolkit |

## 2. Edge and API gateway layer

| Component | Primary | Alternate |
| --- | --- | --- |
| CDN and protection | CloudFront, AWS WAF, Shield Advanced | Cloudflare, Akamai |
| WebSocket ingress | Network Load Balancer to ws-gateway pods | ALB |
| REST ingress | ALB → trading-api and other services (Envoy / Gateway API on EKS) | Kong |
| Public trading API | OAuth 2.0, static IP whitelisting, algo id checks, per-user rate limits | API Gateway |

## 3. Trading core (low-latency) layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Language | Go, allocation-free hot paths | Java 25 (ZGC); C++ / Rust for gateways |
| Sequencer and journal | Custom sequencer, NVMe journal, synchronous replication to standby | Chronicle Queue (Java) |
| OMS | In-memory, single-writer per client shard | – |
| RMS | In-memory pre-trade checks, margin from exchange risk parameter files | Vendor RMS |
| Exchange gateways | Exchange trading protocols (NSE, BSE, MCX) over leased lines | Vendor gateways |
| Market data | Feed handlers (multicast, A/B arbitration), normaliser, conflation | Vendor feed |
| Hosting | Bare metal in a Mumbai data centre, active-passive pairs | Exchange colocation |

## 4. Platform services and integration layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Event backbone | Kafka (DC) + Amazon MSK (cloud) with MirrorMaker 2 | Redpanda, NATS JetStream |
| Tick bus to cloud | NATS JetStream or Kafka | – |
| Client services | Go (trading-api, ws-gateway); NestJS (onboarding, funds, back office) | Spring Boot |
| KYC | DigiLocker, PAN verification, KRA, CKYC, video IPV, Aadhaar eSign, penny drop (via licensed providers) | Direct integrations |
| Payments | UPI and net banking via payment aggregators; UPI block mechanism; bank payout APIs | Direct bank integrations |
| Clearing and depository | NSE Clearing, ICCL, MCXCCL; CDSL, NSDL (files and APIs) | – |
| Back office | Built ledger and contract notes; bought regulatory reporting | Fully bought back office |
| Notifications | Email (SES), SMS (DLT-registered), push | – |

## 5. Data layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Transactional (cloud) | Aurora PostgreSQL | – |
| Transactional (DC) | PostgreSQL on bare metal | – |
| Hot state | In-memory (OMS, RMS); Valkey for quotes, sessions | Aerospike |
| Time series | ClickHouse | TimescaleDB, kdb+ |
| Records | S3 Object Lock (compliance mode) | – |
| Event log | Kafka with tiered storage to S3 | – |

## 6. Analytics and reporting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Client reports | P&L, tax P&L, ledger, holdings statements, contract notes | – |
| Regulatory reports | Exchange, depository and SEBI returns from back office | Vendor reporting module |
| Surveillance | Exchange alerts + internal rules on ClickHouse; case management | Vendor surveillance |
| Dashboards | Apache Superset on ClickHouse; Grafana for live operations | Metabase |
| Long-term history | S3 data lake + Athena | – |

## 7. AI layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Language models | Amazon Bedrock (Claude), in India region | Self-hosted open models |
| Support assistant | Retrieval over help content and the client's own data | – |
| KYC and fraud | Document checks, fraud signals for human review | Vendor models |
| Surveillance | Anomaly detection to rank alerts | – |
| Out of scope | Order routing, risk checks, investment advice | – |

---

## 8. Identity and access layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Identity provider | Keycloak in India | Amazon Cognito |
| Retail login | Password + TOTP, device-bound biometric | – |
| API users | OAuth 2.0 apps, daily tokens, static IPs | – |
| Staff | SSO + MFA, privileged access management | CyberArk |

## 9. Security and compliance layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Keys | HSMs (DC), KMS (cloud) | CloudHSM |
| Detection and response | SIEM + 24x7 SOC; GuardDuty, Security Hub | Managed SOC |
| Assurance | VAPT, cyber audits, code review of trading core | – |
| Frameworks | SEBI CSCRF, SEBI cloud framework, CERT-In directions, DPDP Act, exchange and depository rules | – |

## 10. Observability layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Metrics | Prometheus (+ HdrHistogram latency) | Datadog |
| Logs and traces | Loki, Tempo, OpenTelemetry | Elastic |
| Dashboards | Grafana (trading war room) | – |
| Clock | PTP / NTP monitoring | – |

## 11. Infrastructure and hosting layer

| Component | Primary | Alternate |
| --- | --- | --- |
| Data centres | Mumbai primary, DR in another city, leased lines to exchanges | Exchange colocation |
| Cloud | AWS ap-south-1 (EKS, Aurora, MSK, S3), ap-south-2 DR | – |
| Links | AWS Direct Connect x2, different providers | VPN backup |
| Kubernetes | EKS with Karpenter | ECS |

## 12. DevOps, quality and DR layer

| Component | Primary | Alternate |
| --- | --- | --- |
| CI/CD | GitHub Actions, Argo CD, Ansible | GitLab CI, Jenkins |
| IaC | Terraform | Pulumi |
| Testing | Unit, property and simulator tests; full-day replays; mock trading with exchanges | – |
| Release control | Trading path outside market hours only; change advisory | – |
| DR | DR DC with exchange DR links; Aurora Global Database; scheduled live DR sessions | – |
