# 15. Leadership, Strategy and Business

**Goal of this chapter:** connect architecture to business value: build business cases, estimate costs, evaluate vendors, decide build versus buy, run architecture governance, shape teams and set technology strategy.

**Time:** 12 to 14 hours.

---

## 1. Understanding the business

A solution architect who does not understand the business designs the wrong thing well. Learn:

| Topic | Questions |
| --- | --- |
| Business model | How does the company make money? Who pays? What are the margins? |
| Strategy | Where is the company trying to go in 3 years? (growth, efficiency, new markets, compliance) |
| Customers | Who are they? What do they value? What frustrates them? |
| Operating model | Which departments, processes and systems deliver value? |
| Regulation | Which laws and regulators constrain the business? |
| Competitors | What do they do better or worse? |
| Metrics | Which KPIs does the leadership watch? (revenue, churn, cost-to-serve, NPS) |

### 1.1 Business capability mapping

A **capability map** lists what the business does (not how), in a hierarchy: for an insurer, "Customer management → Onboarding, KYC, Servicing", "Policy management → Quoting, Binding, Endorsements, Renewals", "Finance → Billing, Collections, Reconciliation".

Uses: map applications to capabilities, find duplicates and gaps, assess capability maturity, prioritise investment, and align bounded contexts ([chapter 04](04-Domain-Driven-Design.md)) to business areas.

### 1.2 Value streams

A **value stream** is the end-to-end set of activities that deliver value to a customer ("quote to cash", "claim to settlement"). Map them to find delays, hand-offs and system breaks; architecture improvements should shorten them.

---

## 2. Business cases and financials

### 2.1 Structure of a business case

1. Problem or opportunity (with data)
2. Options considered (including do nothing)
3. Benefits (quantified: revenue, cost savings, risk reduction, compliance)
4. Costs (one-off and running)
5. Financial analysis (NPV, ROI, payback)
6. Risks and mitigations
7. Timeline and resources
8. Recommendation and decision needed

### 2.2 Financial terms

| Term | Meaning |
| --- | --- |
| **CapEx** | Capital expenditure (hardware, perpetual licences, sometimes capitalised development) |
| **OpEx** | Operating expenditure (cloud bills, subscriptions, support, salaries) |
| **TCO** | Total cost of ownership over a period: licences, infrastructure, people, support, training, migration, exit |
| **ROI** | (Benefit − Cost) / Cost |
| **NPV** | Net present value: future cash flows discounted to today; positive NPV creates value |
| **Payback period** | Time until cumulative benefits exceed costs |
| **IRR** | Discount rate at which NPV is zero |
| **Cost of delay** | Value lost per week the solution is not live |

### 2.3 TCO example (3 years, simplified)

| Cost item | Self-managed on VMs | Managed cloud service |
| --- | --- | --- |
| Infrastructure | 180k | 260k |
| Licences | 90k | 0 |
| Operations staff (0.5 FTE vs 0.1 FTE) | 225k | 45k |
| Patching, upgrades, backups | 60k | 10k |
| Downtime risk (expected cost) | 50k | 15k |
| **Total** | **605k** | **330k** |

The cheaper-looking infrastructure option is often more expensive once people and risk are counted.

### 2.4 Estimation

- Break work into components; estimate ranges (best, likely, worst) and use the **three-point estimate** (best + 4 × likely + worst) / 6.
- Use reference class forecasting: how long did similar projects take?
- Add explicit contingency for unknowns (often 20 to 30% early on).
- Revisit estimates as uncertainty falls (the "cone of uncertainty").

---

## 3. Build, buy, or compose

| Factor | Favours build | Favours buy (COTS/SaaS) |
| --- | --- | --- |
| Strategic value | Core, differentiating capability | Generic capability (HR, accounting, email, CRM basics) |
| Fit | No product fits; unique processes | Standard processes; product fits 80%+ |
| Speed | Time available | Need it quickly |
| Skills | Strong engineering team | Limited engineering capacity |
| Cost | Lower long-term for heavy custom needs | Lower total cost for standard needs |
| Control | Need full control of roadmap and data | Can accept vendor roadmap |
| Risk | Delivery risk | Vendor risk, lock-in, customisation creep |

