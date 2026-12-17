# Diagram gallery: Stock Broking Platform (India)

Rendered diagrams for the [technical architecture](../Technical-Architecture.md), the [target tech stack](../Target-Tech-Stack.md) and the [tech stack by layer](../Tech-Stack-by-Layer.md). Each diagram comes in three forms:

- `png/`: high-resolution images for slides and documents
- `svg/`: scalable vector images for the web and for zooming
- `src/`: Mermaid source, the one to edit

Click any image to open it at full size. To re-render after editing a source file, run `./render.sh` (needs Node.js; see the comments in the script).

## Contents

| Group | Diagrams |
| --- | --- |
| [High-level design](#high-level-design) | Tech stack by layer, System context (C4 level 1), Container architecture (C4 level 2), Trading core, Market data fan-out |
| [Low-level design](#low-level-design) | Core entity model, Order state machine |
| [Business flows](#business-flows) | Onboarding and KYC, Order placement, Funds and settlement |
| [Infrastructure and security](#infrastructure-and-security) | Hybrid deployment, Authentication and API access |
| [Operations and roadmap](#operations-and-roadmap) | Trading day operations, Roadmap |

---

## High-level design

### HLD-00 Tech stack by layer

The primary technology choices in 12 layers: seven on the request path and five supporting layers.

[![Tech stack by layer](png/hld-00-tech-stack-by-layer.png)](png/hld-00-tech-stack-by-layer.png)

[SVG](svg/hld-00-tech-stack-by-layer.svg) · [Source](src/hld-00-tech-stack-by-layer.mmd)

### HLD-01 System context (C4 level 1)

The platform, its users, and the exchanges, clearing corporations, depositories, KYC, payment and regulatory systems around it.

[![System context (C4 level 1)](png/hld-01-system-context.png)](png/hld-01-system-context.png)

[SVG](svg/hld-01-system-context.svg) · [Source](src/hld-01-system-context.mmd)

### HLD-02 Container architecture (C4 level 2)

The hybrid split: client-facing services on AWS, the low-latency trading core in a Mumbai data centre, linked by Direct Connect and Kafka.

[![Container architecture (C4 level 2)](png/hld-02-container-architecture.png)](png/hld-02-container-architecture.png)

[SVG](svg/hld-02-container-architecture.svg) · [Source](src/hld-02-container-architecture.mmd)

### HLD-03 Trading core

Sequencer, OMS, in-memory RMS checks, exchange gateways, positions, and the event stream to clients, back office and surveillance.

[![Trading core](png/hld-03-trading-core.png)](png/hld-03-trading-core.png)

[SVG](svg/hld-03-trading-core.svg) · [Source](src/hld-03-trading-core.mmd)

### HLD-04 Market data fan-out

Exchange feeds decoded and normalised in the data centre, then fanned out to about two million client connections from the cloud.

[![Market data fan-out](png/hld-04-market-data-fanout.png)](png/hld-04-market-data-fanout.png)

[SVG](svg/hld-04-market-data-fanout.svg) · [Source](src/hld-04-market-data-fanout.mmd)

---

## Low-level design

### LLD-01 Core entity model

Clients, KYC, bank and demat accounts, instruments, orders, trades, positions, holdings, ledger and pledges.

[![Core entity model](png/lld-01-entity-model.png)](png/lld-01-entity-model.png)

[SVG](svg/lld-01-entity-model.svg) · [Source](src/lld-01-entity-model.mmd)

### LLD-02 Order state machine

Order statuses from receipt through RMS, exchange acknowledgement, fills, modifications, cancellations and expiry.

[![Order state machine](png/lld-02-order-state-machine.png)](png/lld-02-order-state-machine.png)

[SVG](svg/lld-02-order-state-machine.svg) · [Source](src/lld-02-order-state-machine.mmd)

---

## Business flows

### FLOW-01 Onboarding and KYC

Fully digital account opening: PAN, KRA, DigiLocker, video IPV, bank verification, eSign, demat account and UCC registration.

[![Onboarding and KYC](png/flow-01-onboarding-kyc.png)](png/flow-01-onboarding-kyc.png)

[SVG](svg/flow-01-onboarding-kyc.svg) · [Source](src/flow-01-onboarding-kyc.mmd)

### FLOW-02 Order placement

From the client app through the cloud API, OMS, RMS and exchange gateway, with real-time updates back to the client.

[![Order placement](png/flow-02-order-placement.png)](png/flow-02-order-placement.png)

[SVG](svg/flow-02-order-placement.svg) · [Source](src/flow-02-order-placement.mmd)

### FLOW-03 Funds and settlement

Pay-in, T+1 settlement with the clearing corporation and depository, payouts and running account settlement.

[![Funds and settlement](png/flow-03-funds-and-settlement.png)](png/flow-03-funds-and-settlement.png)

[SVG](svg/flow-03-funds-and-settlement.svg) · [Source](src/flow-03-funds-and-settlement.mmd)

---

## Infrastructure and security

### INFRA-01 Hybrid deployment

Primary and DR data centres for the trading core, AWS Mumbai and Hyderabad for the client tier, and the links between them.

[![Hybrid deployment](png/infra-01-hybrid-deployment.png)](png/infra-01-hybrid-deployment.png)

[SVG](svg/infra-01-hybrid-deployment.svg) · [Source](src/infra-01-hybrid-deployment.mmd)

### SEC-01 Authentication and API access

Two-factor login for retail clients, controls for API and algo users, and privileged access for staff and dealers.

[![Authentication and API access](png/sec-01-auth-and-api-access.png)](png/sec-01-auth-and-api-access.png)

[SVG](svg/sec-01-auth-and-api-access.svg) · [Source](src/sec-01-auth-and-api-access.mmd)

---

## Operations and roadmap

### OPS-01 Trading day operations

Pre-open loading, market-hours monitoring and post-close processing.

[![Trading day operations](png/ops-01-trading-day-operations.png)](png/ops-01-trading-day-operations.png)

[SVG](svg/ops-01-trading-day-operations.svg) · [Source](src/ops-01-trading-day-operations.mmd)

### MIG-01 Roadmap

Licences and infrastructure, build, exchange certification and launch, then F&O, the trading API and more products.

[![Roadmap](png/mig-01-roadmap.png)](png/mig-01-roadmap.png)

[SVG](svg/mig-01-roadmap.svg) · [Source](src/mig-01-roadmap.mmd)

