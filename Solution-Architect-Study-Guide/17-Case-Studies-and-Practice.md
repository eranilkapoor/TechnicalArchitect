# 17. Case Studies and Practice

**Goal of this chapter:** practise the architect's job with realistic problems (architecture katas), using a repeatable method, and build a portfolio of designs.

**Time:** continuous. Aim for one kata every two weeks from month 3 onwards.

---

## 1. The kata method

Architecture katas (Ted Neward) are short, realistic design exercises. Do them alone in 2 to 4 hours, or in a group with a time box and peer review.

### 1.1 Steps

1. **Read the brief.** Note users, requirements, constraints.
2. **List assumptions and questions.** Write what you would ask the client; make reasonable assumptions and record them.
3. **Identify architecture characteristics.** Pick the top 3 to 7 quality attributes, with measurable targets.
4. **Estimate** load, data, growth.
5. **Find components / bounded contexts.** Event storming on paper.
6. **Choose an architecture style** and justify it (ADR).
7. **Draw C4 context and container diagrams.**
8. **Walk through 2 or 3 key scenarios** (sequence diagrams), including one failure scenario.
9. **Cover cross-cutting concerns:** security, data, integration, observability, deployment, cost.
10. **List risks and trade-offs.**
11. **Present in 10 minutes** to a colleague, or record yourself. Take questions.

### 1.2 Deliverables for your portfolio

- One-page summary (problem, drivers, solution, key decisions)
- C4 diagrams (context, container, plus one dynamic diagram)
- 3 to 5 ADRs
- NFR table with targets
- Risk list
- Cost estimate (order of magnitude)

---

## 2. Katas

Each kata lists the brief and the **hard parts** you must address. Try them before reading the hints.

### Kata 1: Online exam platform

**Brief:** A national education board runs exams online for 800,000 students at the same time, twice a year. Students answer 100 questions in 3 hours. Answers must never be lost. Cheating must be minimised. Results within 48 hours.

**Hard parts:** massive simultaneous spike, never losing answers (offline-tolerant client, frequent autosave), fair start time across the country, proctoring and integrity, accessibility, results processing, cost for a system idle most of the year.

<details><summary>Hints</summary>

Pre-scale and load-test; static content via CDN; queue-based answer submission with client-side local storage and idempotent saves; partition by exam centre or student ID; time from server; serverless or containers scaled in advance and scaled to zero after; read-heavy question delivery with encrypted question packs released at start time; post-exam batch scoring; DR tested before each exam window.

</details>

### Kata 2: Multi-tenant B2B invoicing SaaS

**Brief:** A startup sells invoicing software to 5,000 small businesses today, aiming for 100,000 in 3 years, plus a few large enterprise customers who demand isolated data. E-invoicing rules differ per country.

**Hard parts:** tenancy model (pool plus silo), country-specific rules (plug-ins or rules engine), integrations with accounting systems and e-invoicing networks (Peppol), billing and metering, noisy neighbours, data residency for enterprise customers.

### Kata 3: Food delivery marketplace

**Brief:** Connect customers, restaurants and riders in 20 cities. Peak 50,000 orders per hour at dinner time. Real-time rider tracking. Restaurants use tablets on unreliable Wi-Fi.

**Hard parts:** dispatch and matching (geospatial), location updates at high frequency, order state machine, payments and payouts, surge handling, offline-tolerant restaurant app, ETA prediction.

### Kata 4: Hospital patient records modernization

**Brief:** A hospital group with 12 hospitals runs a 20-year-old on-premises patient records system. They want cloud, mobile access for doctors, and integration with national health exchange via HL7 FHIR. Downtime is life-critical.

**Hard parts:** regulatory compliance and privacy, extremely high availability, hybrid connectivity to medical devices, incremental migration (Strangler Fig), consent management, audit of every record access, DR.

### Kata 5: Global payments ledger

**Brief:** A fintech processes card and wallet payments in 15 countries, 3,000 transactions per second at peak, must reconcile daily with banks and card schemes, and is regulated in each market.

**Hard parts:** double-entry ledger at scale, idempotency, exactly-once effects, multi-currency and FX, strong consistency for balances, regional data residency, PCI DSS scope reduction, reconciliation, audit.

### Kata 6: IoT fleet telemetry

**Brief:** 1 million trucks send location and engine data every 10 seconds. Fleet managers need live maps, alerts for faults, and monthly analytics.

**Hard parts:** ingestion at about 100,000 messages per second, device identity and security, hot/warm/cold data tiers, stream processing for alerts, time-series storage, cost.