**Compose** (the common modern answer): buy SaaS for generic capabilities, build the differentiating core, integrate through APIs and events. **Avoid heavy customisation of bought products**; adapt processes to the product where the capability is not differentiating.

---

## 4. Vendor and technology evaluation

### 4.1 Process

1. Define requirements and weighted criteria **before** looking at products.
2. Long-list from analyst reports, peers, communities.
3. Request for information (RFI) to shortlist; request for proposal (RFP) for detailed responses and pricing.
4. Scripted demos using **your** scenarios, not the vendor's.
5. Proof of concept on the riskiest requirements, with your data.
6. Reference calls with similar customers.
7. Commercial and legal review: pricing model, exit terms, data ownership, SLAs, security certifications, sub-processors, residency.
8. Score with the [Technology Evaluation Scorecard](templates/Technology-Evaluation-Scorecard.md) and recommend.

### 4.2 Criteria checklist

Functional fit, non-functional fit (performance, availability, security, compliance), integration (APIs, events, standards), data (export, ownership, residency), total cost, vendor viability (financial health, roadmap, customer base), support and SLAs, skills availability, licence model, lock-in and exit cost, community and ecosystem.

### 4.3 Open-source evaluation

Licence (MIT, Apache 2.0 permissive; GPL/AGPL copyleft; source-available licences such as BSL/SSPL with restrictions), governance (foundation-backed versus single vendor), activity (commits, releases, maintainers), security response, commercial support options. Note that several popular projects changed licences in recent years (for example Terraform, Redis, Elasticsearch, and some .NET libraries); have a plan if it happens.

---

## 5. Architecture governance

Governance should **enable good decisions quickly**, not slow everything down.

| Mechanism | Purpose | Make it lightweight by |
| --- | --- | --- |
| Architecture principles | Consistent decisions | Few, clear, with rationale |
| Standards and guard rails | Approved technologies and patterns | Technology radar with Adopt/Trial/Assess/Hold |
| Architecture review board (ARB) | Review significant designs | Clear thresholds; only high-impact decisions; time-boxed |
| ADRs | Decision transparency | Templates, stored in repos |
| Fitness functions | Automated compliance | Checks in CI |
| Exceptions process | Allow justified deviations | Documented with expiry date |
| Golden paths | Make the right way the easy way | Platform templates |

### 5.1 Technology radar

Popularised by Thoughtworks: classify technologies into **Adopt** (use by default), **Trial** (use on real projects with care), **Assess** (explore), **Hold** (do not start new work). Publish one for your organisation and update it twice a year.

### 5.2 Technology lifecycle management

Track every key technology's version and support dates (runtime LTS, database versions, OS, frameworks). Plan upgrades as routine work; end-of-support software is a security and compliance risk.

---

## 6. Enterprise architecture frameworks (awareness level)

| Framework | What it is | Use |
| --- | --- | --- |
| **TOGAF Standard (10th edition)** | Method (ADM: preliminary, vision, business, information systems, technology, opportunities, migration, implementation governance, change management) plus content framework | Large organisations, enterprise architecture roles, common in job requirements |
| Zachman | Classification grid (what, how, where, who, when, why × perspectives) | Taxonomy of artefacts |
| ArchiMate | Modelling language for enterprise architecture (business, application, technology layers) | Enterprise models and tools |
| BIZBOK | Business architecture body of knowledge (capabilities, value streams) | Business architecture |
| IT4IT, COBIT, ITIL 4 | IT operating model, governance and service management | Operations and governance |

Solution architects need awareness of TOGAF's ADM and vocabulary (baseline/target architecture, gap analysis, transition architectures, building blocks) because enterprise architecture teams use them.

---

## 7. Teams and organisation

### 7.1 Team Topologies

