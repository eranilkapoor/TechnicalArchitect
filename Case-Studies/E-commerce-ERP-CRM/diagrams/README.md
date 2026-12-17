# Diagram gallery: Multi-vendor E-commerce ERP and CRM

Rendered diagrams for the [technical architecture](../Technical-Architecture.md), the [target tech stack](../Target-Tech-Stack.md) and the [tech stack by layer](../Tech-Stack-by-Layer.md). Each diagram comes in three forms:

- `png/`: high-resolution images for slides and documents
- `svg/`: scalable vector images for the web and for zooming
- `src/`: Mermaid source, the one to edit

Click any image to open it at full size. To re-render after editing a source file, run `./render.sh` (needs Node.js; see the comments in the script).

## Contents

| Group | Diagrams |
| --- | --- |
| [High-level design](#high-level-design) | Tech stack by layer, System context (C4 level 1), Container architecture (C4 level 2), Module context map, Search and catalogue pipeline |
| [Low-level design](#low-level-design) | Core entity model, Order state machine, Inventory reservation |
| [Business flows](#business-flows) | Checkout and payment, Seller settlement, Fulfilment and returns |
| [Infrastructure and security](#infrastructure-and-security) | AWS deployment, Identities, roles and access |
| [Operations and roadmap](#operations-and-roadmap) | Peak sale readiness, Delivery roadmap |

---

## High-level design

### HLD-00 Tech stack by layer

The primary technology choices in 12 layers: seven on the request path and five supporting layers.

[![Tech stack by layer](png/hld-00-tech-stack-by-layer.png)](png/hld-00-tech-stack-by-layer.png)

[SVG](svg/hld-00-tech-stack-by-layer.svg) · [Source](src/hld-00-tech-stack-by-layer.mmd)

### HLD-01 System context (C4 level 1)

The platform, its shoppers, buyers, sellers and staff, and the payment, logistics, tax and engagement systems around it.

[![System context (C4 level 1)](png/hld-01-system-context.png)](png/hld-01-system-context.png)

[SVG](svg/hld-01-system-context.svg) · [Source](src/hld-01-system-context.mmd)

### HLD-02 Container architecture (C4 level 2)

Channels, edge, request-path and background services, messaging, data stores and external services.

[![Container architecture (C4 level 2)](png/hld-02-container-architecture.png)](png/hld-02-container-architecture.png)

[SVG](svg/hld-02-container-architecture.svg) · [Source](src/hld-02-container-architecture.mmd)

### HLD-03 Module context map

Marketplace, ERP and CRM modules along the order flow, and the events between them.

[![Module context map](png/hld-03-module-context-map.png)](png/hld-03-module-context-map.png)

[SVG](svg/hld-03-module-context-map.svg) · [Source](src/hld-03-module-context-map.mmd)

### HLD-04 Search and catalogue pipeline

From seller listings through validation and moderation to the search index, image CDN and external product feeds.

[![Search and catalogue pipeline](png/hld-04-search-and-catalogue-pipeline.png)](png/hld-04-search-and-catalogue-pipeline.png)

[SVG](svg/hld-04-search-and-catalogue-pipeline.svg) · [Source](src/hld-04-search-and-catalogue-pipeline.mmd)

---

## Low-level design

### LLD-01 Core entity model

Sellers, products, variants, stock, prices, orders split into sub-orders, payments, shipments, settlements and procurement.

[![Core entity model](png/lld-01-entity-model.png)](png/lld-01-entity-model.png)

[SVG](svg/lld-01-entity-model.svg) · [Source](src/lld-01-entity-model.mmd)

### LLD-02 Order state machine

Sub-order statuses from placement through payment, packing, shipping, delivery, RTO, returns and refunds.

[![Order state machine](png/lld-02-order-state-machine.png)](png/lld-02-order-state-machine.png)

[SVG](svg/lld-02-order-state-machine.svg) · [Source](src/lld-02-order-state-machine.mmd)

### LLD-03 Inventory reservation

How stock is reserved atomically at checkout, committed on payment and released on failure, without overselling.

[![Inventory reservation](png/lld-03-inventory-reservation.png)](png/lld-03-inventory-reservation.png)

[SVG](svg/lld-03-inventory-reservation.svg) · [Source](src/lld-03-inventory-reservation.mmd)

---

## Business flows

### FLOW-01 Checkout and payment

Pricing, stock reservation, order split by seller, hosted payment with split transfers, and confirmation.

[![Checkout and payment](png/flow-01-checkout-and-payment.png)](png/flow-01-checkout-and-payment.png)

[SVG](svg/flow-01-checkout-and-payment.svg) · [Source](src/flow-01-checkout-and-payment.mmd)

### FLOW-02 Seller settlement

Commission, fees, GST TCS and income tax TDS deductions, ledger postings and payouts to sellers.

[![Seller settlement](png/flow-02-seller-settlement.png)](png/flow-02-seller-settlement.png)

[SVG](svg/flow-02-seller-settlement.svg) · [Source](src/flow-02-seller-settlement.mmd)

### FLOW-03 Fulfilment and returns

Packing, courier booking, e-way bills, tracking, reverse pickup, quality check and refund.

[![Fulfilment and returns](png/flow-03-fulfilment-and-returns.png)](png/flow-03-fulfilment-and-returns.png)

[SVG](svg/flow-03-fulfilment-and-returns.svg) · [Source](src/flow-03-fulfilment-and-returns.mmd)

---

## Infrastructure and security

### INFRA-01 AWS deployment

Mumbai primary region across three AZs with a waiting room at the edge, and warm-standby DR in Hyderabad.

[![AWS deployment](png/infra-01-aws-deployment.png)](png/infra-01-aws-deployment.png)

[SVG](svg/infra-01-aws-deployment.svg) · [Source](src/infra-01-aws-deployment.mmd)

### SEC-01 Identities, roles and access

Separate identity pools for shoppers, staff, sellers and machine clients, and how each is authorized.

[![Identities, roles and access](png/sec-01-roles-and-access.png)](png/sec-01-roles-and-access.png)

[SVG](svg/sec-01-roles-and-access.svg) · [Source](src/sec-01-roles-and-access.mmd)

---

## Operations and roadmap

### OPS-01 Peak sale readiness

Preparing for, running and closing out a flash sale or festive peak.

[![Peak sale readiness](png/ops-01-peak-sale-readiness.png)](png/ops-01-peak-sale-readiness.png)

[SVG](svg/ops-01-peak-sale-readiness.svg) · [Source](src/ops-01-peak-sale-readiness.mmd)

### MIG-01 Delivery roadmap

Foundation, marketplace MVP, ERP and CRM, then scale and AI.

[![Delivery roadmap](png/mig-01-roadmap.png)](png/mig-01-roadmap.png)

[SVG](svg/mig-01-roadmap.svg) · [Source](src/mig-01-roadmap.mmd)