### Kata 7: Enterprise AI knowledge assistant

**Brief:** A consulting firm with 40,000 staff wants an assistant that answers questions from proposals, project documents and policies, respecting client confidentiality walls.

**Hard parts:** document-level permissions in retrieval, ingestion from SharePoint and other sources, evaluation, prompt injection from documents, cost per query, data residency in 3 regions, adoption and trust.

### Kata 8: Airline check-in and boarding

**Brief:** Check-in via web, mobile, kiosks and counters; boarding at 200 airports; must work during network outages at airports; integrate with departure control systems and government passenger data (APIs, PNR).

**Hard parts:** offline operation at the airport edge, synchronisation, peak events (weather disruptions), integration with legacy airline systems, security screening data, very high availability.

### Kata 9: Retail omnichannel inventory

**Brief:** A retailer with 800 stores and an online shop wants one accurate view of stock to offer click-and-collect and ship-from-store.

**Hard parts:** inventory accuracy versus availability (reservations, safety stock), event-driven updates from point-of-sale systems, eventual consistency across channels, order routing, peak season.

### Kata 10: Government benefits portal

**Brief:** Citizens apply for benefits online; caseworkers review; payments are made monthly. Must integrate with national identity, tax and banking systems, and support accessibility and several languages.

**Hard parts:** identity proofing, workflow with human tasks, rules that change with legislation (effective-dated rules engine), audit, fraud detection, accessibility, procurement constraints.

---

## 3. Worked case studies in this repo

| Case study | What to study |
| --- | --- |
| [Insurance broking platform (APAC)](../Case-Studies/Insurance-Broking-Platform/Technical-Architecture.md) | A complete enterprise architecture: modular monolith, regional cells for data residency, ledger design, security, DR, migration roadmap, with [33 diagrams](../Case-Studies/Insurance-Broking-Platform/diagrams/README.md), a [target tech stack](../Case-Studies/Insurance-Broking-Platform/Target-Tech-Stack.md) and the [tech stack by layer](../Case-Studies/Insurance-Broking-Platform/Tech-Stack-by-Layer.md) |
| [Travel CRM](../Case-Studies/Travel-CRM/Technical-Architecture.md) | Multi-tenant SaaS: tenant isolation with row-level security, supplier gateway, booking saga with compensation, with [14 diagrams](../Case-Studies/Travel-CRM/diagrams/README.md), a business plan, OpenAPI spec and SQL schema |
| [E-commerce ERP and CRM](../Case-Studies/E-commerce-ERP-CRM/Technical-Architecture.md) | Multi-vendor marketplace with ERP and CRM: order split by seller, atomic stock reservation, split settlement with TCS/TDS, peak-sale design, with [15 diagrams](../Case-Studies/E-commerce-ERP-CRM/diagrams/README.md) |
| [Stock broking platform](../Case-Studies/Stock-Broking-Platform/Technical-Architecture.md) | Hybrid data centre and cloud design: in-memory OMS/RMS, exchange gateways, market data fan-out to millions of clients, SEBI compliance, with [14 diagrams](../Case-Studies/Stock-Broking-Platform/diagrams/README.md) |

**How to study a case study:** read only the requirements first, design your own solution, then compare. List three things the case study does better and one thing you would change.

---

## 4. Reading real architectures

Study public architecture write-ups and ask: what were the drivers, what style, what trade-offs, what went wrong?

- Engineering blogs: Netflix, Uber, Airbnb, Stripe, Shopify, Discord, Slack, LinkedIn, Spotify, Pinterest, Dropbox, Cloudflare, Monzo, Grab, Atlassian, Booking.com.
- AWS Architecture Blog and "This is My Architecture" videos; Azure Architecture Center reference architectures; Google Cloud Architecture Center.
- InfoQ architecture talks (QCon), "The Architecture of Open Source Applications" (aosabook.org).
- Post-incident reviews published by cloud providers and companies: they teach failure modes better than any book.

---

## 5. Building your portfolio

1. Keep a private or public repository of your katas, ADRs and diagrams.
2. Convert real work projects into anonymised case studies (as this repo does).
3. Write short articles explaining a decision or pattern.
4. Present at internal tech talks or meetups.
5. Contribute to architecture discussions in open-source projects.

---

## 6. Self-check

- Have you completed at least six katas with full deliverables?
- Has someone else reviewed and challenged at least three of them?
- Can you present any of them in 10 minutes without notes?