Four team types:

| Team type | Purpose |
| --- | --- |
| **Stream-aligned** | Owns a flow of work for a business area end to end (most teams) |
| **Platform** | Provides self-service internal products that reduce stream-aligned teams' cognitive load |
| **Enabling** | Helps other teams adopt new skills or practices (architecture, security, testing) |
| **Complicated subsystem** | Owns a part needing deep specialist knowledge (pricing engine, video codec) |

Three interaction modes: **collaboration**, **X-as-a-service**, **facilitating**. Align team boundaries with bounded contexts (inverse Conway manoeuvre).

### 7.2 The architect in agile teams

- Architecture runway: build just enough foundation ahead of features.
- Participate in refinement to spot architecturally significant stories early.
- Use spikes for risky unknowns.
- Scaled frameworks (SAFe, LeSS) define roles such as System Architect and Enterprise Architect; know them if your organisation uses them.

---

## 8. Risk management

| Step | Practice |
| --- | --- |
| Identify | Workshops, threat models, pre-mortems ("it's a year from now and the project failed; why?") |
| Assess | Likelihood × impact; risk matrix |
| Respond | Avoid, reduce, transfer, accept |
| Track | Risk register with owners, triggers and dates |
| Review | At each milestone and architecture review |

Typical architecture risks: unproven technology, integration with poorly documented systems, data migration quality, performance at scale, key-person dependency, vendor viability, regulatory approval, security gaps.

---

## 9. Technology strategy

A **technology strategy** connects business goals to technology choices over 2 to 5 years.

1. **Diagnosis:** current state, problems, constraints (technical debt, skills, cost).
2. **Guiding policy:** principles and big choices (cloud-first, platform consolidation, API-first, data as a product).
3. **Coherent actions:** roadmap of initiatives, sequenced by value and dependency.

(Structure from Richard Rumelt's *Good Strategy Bad Strategy*.)

### Roadmaps

Show **outcomes and capabilities over time**, not just projects. Use "now / next / later" for uncertainty. Include transition states: architecture is a journey through intermediate states that each must work in production.

---

## 10. Leadership skills

| Skill | Practice |
| --- | --- |
| Influence | Build relationships before you need them; understand others' goals |
| Mentoring | Pair with developers, review designs, grow future architects |
| Facilitation | Run workshops where the team reaches the decision |
| Negotiation | Find shared interests; prepare your walk-away options |
| Decision-making | Clear criteria, timely decisions, written rationale |
| Stakeholder management | Map stakeholders by influence and interest; plan communication |
| Personal credibility | Deliver, be honest about risks, admit mistakes |

---

## 11. Exercises

1. Draw a level-2 capability map for a business you know. Map its applications to capabilities. Where are duplicates?
2. Write a business case for replacing a legacy system: options, 3-year TCO, NPV at 8% discount rate, risks.
3. Decide build, buy or compose for: payroll, a pricing engine for a retailer, customer support ticketing, a recommendation engine, document e-signature.
4. Run a mock vendor evaluation for a CRM using the scorecard template.
5. Create a technology radar for your team with at least 4 items in each ring.
6. Run a 30-minute pre-mortem on a current project and write a risk register from it.

## 12. Self-check questions

1. Explain TCO and why infrastructure cost alone misleads.
2. When should you build rather than buy?
3. What are the four Team Topologies team types?
4. What makes architecture governance enabling rather than blocking?
5. Name the phases of the TOGAF ADM.
6. What are the three parts of a good strategy (Rumelt)?

## 13. Further reading

- *The Software Architect Elevator* (Gregor Hohpe)
- *Team Topologies* (Skelton, Pais)
- *Good Strategy Bad Strategy* (Richard Rumelt)
- *Wardley Maps* (Simon Wardley, free online), for mapping value chains and evolution
- *The TOGAF Standard, 10th Edition* (The Open Group)
- *Software Estimation: Demystifying the Black Art* (Steve McConnell)
- Thoughtworks Technology Radar
