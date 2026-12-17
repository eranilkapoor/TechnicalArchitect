# Target Tech Stack: Stock Broking Platform (India)

December 2026 · Based on the [PMP project plan](PMP-Project-Plan.md) in this folder.

> The same choices arranged by architecture layer are in [Tech stack by layer](Tech-Stack-by-Layer.md). How they fit together is in the [technical architecture](Technical-Architecture.md). Diagrams are in the [diagram gallery](diagrams/README.md).

## Summary and guiding principles

**The recommended target is a hybrid platform: a low-latency trading core (OMS, RMS, exchange gateways, market data) written in Go on bare-metal servers in a Mumbai data centre with leased lines to the exchanges, and a client-facing tier (web and mobile APIs, streaming, onboarding, funds, back office) on Amazon EKS in AWS Mumbai, linked by AWS Direct Connect and a Kafka event backbone, with all data kept in India.**

The platform is a SEBI-registered discount broker and depository participant offering equity, F&O, commodities, mutual funds and IPOs through a web terminal, mobile apps and a trading API, starting with equity cash.

Guiding principles:

1. **Correctness before speed, then speed.** Every order, trade and rupee must reconcile with the exchange, clearing corporation, depository and bank. Latency is optimised only on the order and market-data paths.
2. **Split by latency and change rate.** The trading core changes slowly and needs predictable microsecond-to-millisecond latency; the client tier changes weekly and needs elastic scale. They run on different platforms.
3. **Events as the source of truth for trading.** Orders and trades are journaled and published to Kafka; positions, client updates, back office and surveillance are built from the same stream and can be replayed.
4. **Regulation is a design input.** SEBI rules on cybersecurity, cloud adoption, client funds, algo trading, 2FA and record keeping shape the architecture from day one.
5. **Market hours are sacred.** No deployments to the trading path during market hours; everything is rehearsed in mock trading sessions.

## Stack at a glance

