# Technical Architecture: Stock Broking Platform (India)

| | |
| --- | --- |
| **Status** | Draft for architecture review |
| **Date** | December 2026 |
| **Based on** | [Target tech stack](Target-Tech-Stack.md) (by layer: [Tech stack by layer](Tech-Stack-by-Layer.md)), [PMP project plan](PMP-Project-Plan.md) |
| **Scope** | A SEBI-registered discount broker and depository participant: digital onboarding, web and mobile trading, trading API, market data, risk management, funds, settlement, back office and surveillance |

> All diagrams, in PNG and SVG, are in the [diagram gallery](diagrams/README.md). Regulatory points are summarised for design purposes; confirm every rule with the compliance team before implementation.

---

## Contents

1. [Executive summary](#1-executive-summary)
2. [Business context](#2-business-context)
3. [Architecture drivers](#3-architecture-drivers)
4. [System context](#4-system-context)
5. [Domains and services](#5-domains-and-services)
6. [Container architecture](#6-container-architecture)
7. [Trading core](#7-trading-core)
8. [Market data](#8-market-data)
9. [Data architecture](#9-data-architecture)
10. [Key business flows](#10-key-business-flows)
11. [API and integration architecture](#11-api-and-integration-architecture)
12. [Security architecture](#12-security-architecture)
13. [Deployment architecture](#13-deployment-architecture)
14. [Performance and capacity](#14-performance-and-capacity)
15. [Observability and operations](#15-observability-and-operations)
16. [Resilience and disaster recovery](#16-resilience-and-disaster-recovery)
17. [DevOps and quality](#17-devops-and-quality)
18. [AI architecture](#18-ai-architecture)
19. [Roadmap](#19-roadmap)
20. [Risks and mitigations](#20-risks-and-mitigations)
21. [Architecture decisions](#21-architecture-decisions)

---

## 1. Executive summary

The platform lets retail investors and traders open an account online in minutes, trade on NSE, BSE and MCX from web and mobile, stream live prices, and manage funds and holdings, while the broker manages risk, settlement, compliance and surveillance.

The architecture is **hybrid**:

- a **low-latency trading core** (sequencer, OMS, in-memory RMS, exchange gateways, market-data feed handlers) in **Go** on bare-metal servers in a **Mumbai data centre** with leased lines to the exchanges;
- a **client-facing tier** (trading API, WebSocket streaming, onboarding, funds, back office, reports) on **Amazon EKS** in **AWS Mumbai**, scaling elastically for market open and event days;
- an **event backbone** (Kafka in the DC, Amazon MSK in the cloud) carrying orders, trades, positions and ticks to every consumer, replayable for recovery and testing;
- **PostgreSQL** for accounts, orders history and the ledger, **ClickHouse** for ticks and analytics, **Valkey** for live quotes and sessions, **S3 Object Lock** for records;
- **DR** in a second data centre and AWS Hyderabad, with all data kept in India.

---

## 2. Business context

### 2.1 Actors

| Actor | Main needs |
| --- | --- |
| Retail investor | Simple onboarding, buy and hold, SIPs in stocks and mutual funds, statements, tax reports |
| Active trader | Fast order entry, live depth, charts, F&O, baskets, GTT and stop-loss orders |
| API / algo user | Reliable trading API, streaming data, clear rate limits |
| Dealer | Call-and-trade for clients, limits management |
| Risk team | Live margins and MTM, square-off of shortfalls, limits |
| Surveillance and compliance | Alerts, cases, regulatory reporting, audits |
| Operations, finance, support | Settlement, funds, reconciliations, client service |

### 2.2 Products by phase

Equity cash at launch; then F&O and commodities; then trading API, mutual funds, IPOs (via UPI ASBA) and bonds. See the [roadmap](#19-roadmap).

---

## 3. Architecture drivers

### 3.1 Quality attributes

| Attribute | Target (to confirm) |
| --- | --- |
| Order latency | Inside the platform (API receipt to exchange send): p99 under 5 ms; RMS check p99 under 200 µs |
| Market data latency | Exchange tick to client screen: p99 under 150 ms within India on good networks |
| Throughput (year 3) | 10 million orders per day; 20,000 orders per second burst at market open |
| Concurrent streaming | 2 million WebSocket connections, 50 million subscriptions |
| Availability | 99.99% during market hours for login, order entry and streaming; planned maintenance only outside market hours |
| Correctness | Zero unreconciled trades or fund differences at end of day |
| Recovery | RPO 0 for orders and trades (journal + exchange trade files); RTO 30 minutes for the trading core, aligned with regulatory expectations for business continuity |
| Compliance | SEBI CSCRF, cloud framework, CERT-In, client fund rules, algo framework, DPDP Act |

### 3.2 Constraints

- Exchange connectivity, certification and mock trading are mandatory before go-live and for every major change.
- All data stays in India.
- Trading-path deployments only outside market hours.

---

## 4. System context

[![System context](diagrams/png/hld-01-system-context.png)](diagrams/png/hld-01-system-context.png)

| External system | Purpose |
| --- | --- |
| NSE, BSE, MCX | Order entry, trade confirmations, market data, contract masters, circulars |
| Clearing corporations (NSE Clearing, ICCL, MCXCCL) | Obligations, margins, collateral, settlement |
| Depositories (CDSL, NSDL) | Demat accounts, holdings, pledges, DDPI and e-DIS authorisation |
| DigiLocker, Aadhaar eSign, PAN verification, KRA, CKYC | Digital KYC and account opening |
| Payment aggregators and banks | Pay-in (UPI, net banking), payouts, client bank accounts, statements |
| SEBI and exchanges | Regulatory reports, inspections, alerts |
| Email, SMS, push providers | Contract notes, OTPs, alerts |

---

## 5. Domains and services

| Domain | Services | Location |
| --- | --- | --- |
| Trading | Sequencer, OMS, RMS, exchange gateways, positions and margin engine | DC |
| Market data | Feed handlers, normaliser, tick bus, ws-gateway, candle builder, chart history API | DC + cloud |
| Client access | trading-api (orders, positions, holdings, funds view), Keycloak, user preferences, watchlists, alerts, GTT engine | Cloud |
| Onboarding | Application flow, KYC integrations, eSign, account activation, modifications, closure | Cloud |
| Funds | Pay-in, payouts, client ledger, running account settlement, collateral and pledges | Cloud |
| Back office | Trade import and reconciliation, contract notes, obligations, brokerage and charges, P&L and tax reports, regulatory reports | Cloud |
| Risk and surveillance | Live risk dashboards, auto square-off, surveillance alerts and case management | DC (live risk) + cloud (surveillance) |
| Support | Tickets, AI assistant, dealer desk | Cloud |

**Rule:** the trading core has no synchronous dependency on the cloud during market hours. If Direct Connect fails, the DC can still process orders from dealers and from the DR path, and it buffers events for the cloud.

---

## 6. Container architecture

[![Container architecture](diagrams/png/hld-02-container-architecture.png)](diagrams/png/hld-02-container-architecture.png)

| Container | Technology | Location | Notes |
| --- | --- | --- | --- |
| Web terminal | React 19, Web Workers, TradingView | CloudFront | Binary WebSocket client |
| Mobile apps | Flutter | App stores | Device binding, biometrics |
| trading-api | Go | EKS | REST for orders and portfolio; forwards orders to OMS over Direct Connect (gRPC or a binary protocol) |
| ws-gateway | Go | EKS | Subscriptions, binary frames, conflation, millions of connections |
| onboarding, funds, back-office | NestJS / Go | EKS | Business workflows, integrations |
| Sequencer, OMS, RMS | Go | DC bare metal | In-memory, journaled, active-passive |
| Exchange gateways | Go | DC bare metal | One session group per exchange segment |
| Feed handlers, normaliser | Go | DC bare metal | Multicast receive, gap recovery |
| Kafka / MSK | Kafka | DC + cloud | MirrorMaker 2 between them |
| Keycloak | Keycloak | EKS | Identity |

---

## 7. Trading core

[![Trading core](diagrams/png/hld-03-trading-core.png)](diagrams/png/hld-03-trading-core.png)

### 7.1 Design

- **Sequencer:** assigns a monotonically increasing sequence and order id, writes the order to a local journal (fsync to NVMe) and replicates it to the standby before acknowledging.
- **OMS:** single-writer per client shard; owns order state; handles modify and cancel; matches exchange messages to orders.
- **RMS:** in-memory per client: available funds and collateral, blocked margin, positions, limits. Checks run on every order in microseconds.
- **Exchange gateways:** maintain exchange sessions, message sequencing and throttling (exchanges limit messages per second per session); translate to and from exchange protocols.
- **Positions and margin engine:** updates positions on every trade; recomputes margin requirements using exchange-provided risk parameters (SPAN-style files and exposure margins) loaded each morning and intraday.
- **Journal and Kafka:** every state change is published, so client updates, back office and surveillance are consistent with the OMS.

### 7.2 Pre-trade risk checks

| Check | Purpose |
| --- | --- |
| Funds and margin | Order value or margin within available balance and collateral |
| Price band and circuit limits | Reject prices outside the exchange's allowed range |
| Quantity freeze and lot size | Respect exchange quantity limits; split large F&O orders where allowed |
| Banned securities, MWPL | Block new positions in securities in the F&O ban period |
| Client and segment status | Account active, segment enabled, not suspended |
| Order value and fat-finger limits | Protect clients from typing mistakes |
| Algo and API checks | Algo id present, static IP matched, order rate within threshold |

### 7.3 Order lifecycle

[![Order state machine](diagrams/png/lld-02-order-state-machine.png)](diagrams/png/lld-02-order-state-machine.png)

---

## 8. Market data

[![Market data fan-out](diagrams/png/hld-04-market-data-fanout.png)](diagrams/png/hld-04-market-data-fanout.png)

| Concern | Design |
| --- | --- |
| Ingest | Exchange multicast feeds received on two lines; A/B arbitration and gap recovery |
| Normalise | Common tick format across exchanges; conflation (for example 100 ms per instrument for retail clients) |
| Distribute | Tick bus (NATS JetStream or Kafka) over Direct Connect to the cloud |
| Serve | ws-gateway pods hold client connections; subscription index per instrument; binary frames in three modes (LTP, quote, full depth) |
| Snapshot | Valkey holds the last quote and depth for instant display on subscribe |
| History | Candle builder writes 1-minute to daily OHLC to ClickHouse; chart history API serves TradingView |
| Scale | Horizontal ws-gateway scaling; connection draining on deploys; per-client subscription limits |
| Licensing | Exchange data licences and display rules respected (real-time vs delayed, redistribution limits) |

---

## 9. Data architecture

### 9.1 Stores

| Store | Data | Notes |
| --- | --- | --- |
| In-memory + journal (DC) | Live orders, positions, limits | Rebuilt from journal and Kafka |
| PostgreSQL (DC) | Trading core persistence: order and trade history of the day, limits | Replicated to DR |
| Aurora PostgreSQL (cloud) | Clients, KYC metadata, bank and demat accounts, order and trade history, ledger, back office | Global Database to Hyderabad |
| Valkey | Quotes, depth snapshots, sessions, rate limits | Rebuildable |
| ClickHouse | Ticks, candles, order analytics, surveillance features | Replicated |
| Kafka / MSK | Event log for orders, trades, positions, ticks | Retention per topic; archived to S3 |
| S3 Object Lock | Contract notes, statements, KYC documents (encrypted), audit logs, call recordings | Retention per regulation |

### 9.2 Core entity model

[![Core entity model](diagrams/png/lld-01-entity-model.png)](diagrams/png/lld-01-entity-model.png)

### 9.3 Rules

- **Instrument master** loaded daily from exchange contract files; tokens are the exchange's instrument identifiers.
- **Money** as `numeric` with paise precision; charges (brokerage, STT, exchange fees, SEBI fees, stamp duty, GST) computed per trade and stored.
- **Ledger** is double-entry and immutable; client balances derived; daily reconciliation with bank statements and clearing obligations.
- **KYC documents** encrypted with KMS/HSM-backed keys, access logged, masked in all non-essential views.
- **Retention**: records kept for the periods required by SEBI and exchanges; S3 Object Lock in compliance mode prevents deletion.

---

## 10. Key business flows

### 10.1 Onboarding and KYC

[![Onboarding and KYC](diagrams/png/flow-01-onboarding-kyc.png)](diagrams/png/flow-01-onboarding-kyc.png)

### 10.2 Order placement

[![Order placement](diagrams/png/flow-02-order-placement.png)](diagrams/png/flow-02-order-placement.png)

### 10.3 Funds and settlement

[![Funds and settlement](diagrams/png/flow-03-funds-and-settlement.png)](diagrams/png/flow-03-funds-and-settlement.png)

**Rules:**

- Pay-in accepted only from the client's verified bank accounts (payer account checked on every receipt).
- Margin from pay-in is available immediately; withdrawals limited to the withdrawable balance computed by RMS and back office.
- Sell orders from demat holdings require DDPI or e-DIS authorisation.
- Collateral uses depository pledges, never transfers.
- End of day: trade files from exchanges reconciled with OMS trades; obligations reconciled with clearing corporation files; ledger reconciled with bank.

---

## 11. API and integration architecture

| Interface | Consumers | Design |
| --- | --- | --- |
| Client REST API | Web, mobile | Orders, portfolio, funds, reports; idempotency keys on order placement |
| Streaming | Web, mobile, API users | WebSocket binary protocol; order updates and quotes |
| Trading API (public) | Algo and API users | OAuth 2.0 (daily token after client login with 2FA), static IP, algo id tags, per-user order rate limits, documented SDKs |
| Exchange interfaces | Exchange gateways | Exchange-specified protocols over leased lines |
| Clearing and depository | Back office | File-based and API interfaces per institution |
| KYC and payments | Onboarding, funds | Vendor APIs with circuit breakers and fallbacks |

---

## 12. Security architecture

[![Authentication and API access](diagrams/png/sec-01-auth-and-api-access.png)](diagrams/png/sec-01-auth-and-api-access.png)

| Area | Controls |
| --- | --- |
| Authentication | Password + TOTP or device-bound biometric; session limits; re-authentication for sensitive actions |
| API users | Registered apps, OAuth, static IP whitelisting, algo ids, rate limits |
| Staff | SSO with MFA, privileged access management, session recording for admin access, dealer terminals on restricted networks |
| Network | DC segmented (trading, management, exchange zones); exchange lines isolated; cloud in private subnets; WAF and Shield Advanced at the edge |
| Keys | HSMs for signing (contract notes, eSign integration); KMS for cloud encryption |
| Data | Encryption in transit and at rest; field-level encryption for PAN, Aadhaar-derived data and bank details |
| Detection | SIEM with 24x7 SOC; GuardDuty and Security Hub in cloud; integrity monitoring in DC |
| Assurance | VAPT and cyber audits on the schedule required by SEBI's framework; independent code review of the trading core |
| Incident response | Playbooks; CERT-In reporting within 6 hours; regulator and exchange notification procedures |

---

## 13. Deployment architecture

[![Hybrid deployment](diagrams/png/infra-01-hybrid-deployment.png)](diagrams/png/infra-01-hybrid-deployment.png)

| Item | Choice |
| --- | --- |
| Primary DC | Tier III or better in Mumbai, near the exchanges; two leased-line providers per exchange |
| DR DC | Another city, aligned with the exchanges' DR sites; exchange DR connectivity |
| Cloud | AWS ap-south-1 (EKS across 3 AZs, Aurora, MSK, ClickHouse, S3); ap-south-2 warm standby |
| Links | AWS Direct Connect: two connections from different providers, with BGP failover |
| Clock sync | PTP or NTP from approved sources, monitored; timestamps in UTC with exchange time recorded |

---

## 14. Performance and capacity

| Area | Technique |
| --- | --- |
| Trading core | Single-writer shards, lock-free queues, pre-allocated memory, CPU pinning, kernel tuning, NVMe journals |
| Gateways | Multiple exchange sessions per segment; throttle management; message batching where allowed |
| Market open burst | Pre-warmed connections; admission control at trading-api; queue prioritisation for cancels and square-offs |
| Streaming | Conflation, binary frames, horizontal ws-gateway scaling, connection limits per pod |
| Cloud APIs | Autoscaling on connections and CPU with scheduled pre-scaling before 09:00 |
| Testing | Replay recorded peak days (budget day, results day, expiry day) at 2x speed; exchange simulators |

---

## 15. Observability and operations

[![Trading day operations](diagrams/png/ops-01-trading-day-operations.png)](diagrams/png/ops-01-trading-day-operations.png)

- Prometheus, Grafana, Loki and Tempo across DC and cloud; OpenTelemetry for cloud services.
- **Latency histograms** (HdrHistogram) for each hop: API receipt, OMS, RMS, gateway send, exchange ack.
- **Trading SLO dashboard** for the war room: order success rate, reject reasons, exchange session status, feed lag, WebSocket connections, Direct Connect health.
- Business alerts: unreconciled trades, margin shortfalls, payout failures, KYC vendor failures.
- Runbooks for exchange disconnects, feed gaps, DC-cloud link loss and mass logins at market open.

---

## 16. Resilience and disaster recovery

| Failure | Response |
| --- | --- |
| OMS/RMS server fails | Standby takes over from the replicated journal within seconds; exchange sessions re-established; open orders reconciled with exchange |
| Exchange line fails | Second provider line; session failover |
| Feed gap | Recovery from the exchange's retransmission or snapshot service; A/B line arbitration |
| Direct Connect fails | Second connection; if both fail, DC continues trading for dealers, cloud shows degraded status and queues orders only if explicitly allowed |
| AZ failure | EKS and Aurora multi-AZ |
| Primary DC fails | Switch to DR DC with exchange DR links; rebuild state from replicated journal and exchange order and trade downloads |
| Region failure | Promote Aurora in Hyderabad; switch DNS for the client tier |

DR drills follow exchange and SEBI requirements, including live trading sessions from the DR site on scheduled days.

---

## 17. DevOps and quality

| Practice | Implementation |
| --- | --- |
| Release windows | Trading core: only outside market hours, with rollback plans; client tier: canary releases during the day for non-trading features only |
| Pipelines | GitHub Actions; Argo CD for EKS; Ansible for DC servers; signed artefacts |
| Testing | Unit and property tests for RMS rules; exchange simulator tests; full-day replays; mock trading sessions with exchanges before major changes |
| Change control | Change advisory for trading-path changes; exchange approval where required |
| Chaos | Planned failover tests (process, server, line, link) outside market hours |

---

## 18. AI architecture

| Use case | Approach |
| --- | --- |
| Support assistant | Bedrock (Claude) answers questions about the client's own orders, charges, statements and processes, with retrieval over help content; hands off to humans |
| Document Q&A | Explain contract notes, tax P&L and statements in plain language |
| KYC checks | Document quality, face match support, fraud pattern signals for human review |
| Surveillance | Anomaly detection on order and trade patterns to prioritise alerts for analysts |

**Excluded:** no AI in order routing, risk checks or investment advice. Any client-facing content avoids recommendations unless the broker is registered for that activity.

---

## 19. Roadmap

[![Roadmap](diagrams/png/mig-01-roadmap.png)](diagrams/png/mig-01-roadmap.png)

The [PMP project plan](PMP-Project-Plan.md) targets an MVP in about 6 months and public launch in about 12. The critical path is regulatory: SEBI registration, exchange and depository memberships, connectivity and exchange certification.

---

## 20. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Outage at market open | Pre-scaling, admission control, replay-based load tests, war room |
| Wrong RMS check (losses or regulatory breach) | Rules as tested configuration, property tests, four-eyes review, shadow mode before enabling |
| Exchange certification delays | Early engagement, simulator-first development, dedicated certification team |
| Cyber attack or account takeover | 2FA, device binding, SOC, anomaly detection on logins and payouts |
| Regulatory change | Compliance in architecture reviews; configurable limits and rules |
| DC-cloud link failure | Dual Direct Connect, DC autonomy for trading |
| Key-person dependency on trading core | Documentation, pair programming, runbooks |

---

## 21. Architecture decisions

| # | Decision | Chosen | Alternate | Reason |
| --- | --- | --- | --- | --- |
| 1 | Deployment | Hybrid DC + AWS | All cloud | Exchange latency and certification; cloud elasticity for clients |
| 2 | Core language | Go | Java, C++ | Latency, simplicity, talent |
| 3 | OMS/RMS state | In memory + journal | Database-centric | Microsecond checks, replayable |
| 4 | Backbone | Kafka + MSK | NATS | Replay, ecosystem |
| 5 | Ticks | ClickHouse | TimescaleDB | Compression and query speed at scale |
| 6 | Client tier | EKS | ECS | Many services, WebSocket scale, GitOps |
| 7 | Identity | Keycloak | Cognito | Custom 2FA flows, data in India |
| 8 | Mobile | Flutter | React Native | Rendering of fast-changing data |
| 9 | AI | Support, KYC, surveillance only | AI in trading | Risk and regulation |

Record each as an ADR using the [ADR template](../../Solution-Architect-Study-Guide/templates/ADR-Template.md).
