# Diagram gallery: Insurance Broking Platform (APAC)

Rendered diagrams for the [technical architecture](../Technical-Architecture.md), the [target tech stack](../Target-Tech-Stack.md) and the [tech stack by layer](../Tech-Stack-by-Layer.md). Each diagram comes in three forms:

- `png/`: high-resolution images for slides and documents
- `svg/`: scalable vector images for the web and for zooming
- `src/`: Mermaid source, the one to edit

Click any image to open it at full size.

## Contents

| Group | Diagrams |
| --- | --- |
| [High-level design](#high-level-design) | Layered architecture, system context, value chain, containers, module context map, regional cells, AI gateway, tech stack by layer |
| [Low-level design](#low-level-design) | Module internals, request pipeline, entity model, event delivery, domain classes, state machines, ledger schema |
| [Data](#data) | Data lifecycle |
| [Business flows](#business-flows) | Quote to bind, endorsement, receipt to remittance, renewal, insurer file import |
| [Infrastructure](#infrastructure) | AWS accounts, cell network, multi-AZ deployment |
| [Security](#security) | BFF authentication, authorization model |
| [Operations](#operations) | Observability, CI/CD, disaster recovery failover |
| [Migration](#migration) | Strangler cutover by country, roadmap |

---

## High-level design

### HLD-00 Layered architecture overview

The whole platform on one page, from users and edge services down to data, with cross-cutting concerns.

[![Layered architecture](png/hld-00-layered-architecture.png)](png/hld-00-layered-architecture.png)

[SVG](svg/hld-00-layered-architecture.svg) · [Source](src/hld-00-layered-architecture.mmd)

### HLD-01 System context (C4 level 1)

The platform, its internal users and every external system it talks to.

[![System context](png/hld-01-system-context.png)](png/hld-01-system-context.png)

[SVG](svg/hld-01-system-context.svg) · [Source](src/hld-01-system-context.mmd)

### HLD-02 Broking value chain

The business process the platform supports, from onboarding to renewal.

[![Broking value chain](png/hld-02-broking-value-chain.png)](png/hld-02-broking-value-chain.png)

[SVG](svg/hld-02-broking-value-chain.svg) · [Source](src/hld-02-broking-value-chain.mmd)

### HLD-03 Container architecture (C4 level 2)

One regional cell: edge, ingress, the four ECS run modes, messaging, data, legacy and the group layer.

[![Container architecture](png/hld-03-container-architecture.png)](png/hld-03-container-architecture.png)

[SVG](svg/hld-03-container-architecture.svg) · [Source](src/hld-03-container-architecture.mmd)

### HLD-04 Module context map

The eleven business modules and the integration events that flow between them.

[![Module context map](png/hld-04-module-context-map.png)](png/hld-04-module-context-map.png)

[SVG](svg/hld-04-module-context-map.svg) · [Source](src/hld-04-module-context-map.mmd)

### HLD-05 Multi-country regional cells

How users reach their country's cell, in-country DR, and permitted extracts to group reporting.

[![Multi-country cells](png/hld-05-multi-country-cells.png)](png/hld-05-multi-country-cells.png)

[SVG](svg/hld-05-multi-country-cells.svg) · [Source](src/hld-05-multi-country-cells.mmd)

### HLD-06 AI gateway

How business modules use Bedrock and Textract through one gateway with residency policy, guardrails and human confirmation.

[![AI gateway](png/hld-06-ai-gateway.png)](png/hld-06-ai-gateway.png)

[SVG](svg/hld-06-ai-gateway.svg) · [Source](src/hld-06-ai-gateway.mmd)

### HLD-07 Tech stack by layer

The primary technology choices arranged in 12 layers: seven on the request path (UI to AI) and five supporting layers. Details in [Tech stack by layer](../Tech-Stack-by-Layer.md).

[![Tech stack by layer](png/hld-07-tech-stack-by-layer.png)](png/hld-07-tech-stack-by-layer.png)

[SVG](svg/hld-07-tech-stack-by-layer.svg) · [Source](src/hld-07-tech-stack-by-layer.mmd)

---

## Low-level design

### LLD-01 Clean Architecture inside a module (C4 level 3)

API, application, domain and infrastructure layers, and the public contracts other modules use.

[![Module clean architecture](png/lld-01-module-clean-architecture.png)](png/lld-01-module-clean-architecture.png)

[SVG](svg/lld-01-module-clean-architecture.svg) · [Source](src/lld-01-module-clean-architecture.mmd)

### LLD-02 Request and command pipeline

Every step a request passes through, from the BFF via ASP.NET Core middleware to the transactional unit of work.

[![Request pipeline](png/lld-02-request-pipeline.png)](png/lld-02-request-pipeline.png)

[SVG](svg/lld-02-request-pipeline.svg) · [Source](src/lld-02-request-pipeline.mmd)

### LLD-03 Core entity model

Main business entities and their relationships across modules.

[![Core entity model](png/lld-03-core-entity-model.png)](png/lld-03-core-entity-model.png)

[SVG](svg/lld-03-core-entity-model.svg) · [Source](src/lld-03-core-entity-model.mmd)

### LLD-04 Outbox and event delivery

Transactional outbox, SNS fan-out, SQS queues per consumer, inbox de-duplication and dead-letter queues.

[![Outbox event delivery](png/lld-04-outbox-event-delivery.png)](png/lld-04-outbox-event-delivery.png)

[SVG](svg/lld-04-outbox-event-delivery.svg) · [Source](src/lld-04-outbox-event-delivery.mmd)

### LLD-05 Domain class model

Policy and accounting aggregates, entities and value objects (Money, Percentage, DateRange).

[![Domain class model](png/lld-05-domain-class-model.png)](png/lld-05-domain-class-model.png)

[SVG](svg/lld-05-domain-class-model.svg) · [Source](src/lld-05-domain-class-model.mmd)

### LLD-06 Policy lifecycle state machine

From submission through binding, endorsements, lapse, cancellation, expiry and renewal.

[![Policy lifecycle](png/lld-06-policy-lifecycle.png)](png/lld-06-policy-lifecycle.png)

[SVG](svg/lld-06-policy-lifecycle.svg) · [Source](src/lld-06-policy-lifecycle.mmd)

### LLD-07 Payment state machine

Incoming collections and outgoing payouts, with maker-checker, sanctions screening and reconciliation.

[![Payment state machine](png/lld-07-payment-state-machine.png)](png/lld-07-payment-state-machine.png)

[SVG](svg/lld-07-payment-state-machine.svg) · [Source](src/lld-07-payment-state-machine.mmd)

### LLD-08 Claim lifecycle state machine

Notification, insurer liaison, survey, assessment, negotiation, settlement and reopening.

[![Claim lifecycle](png/lld-08-claim-lifecycle.png)](png/lld-08-claim-lifecycle.png)

[SVG](svg/lld-08-claim-lifecycle.svg) · [Source](src/lld-08-claim-lifecycle.mmd)

### LLD-09 Ledger and billing schema

Physical tables for debit notes, receipts, allocations, remittances, the double-entry journal and the outbox.

[![Ledger and billing schema](png/lld-09-ledger-and-billing-schema.png)](png/lld-09-ledger-and-billing-schema.png)

[SVG](svg/lld-09-ledger-and-billing-schema.svg) · [Source](src/lld-09-ledger-and-billing-schema.mmd)

---

## Data

### DATA-01 Data lifecycle

From creation through archive and retention to anonymisation and deletion.

[![Data lifecycle](png/data-01-data-lifecycle.png)](png/data-01-data-lifecycle.png)

[SVG](svg/data-01-data-lifecycle.svg) · [Source](src/data-01-data-lifecycle.mmd)

---

## Business flows

### FLOW-01 Quote to bind to policy issue

[![Quote to bind](png/flow-01-quote-to-bind.png)](png/flow-01-quote-to-bind.png)

[SVG](svg/flow-01-quote-to-bind.svg) · [Source](src/flow-01-quote-to-bind.mmd)

### FLOW-02 Endorsement with approval

[![Endorsement approval](png/flow-02-endorsement-approval.png)](png/flow-02-endorsement-approval.png)

[SVG](svg/flow-02-endorsement-approval.svg) · [Source](src/flow-02-endorsement-approval.mmd)

### FLOW-03 Premium receipt to insurer remittance

[![Receipt to remittance](png/flow-03-receipt-to-remittance.png)](png/flow-03-receipt-to-remittance.png)

[SVG](svg/flow-03-receipt-to-remittance.svg) · [Source](src/flow-03-receipt-to-remittance.mmd)

### FLOW-04 Renewal cycle

[![Renewal cycle](png/flow-04-renewal-cycle.png)](png/flow-04-renewal-cycle.png)

[SVG](svg/flow-04-renewal-cycle.svg) · [Source](src/flow-04-renewal-cycle.mmd)

### FLOW-05 Insurer statement file import and brokerage reconciliation

[![Insurer file import](png/flow-05-insurer-file-import.png)](png/flow-05-insurer-file-import.png)

[SVG](svg/flow-05-insurer-file-import.svg) · [Source](src/flow-05-insurer-file-import.mmd)

---

## Infrastructure

### INFRA-01 AWS account structure

Organizations and Control Tower: security, infrastructure and workload accounts per cell.

[![AWS account structure](png/infra-01-aws-account-structure.png)](png/infra-01-aws-account-structure.png)

[SVG](svg/infra-01-aws-account-structure.svg) · [Source](src/infra-01-aws-account-structure.mmd)

### INFRA-02 Cell network topology

Public, private and isolated subnets, VPC endpoints, egress firewall and office connectivity.

[![Cell network topology](png/infra-02-cell-network-topology.png)](png/infra-02-cell-network-topology.png)

[SVG](svg/infra-02-cell-network-topology.svg) · [Source](src/infra-02-cell-network-topology.mmd)

### INFRA-03 Multi-AZ deployment of a cell

Tasks spread across three Availability Zones, Aurora writer and readers, cache replication and the in-country DR region.

[![Multi-AZ deployment](png/infra-03-cell-multi-az-deployment.png)](png/infra-03-cell-multi-az-deployment.png)

[SVG](svg/infra-03-cell-multi-az-deployment.svg) · [Source](src/infra-03-cell-multi-az-deployment.mmd)

---

## Security

### SEC-01 BFF authentication flow

OIDC with PKCE through Cognito and the country identity provider, with tokens kept server-side.

[![BFF authentication](png/sec-01-bff-authentication.png)](png/sec-01-bff-authentication.png)

[SVG](svg/sec-01-bff-authentication.svg) · [Source](src/sec-01-bff-authentication.mmd)

### SEC-02 Authorization model

RBAC, ABAC, maker-checker, row-level security and query filters.

[![Authorization model](png/sec-02-authorization-model.png)](png/sec-02-authorization-model.png)

[SVG](svg/sec-02-authorization-model.svg) · [Source](src/sec-02-authorization-model.mmd)

---

## Operations

### OPS-01 Observability pipeline

[![Observability](png/ops-01-observability.png)](png/ops-01-observability.png)

[SVG](svg/ops-01-observability.svg) · [Source](src/ops-01-observability.mmd)

### OPS-02 CI/CD pipeline

[![CI/CD pipeline](png/ops-02-cicd-pipeline.png)](png/ops-02-cicd-pipeline.png)

[SVG](svg/ops-02-cicd-pipeline.svg) · [Source](src/ops-02-cicd-pipeline.mmd)

### OPS-03 Disaster recovery failover

Runbook steps to fail a cell over to its in-country DR region.

[![DR failover](png/ops-03-disaster-recovery-failover.png)](png/ops-03-disaster-recovery-failover.png)

[SVG](svg/ops-03-disaster-recovery-failover.svg) · [Source](src/ops-03-disaster-recovery-failover.mmd)

---

## Migration

### MIG-01 Strangler Fig cutover by country

[![Strangler cutover](png/mig-01-strangler-country-cutover.png)](png/mig-01-strangler-country-cutover.png)

[SVG](svg/mig-01-strangler-country-cutover.svg) · [Source](src/mig-01-strangler-country-cutover.mmd)

### MIG-02 Indicative roadmap

[![Roadmap](png/mig-02-roadmap.png)](png/mig-02-roadmap.png)

[SVG](svg/mig-02-roadmap.svg) · [Source](src/mig-02-roadmap.mmd)

---

## Regenerating the images

Edit a file in `src/`, then run from this folder (needs Node.js; mermaid-cli is fetched by `npx`):

```bash
bash render.sh
```

To use an existing Chrome instead of letting Puppeteer download one, create a JSON file containing `{"executablePath": "<path to chrome>"}` and run `PUPPETEER_CONFIG=<that file> bash render.sh`. Rendering settings (theme, fonts, spacing) are in `mermaid-config.json`.