| Concern | Primary choice | Alternate | Licence |
| --- | --- | --- | --- |
| Trading core language | Go (OMS, RMS, gateways, feed handlers) | Java 25 with ZGC; C++ or Rust for exchange gateways if microseconds matter | Free |
| Client-tier services | Go for trading-api and ws-gateway; TypeScript (NestJS) for onboarding, funds, back-office APIs | Java + Spring Boot | Free |
| Exchange connectivity | Exchange trading APIs (for example NSE NNF / NEAT-compatible interfaces, BSE ETI, MCX) over leased lines from a Mumbai data centre | Exchange colocation (only for latency-sensitive proprietary flow) | Exchange fees |
| Market data | Exchange multicast feeds → Go feed handlers → normaliser → NATS JetStream or Kafka → WebSocket gateways | Licensed data vendor feed for non-real-time use | Exchange data fees |
| Event backbone | Apache Kafka in the data centre + Amazon MSK in the cloud, mirrored with MirrorMaker 2 | Redpanda | Free / pay per use |
| Web terminal | React 19 + TypeScript + Vite, Web Workers for tick processing | Angular 21 | Free |
| Charts | TradingView Advanced Charts (licence from TradingView for brokers) or Lightweight Charts (open source) | ChartIQ | Free / licensed |
| Mobile | Flutter (single codebase, smooth rendering of fast-changing data) | Expo React Native | Free |
| Streaming protocol | WebSocket with compact binary frames (quote modes: LTP, quote, full depth) | Server-sent events for low-frequency updates | Free |
| Transactional database | PostgreSQL: Amazon Aurora PostgreSQL in the cloud; PostgreSQL on bare metal for the trading core's persistence | – | Pay per use |
| Hot state | In-process memory in OMS and RMS, journaled to disk and Kafka; Valkey for quotes, sessions and client state in the cloud | Aerospike | Free |
| Time-series and analytics | ClickHouse (ticks, candles, order analytics, surveillance) | TimescaleDB, kdb+ | Free / managed |
| Documents and records | Amazon S3 with Object Lock (contract notes, statements, logs) | – | Pay per GB |
| Identity | Keycloak (self-hosted in India): password + TOTP, device binding, OAuth 2.0 for API apps | Amazon Cognito; ForgeRock | Free |
| KYC | DigiLocker (Aadhaar), PAN verification, KRA, CKYC, video IPV, Aadhaar eSign, penny-drop bank verification, through licensed KYC providers | Build directly where APIs allow | Per verification |
| Payments | UPI and net banking through payment aggregators; UPI block mechanism for trading (where offered); bank APIs for payouts | Direct bank integrations | Per transaction |
| Back office | Build core ledger and contract notes; consider a specialised broker back-office product for regulatory reports | Fully bought back office | Licence or build |
| Client-tier hosting | Amazon EKS (ap-south-1), 3 AZs, Karpenter | ECS on Fargate | Pay per use |
| Trading core hosting | Bare-metal servers in a Mumbai data centre, active-passive pairs, DR site in another city | Exchange colocation racks | Capex / rent |
| Cloud-DC link | AWS Direct Connect, two connections from different providers | Site-to-site VPN (backup only) | Pay per port-hour |
| Observability | OpenTelemetry, Prometheus, Grafana, Loki, Tempo; HdrHistogram latency metrics | Datadog | Free / pay |
| Security | HSMs for signing keys; SIEM and SOC (as required by SEBI's cybersecurity framework); WAF, Shield Advanced, GuardDuty | Third-party managed SOC | Varies |
| CI/CD | GitHub Actions; Argo CD (GitOps) for EKS; Ansible for bare metal | GitLab CI | Free |
| IaC | Terraform | Pulumi | Free |
| Testing | Go testing + property tests, exchange simulators, replay of recorded market days, k6 and custom load generators, chaos tests | – | Free |
| AI | Amazon Bedrock (Claude) for support and document Q&A; ML models for KYC fraud and surveillance anomalies; **no AI in order routing or risk decisions** | Self-hosted open models | Per token |

## Key decisions and reasons

### Why a hybrid of data centre and cloud

- The trading core must reach exchanges with low, predictable latency over certified leased lines. Exchange connectivity from a public cloud region is possible for some segments but adds jitter and certification complexity; a data centre in Mumbai near the exchanges is the common pattern.
- The client tier has spiky, elastic load (market open, results days, budget day) and frequent releases: a perfect fit for EKS with autoscaling.
- SEBI's **framework for adoption of cloud services by regulated entities** (2023) permits cloud use with conditions (data localisation in India, audit rights, empanelled cloud providers, exit strategy). The design keeps all data in Indian regions and data centres.

### Why Go for the trading core

- Predictable low latency with a modern garbage collector, simple concurrency, small static binaries, fast builds and a large hiring pool in India.
- Hot paths avoid allocations (object pools, pre-allocated ring buffers) so GC pauses stay in microseconds.
- **Choose Java with ZGC** if the team is Java-first; **C++ or Rust** only for gateways competing on microseconds (proprietary flow), which a retail broker usually does not need.

### Why in-memory OMS and RMS with a journal

- Pre-trade risk must complete in well under a millisecond for every order. Client limits, margins, positions and instrument data live in memory.
- Every state change is written to an append-only journal and Kafka, so state can be rebuilt after a restart and replicated to the standby.
- The design follows a single-writer pattern per partition (clients are sharded across OMS/RMS instances) to avoid locks.

### Why Kafka as the backbone

- Orders, trades, positions and ticks feed many consumers (client updates, back office, surveillance, analytics, reports).
- Kafka's log can be replayed, which is how positions are rebuilt and how test environments replay a full trading day.

### Why Keycloak for identity

- Full control over login flows (password + TOTP, device binding, biometric unlock on registered devices), session rules per SEBI 2FA requirements, and OAuth 2.0 for API apps.
- Self-hosted in India keeps identity data local. **Cognito** is the managed alternative if its customisation is enough.

### Why Flutter for mobile

- Smooth rendering of watchlists and depth that update many times per second; one codebase for Android (the large majority of Indian retail traders) and iOS.

## Indian regulatory requirements (confirm each with compliance)

| Requirement | Design response |
| --- | --- |
| SEBI Cybersecurity and Cyber Resilience Framework (CSCRF, 2024) | Security operations centre, VAPT, cyber audit, incident response and reporting, asset inventory, privileged access management, backup and recovery tests |
| SEBI cloud framework (2023) | Data in India, empanelled cloud provider regions, audit rights, exit plan, shared responsibility documented |
| CERT-In directions | Incident reporting within 6 hours; logs kept in India for 180 days; synchronised clocks (NTP from approved sources) |
| Two-factor authentication | Password plus TOTP or device-bound biometric for every login |
| Retail algo trading framework (2025) | API users identified, static IP whitelisting, algo orders tagged with exchange-provided IDs, order rate thresholds, broker responsible for algos offered |
| Client funds and securities | Funds held in client bank accounts, running account settlement, collateral via pledge (no pool account transfers), DDPI / e-DIS for sell authorisation |
| UPI block mechanism for secondary market | Support the blocking method where mandated or offered |
| Contract notes | Digitally signed, sent within 24 hours of trade |
| Record keeping | Orders, trades, communications and logs retained for the required periods (S3 Object Lock) |
| Surveillance | Exchange alerts plus internal surveillance with case management |
| DPDP Act 2023 | Consent, purpose limitation, rights requests, breach process |

## Architecture decisions to record as ADRs

| # | Decision | Chosen | Main alternate |
| --- | --- | --- | --- |
| 1 | Deployment model | Hybrid: DC trading core + AWS client tier | All in DC; all in cloud |
| 2 | Trading core language | Go | Java (ZGC), C++ |
| 3 | OMS/RMS state | In memory + journal + Kafka | Database-centric |
| 4 | Event backbone | Kafka + MSK, mirrored | NATS JetStream |
| 5 | Tick storage | ClickHouse | TimescaleDB, kdb+ |
| 6 | Client tier platform | EKS | ECS Fargate |
| 7 | Identity | Keycloak in India | Cognito |
| 8 | Mobile | Flutter | React Native |
| 9 | Charts | TradingView | ChartIQ |
| 10 | Back office | Build core, buy regulatory reporting | Buy all |
| 11 | AI scope | Support, KYC, surveillance only | AI in trading decisions (rejected) |

## Open questions

- Which segments and exchanges at launch (equity cash only, or F&O and commodities)?
- Own data centre, or a managed colocation provider in Mumbai? Which city for DR, aligned with the exchanges' DR sites?
- Build or buy the back office (regulatory returns, exchange and depository reporting)?
- Is a trading API for algo users in the first year, and which algo types will be offered?
- Target scale: clients at launch and in year 3, peak orders per second at market open.
