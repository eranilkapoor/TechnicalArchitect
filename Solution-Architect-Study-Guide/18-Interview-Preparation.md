# 18. Interview Preparation

**Goal of this chapter:** prepare for technical and solution architect interviews: the round types, how to run a design interview, behavioural answers, and a question bank. (Also see this repo's [Interview Questions and Answers](../Interview-Questions-and-Answers.md).)

**Time:** 15 to 20 hours in the month before interviewing.

---

## 1. Typical interview loop

| Round | What they test | How to prepare |
| --- | --- | --- |
| Recruiter / hiring manager screen | Motivation, scope of past roles, communication | Two-minute career story; why architect, why this company |
| System design | Designing a system end to end, trade-offs, depth | Practise the six-step method ([chapter 05](05-System-Design.md)) out loud |
| Architecture deep-dive on your past work | Real decisions, ownership, depth | Prepare 3 projects with diagrams, decisions, results, mistakes |
| Technical depth | Cloud, data, security, integration, chosen stack | Review chapters 06 to 11 |
| Case study / presentation | Solve a business problem, present to a panel | Practise katas and executive summaries |
| Behavioural / leadership | Influence, conflict, stakeholder management, mentoring | STAR stories (section 4) |
| Coding (some companies) | Still able to code | Practise medium problems and code review exercises |

Solution architect roles at consultancies and vendors (AWS, Microsoft, Google, Salesforce, systems integrators) often add a **customer-facing role play**: discovery questions, whiteboarding with a "customer", handling objections.

---

## 2. Running a system design interview

### 2.1 Time plan (45 to 60 minutes)

| Minutes | Step |
| --- | --- |
| 0 to 8 | Clarify requirements and scope; agree on top quality attributes |
| 8 to 13 | Estimate scale |
| 13 to 18 | API and data model sketch |
| 18 to 30 | High-level design; walk through the main flow |
| 30 to 45 | Deep-dive on 2 hard parts (the interviewer often chooses) |
| 45 to 55 | Bottlenecks, failure modes, trade-offs, what you would do next |

### 2.2 What interviewers look for

- **Structured thinking:** you lead the conversation with a clear plan.
- **Requirements first:** you ask good questions instead of jumping to technology.
- **Trade-offs:** you name alternatives and say why you chose one.
- **Depth:** you can go deep on data, consistency, scaling and failure.
- **Pragmatism:** a design that fits the scale, not the most complex one.
- **Communication:** clear diagrams, checking in with the interviewer.

### 2.3 Phrases that help

- "Before designing, I'd like to confirm the scope and the most important quality attributes."
- "Let me estimate the load so we design for the right scale."
- "There are two options here; I'll pick X because of Y, and the cost is Z."
- "The weakest point of this design is..., and here is how I would mitigate it."
- "If traffic grew 10 times, the first thing to break would be..."

### 2.4 Common mistakes

Jumping to microservices and Kafka immediately; no numbers; ignoring failure; drawing everything at the same level of detail; not listening to interviewer hints; never stating trade-offs; running out of time before the deep-dive.

---

## 3. Presenting your own architecture work

Prepare **three projects** with this structure (5 to 10 minutes each):

1. **Context:** business problem, users, scale, constraints.
2. **Your role:** what you personally owned.
3. **Architecture:** a clear diagram you can draw quickly.
4. **Key decisions:** 2 or 3 decisions, the options, the trade-offs.
5. **Results:** measurable outcomes (latency, cost, availability, delivery speed, business KPI).
6. **What you would do differently:** shows judgement and honesty.

Expect probing: "Why not X?", "What happened when Y failed?", "How did you convince the team?"

---

## 4. Behavioural interviews: STAR stories

Use **STAR**: **S**ituation, **T**ask, **A**ction (what *you* did), **R**esult (measurable). Prepare 8 to 10 stories covering:

| Theme | Example prompt |
| --- | --- |
| Influence without authority | "Tell me about a time you convinced a team to adopt a design they opposed." |
| Conflict | "Describe a disagreement with a senior stakeholder and how it was resolved." |
| Failure | "Tell me about an architecture decision that turned out wrong." |
| Ambiguity | "Describe a project where requirements were unclear." |
| Trade-off under pressure | "When did you choose speed over quality, and how did you manage the risk?" |
| Customer focus | "How did you understand what the business really needed?" |
| Mentoring | "How have you grown other engineers?" |
| Incident | "Describe a production incident you led or helped resolve." |
| Cost | "Tell me about a time you reduced cost significantly." |
| Saying no | "When did you push back on a requirement?" |

Many companies map stories to published values (for example Amazon's Leadership Principles); read them for the company you interview with.

---

## 5. Question bank

### 5.1 Fundamentals

1. How do you capture and prioritise non-functional requirements?
2. Explain CAP and PACELC with examples of databases.
3. Monolith, modular monolith or microservices: how do you decide?
4. What is a distributed monolith and how do you avoid it?
5. How do you document architecture decisions?
6. What are fitness functions? Give examples you have used.
7. How do you handle technical debt at the architecture level?

### 5.2 Data and integration

1. How do you keep data consistent across services?
2. Explain the outbox pattern and why it is needed.
3. When would you choose Kafka over a queue such as SQS or Service Bus?
4. How do you version APIs and events without breaking consumers?
5. How do you design idempotent payment APIs?
6. SQL or NoSQL for a product catalog? For an order ledger?
7. How would you migrate a 5 TB Oracle database with minimal downtime?

### 5.3 Cloud and infrastructure

1. Design a highly available web application on AWS/Azure/GCP.
2. What is a landing zone? How would you structure accounts?
3. Compare DR strategies and their costs.
4. How do you reduce cloud cost for a system that is over budget?
5. When is Kubernetes the wrong choice?
6. How do you design for data residency in several countries?

### 5.4 Security

1. Walk through OAuth 2.0 Authorization Code with PKCE.
2. How do you secure service-to-service communication?
3. How do you run a threat model?
4. How do you design multi-tenant data isolation?
5. How do you secure the software supply chain?
6. What does zero trust mean in practice?

### 5.5 Reliability and performance

1. How do you define SLOs for a new service?
2. A service's p99 latency doubled after a release. How do you investigate?
3. Explain circuit breakers, bulkheads and retries with backoff.
4. How do you prepare a system for a 10x traffic event?
5. What do you monitor in a microservices system?

### 5.6 AI

1. Design a RAG system over internal documents with permissions.
2. How do you evaluate an LLM feature before release?
3. How do you protect an AI agent against prompt injection?
4. How do you control the cost of an LLM application?

### 5.7 Leadership and business

1. How do you decide build versus buy?
2. How do you evaluate a vendor?
3. How do you present an architecture to executives?
4. How do you make governance helpful rather than bureaucratic?
5. How do you work with product managers on trade-offs?
6. How do you keep your technical skills current?

### 5.8 Classic design questions

URL shortener, rate limiter, chat system, news feed, notification service, file storage (Dropbox), video streaming, ride hailing, food delivery, hotel booking, ticket booking, payment system, search autocomplete, distributed cache, metrics system, web crawler, collaborative document editing, multi-tenant SaaS, e-commerce checkout, IoT ingestion.

---

## 6. Questions to ask the interviewer

- How are architecture decisions made and documented here?
- What does an architect's typical week look like?
- How much time do architects spend with delivery teams versus stakeholders?
- What is the biggest technical challenge in the next year?
- How is success measured for this role in the first 6 months?
- What is the relationship between architecture and product management?

---

## 7. Final-week checklist

- [ ] Two-minute career story rehearsed
- [ ] Three project deep-dives with diagrams
- [ ] 8 to 10 STAR stories written
- [ ] Six system designs practised out loud with a timer
- [ ] Company research: products, scale, tech blog, values
- [ ] Whiteboard or online tool practised (Excalidraw, Miro, draw.io)
- [ ] Questions for each interviewer prepared

## 8. Further reading

- *System Design Interview*, volumes 1 and 2 (Alex Xu)
- *Hacking the System Design Interview* (Stanley Chiang)
- *The Staff Engineer's Path* (Tanya Reilly)
- Company engineering blogs and architecture talks
