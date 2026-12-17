# Diagram gallery: Travel Management CRM (multi-tenant SaaS)

Rendered diagrams for the [technical architecture](../Technical-Architecture.md), the [target tech stack](../Target-Tech-Stack.md) and the [tech stack by layer](../Tech-Stack-by-Layer.md). Each diagram comes in three forms:

- `png/`: high-resolution images for slides and documents
- `svg/`: scalable vector images for the web and for zooming
- `src/`: Mermaid source, the one to edit

Click any image to open it at full size. To re-render after editing a source file, run `./render.sh` (needs Node.js; see the comments in the script).

## Contents

| Group | Diagrams |
| --- | --- |
| [High-level design](#high-level-design) | Tech stack by layer, System context (C4 level 1), Container architecture (C4 level 2), Module context map, Multi-tenancy model |
| [Low-level design](#low-level-design) | Core entity model, Booking state machine |
| [Business flows](#business-flows) | Lead to booking, Supplier booking saga, Payment and reconciliation |
| [Infrastructure and security](#infrastructure-and-security) | AWS deployment, Authentication and tenant isolation |
| [Operations and roadmap](#operations-and-roadmap) | CI/CD and observability, Delivery roadmap |

---

## High-level design

### HLD-00 Tech stack by layer

The primary technology choices in 12 layers: seven on the request path and five supporting layers.

[![Tech stack by layer](png/hld-00-tech-stack-by-layer.png)](png/hld-00-tech-stack-by-layer.png)

[SVG](svg/hld-00-tech-stack-by-layer.svg) · [Source](src/hld-00-tech-stack-by-layer.mmd)

### HLD-01 System context (C4 level 1)

The CRM, the people who use it and every external system it talks to: travel supply, payments, finance and communication.

[![System context (C4 level 1)](png/hld-01-system-context.png)](png/hld-01-system-context.png)

[SVG](svg/hld-01-system-context.svg) · [Source](src/hld-01-system-context.mmd)

### HLD-02 Container architecture (C4 level 2)

Clients, edge, the request-path and background services on ECS, messaging, data stores and external services.

[![Container architecture (C4 level 2)](png/hld-02-container-architecture.png)](png/hld-02-container-architecture.png)

[SVG](svg/hld-02-container-architecture.svg) · [Source](src/hld-02-container-architecture.mmd)

### HLD-03 Module context map

Business modules along the lead-to-booking value chain, the events between them and the anti-corruption layer to suppliers.

[![Module context map](png/hld-03-module-context-map.png)](png/hld-03-module-context-map.png)

[SVG](svg/hld-03-module-context-map.svg) · [Source](src/hld-03-module-context-map.mmd)

### HLD-04 Multi-tenancy model

Pool, bridge and silo tenant tiers and the guard rails that keep each agency's data separate.

[![Multi-tenancy model](png/hld-04-multi-tenancy-model.png)](png/hld-04-multi-tenancy-model.png)

[SVG](svg/hld-04-multi-tenancy-model.svg) · [Source](src/hld-04-multi-tenancy-model.mmd)

---

## Low-level design

### LLD-01 Core entity model

Tenants, leads, customers, itineraries, quote versions, bookings, segments, invoices and payments.

[![Core entity model](png/lld-01-entity-model.png)](png/lld-01-entity-model.png)

[SVG](svg/lld-01-entity-model.svg) · [Source](src/lld-01-entity-model.mmd)

### LLD-02 Booking state machine

Every booking status from draft through holds, payment, confirmation, amendment, cancellation and refund.

[![Booking state machine](png/lld-02-booking-state-machine.png)](png/lld-02-booking-state-machine.png)

[SVG](svg/lld-02-booking-state-machine.svg) · [Source](src/lld-02-booking-state-machine.mmd)

---

## Business flows

### FLOW-01 Lead to booking

From an enquiry to an accepted, versioned quote ready to book.

[![Lead to booking](png/flow-01-lead-to-booking.png)](png/flow-01-lead-to-booking.png)

[SVG](svg/flow-01-lead-to-booking.svg) · [Source](src/flow-01-lead-to-booking.mmd)

### FLOW-02 Supplier booking saga

Holding, paying and confirming hotel and flight segments, with compensation when ticketing fails.

[![Supplier booking saga](png/flow-02-supplier-booking-saga.png)](png/flow-02-supplier-booking-saga.png)

[SVG](svg/flow-02-supplier-booking-saga.svg) · [Source](src/flow-02-supplier-booking-saga.mmd)

### FLOW-03 Payment and reconciliation

Hosted payment links, verified webhooks, the outbox and accounting postings.

[![Payment and reconciliation](png/flow-03-payment-reconciliation.png)](png/flow-03-payment-reconciliation.png)

[SVG](svg/flow-03-payment-reconciliation.svg) · [Source](src/flow-03-payment-reconciliation.mmd)

---

## Infrastructure and security

### INFRA-01 AWS deployment

Mumbai primary region across three AZs, with a pilot-light DR region in Hyderabad.

[![AWS deployment](png/infra-01-aws-deployment.png)](png/infra-01-aws-deployment.png)

[SVG](svg/infra-01-aws-deployment.svg) · [Source](src/infra-01-aws-deployment.mmd)

### SEC-01 Authentication and tenant isolation

OIDC login through the BFF and row-level security driven by the tenant in the token.

[![Authentication and tenant isolation](png/sec-01-auth-and-tenant-isolation.png)](png/sec-01-auth-and-tenant-isolation.png)

[SVG](svg/sec-01-auth-and-tenant-isolation.svg) · [Source](src/sec-01-auth-and-tenant-isolation.mmd)

---

## Operations and roadmap

### OPS-01 CI/CD and observability

Pipeline stages, progressive deployment and the telemetry path.

[![CI/CD and observability](png/ops-01-cicd-and-observability.png)](png/ops-01-cicd-and-observability.png)

[SVG](svg/ops-01-cicd-and-observability.svg) · [Source](src/ops-01-cicd-and-observability.mmd)

### MIG-01 Delivery roadmap

The four phases from the original plan (MVP, core expansion, differentiators, scale) as a timeline.

[![Delivery roadmap](png/mig-01-phase-roadmap.png)](png/mig-01-phase-roadmap.png)

[SVG](svg/mig-01-phase-roadmap.svg) · [Source](src/mig-01-phase-roadmap.mmd)

