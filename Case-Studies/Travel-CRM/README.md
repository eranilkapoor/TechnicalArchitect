# Travel Management CRM (multi-tenant SaaS)

A SaaS CRM for travel agencies and DMCs: leads, travellers, itineraries and quotes, supplier bookings, GST invoices and payments, partners, vendors, offers, WhatsApp communication, reports and AI.

## Architecture documents

| Document | What it contains |
| --- | --- |
| [Technical architecture](Technical-Architecture.md) | Context, modules, containers, multi-tenancy, data, flows, integration, security, deployment, operations, AI, roadmap, risks, decisions |
| [Target tech stack](Target-Tech-Stack.md) | Primary and alternate technology per concern, with the reasons and India-specific requirements |
| [Tech stack by layer](Tech-Stack-by-Layer.md) | The same choices arranged in 12 architecture layers |
| [Diagram gallery](diagrams/README.md) | 14 HLD and LLD diagrams as PNG and SVG, with Mermaid sources |

## Product and planning documents

| Document | What it contains |
| --- | --- |
| [Plan.md](Plan.md) | Documents to prepare, PRD and SRS outlines, phase-wise plan, investor deck outline, Razorpay integration, WBS, dashboard layout |
| [openapi.yaml](openapi.yaml) | OpenAPI 3.0 spec for the v1 APIs across phases |
| [schema.sql](schema.sql) | MySQL 8 DDL from MVP to scale (the architecture recommends porting it to PostgreSQL; see section 8.4 of the technical architecture) |
| [Gantt-Chart.jpeg](Gantt-Chart.jpeg) | Delivery Gantt chart |

## API and database pack notes

Generated 2025-08-26.

- Suggested flow:
  1. Import `schema.sql` into MySQL (or the PostgreSQL port).
  2. Load `openapi.yaml` into Swagger UI or Postman for live docs.
  3. Extend per sprint (add fields, tags, paths).

### Phase mapping

- **Phase 1 (MVP):** auth, users, partners, roles, leads, customers, bookings (basic), invoices, payments (manual or initiated), reports (basic)
- **Phase 2 (Core expansion):** vendors, destinations, hotels, activities, itineraries (v1), files, payment gateways, notifications (ops)
- **Phase 3 (Differentiators):** offers and promotions, mobile-friendly endpoints, vendor portal scopes
- **Phase 4 (Scale):** integrations (GDS, accounting, messaging), audit logs, advanced reports, compliance

### Notes

- Security: JWT bearer, role and tenant scoping by `partner_id` (the architecture adds `tenant_id` and row-level security)
- Pagination: `page`, `limit`, plus `sort` and `q` search
- IDs are UUIDs (`CHAR(36)` in MySQL; native `uuid` in PostgreSQL)
- Payments: use webhooks to reconcile statuses
- GST: invoice fields included; adapt to your country's rules as needed
