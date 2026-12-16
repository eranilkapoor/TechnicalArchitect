# 01. The Architect Role and Mindset

**Goal of this chapter:** understand what architects actually do, how the roles differ, and which habits separate an architect from a strong senior developer.

**Time:** 6 to 8 hours.

---

## 1. What architecture is

Architecture is **the set of decisions that are expensive to change later**: the structure of a system, how its parts communicate, where data lives, which platforms it runs on, and which qualities (security, scalability, availability, cost) it must have.

Two useful definitions:

- *"Architecture is about the important stuff. Whatever that is."* (Ralph Johnson, quoted by Martin Fowler). The architect's first job is deciding what is important.
- *"Everything in software architecture is a trade-off."* (Richards and Ford, the first law of software architecture). If you think you found a choice with no downside, you have not found the downside yet.

What architecture is **not**: drawing boxes once at the start, choosing the newest framework, or writing every line of code yourself.

---

## 2. Types of architect

### 2.1 Software / Application Architect

- **Scope:** one application or product.
- **Owns:** internal structure (layers, modules), framework choices, coding standards, the application's non-functional design.
- **Works with:** the development team daily, often writes code.

### 2.2 Technical Architect

- **Scope:** one or more systems, with depth in a technology area (for example .NET on Azure, Java on AWS, data platforms).
- **Owns:** how the solution is built and run: frameworks, infrastructure, environments, performance, security controls, technical standards.
- **Works with:** development leads, DevOps, security, operations.

### 2.3 Solution Architect

- **Scope:** a business problem that usually spans several systems, vendors and teams.
- **Owns:** the end-to-end solution: which systems are involved, what is built or bought, integrations, data flows, non-functional requirements, cost, risk and the roadmap to deliver it.
- **Works with:** business stakeholders, product owners, enterprise architects, vendors, project managers and delivery teams.
- **Key difference from a technical architect:** breadth over depth, and accountability for fit to the business need, budget and timeline, not only technical quality.

### 2.4 Enterprise Architect

- **Scope:** the organisation's whole portfolio of capabilities, applications, data and technology.
- **Owns:** target state, standards, principles, capability maps, technology lifecycle (what to invest in, maintain, retire), governance.
- **Frameworks:** TOGAF, Zachman, ArchiMate notation.

### 2.5 Specialist architects

| Specialist | Focus |
| --- | --- |
| Cloud architect | Landing zones, networking, platform services, cost |
| Data architect | Data models, platforms, governance, analytics, data quality |
| Security architect | Identity, threat modelling, controls, compliance |
| Integration architect | APIs, messaging, iPaaS, B2B exchange |
| Infrastructure / platform architect | Compute, networks, Kubernetes, internal developer platforms |
| AI / ML architect | LLM applications, ML platforms, model governance |

### 2.6 How the roles overlap

```mermaid
flowchart LR
    EA["Enterprise Architect<br/>portfolio, strategy, standards"]
    SA["Solution Architect<br/>business problem across systems"]
    TA["Technical Architect<br/>how it is built and run"]
    AA["Application Architect<br/>inside one application"]
    DEV["Development teams"]
    EA -->|"principles, target state"| SA
    SA -->|"solution design, NFRs"| TA
    TA -->|"technical standards"| AA
    AA -->|"structure, reviews"| DEV
    DEV -->|"feedback, reality"| AA & TA & SA
```

In smaller companies one person does several of these jobs. Job titles vary widely; read the responsibilities, not the title.

---

## 3. What an architect does day to day

| Activity | Share of time (typical solution architect) | Examples |
| --- | --- | --- |
| Understanding the problem | 15 to 20% | Workshops, requirement analysis, reading contracts and regulations |
| Designing and deciding | 20 to 25% | Options analysis, diagrams, ADRs, proof-of-concepts |
| Communicating | 25 to 30% | Design reviews, stakeholder updates, presentations, documents |
| Guiding delivery | 15 to 20% | Answering team questions, code and design reviews, unblocking |
| Governance and risk | 5 to 10% | Architecture boards, compliance reviews, risk registers |
| Learning and research | 5 to 10% | Evaluating new technology, reading, spikes |

### Deliverables you will produce

- Context and solution diagrams (C4, see [chapter 14](14-Documentation-and-Communication.md))
- Architecture Decision Records
- Solution design documents
- Non-functional requirements with measurable targets
- Options analyses and technology evaluations
- Integration specifications (API contracts, event schemas)
- Cost estimates and business cases
- Roadmaps and transition architectures
- Risk registers and threat models

---

## 4. The architect mindset

### 4.1 Think in trade-offs, not best practices

Every choice gains something and loses something. Write both down.

| Choice | Gains | Costs |
| --- | --- | --- |
| Microservices | Independent deployment and scaling, team autonomy | Distributed complexity, network failures, data consistency, ops cost |
| Caching | Lower latency, lower database load | Stale data, invalidation complexity, memory cost |
| Managed cloud service | Less operational work, faster delivery | Less control, vendor lock-in, possible higher unit cost |
| Strong consistency | Simpler reasoning, correct reads | Higher latency, lower availability during partitions |

### 4.2 Start from the problem, not the technology

Ask in this order:

1. **Why** are we doing this? (business goal, measurable outcome)
2. **Who** uses it and **what** must it do? (actors, functional scope)
3. **How well** must it work? (quality attributes: users, latency, availability, security, cost)
4. **What constrains** us? (budget, deadline, skills, regulations, existing systems)
5. Only now: **how** do we build it?

### 4.3 Decide at the last responsible moment

Do not make irreversible decisions before you need to. Keep options open with interfaces, modular boundaries and proofs of concept. But do not delay so long that the team builds on guesses.

Amazon's framing is useful: **one-way doors** (hard to reverse: choice of database for core data, public API contracts, cloud provider) deserve slow, careful decisions; **two-way doors** (a library, an internal module structure) should be decided quickly by the team.

### 4.4 Optimise for change

Requirements, teams and technology will change during the system's life. Good architecture makes the likely changes cheap: clear boundaries, loose coupling, automated tests, infrastructure as code, documented decisions.

### 4.5 Be pragmatic

- The simplest design that meets the requirements wins.
- Use boring, proven technology for the core; experiment at the edges.
- Fit the solution to the team that has to build and run it.

### 4.6 Stay technical

Architects who stop coding lose credibility and judgement. Keep your hands in: write proofs of concept, review pull requests, pair with developers, run the system locally.

### 4.7 Influence without authority

You rarely manage the people who build your design. You lead by:

- explaining the *why* behind decisions,
- involving the team early so the design is partly theirs,
- being right often and admitting when you are wrong,
- making the right path the easy path (templates, platforms, examples).

---

## 5. Moving from developer to architect

| Developer habit | Architect habit |
| --- | --- |
| "Which framework is best?" | "Which option fits our constraints, and what do we give up?" |
| Solves the ticket in front of them | Asks how this change affects the whole system over years |
| Optimises code | Optimises the system: people, process, cost, risk |
| Detailed knowledge of one stack | Working knowledge of many stacks, deep in one or two |
| Communicates with other developers | Communicates with executives, business users, vendors, auditors |
| Measures success by working code | Measures success by business outcomes and quality attributes in production |

### Steps to make the move

1. **Volunteer for cross-team work:** integrations, shared libraries, platform improvements.
2. **Write down decisions** on your current project as ADRs, even if nobody asked.
3. **Own non-functional requirements:** performance tests, security reviews, on-call improvements.
4. **Lead design discussions** and draw the diagrams.
5. **Learn the business:** how your company makes money, who the customers are, which regulations apply.
6. **Find a mentor** who is already an architect, and ask to shadow design reviews.
7. **Build a portfolio:** designs, ADRs, case studies (like the ones in this repo).

---

## 6. Common mistakes of new architects

| Mistake | Why it hurts | Instead |
| --- | --- | --- |
| Résumé-driven design | Adds complexity the team cannot run | Choose what fits requirements and skills |
| Ivory-tower architecture | Designs ignored or impossible to build | Stay close to teams, validate with code |
| Big design up front | Wrong guesses become expensive | Design the hard-to-change parts first, evolve the rest |
| No design at all | Accidental architecture, rework | Make key decisions explicit and early |
| Ignoring non-functional requirements | System fails under load or audit | Capture measurable NFRs from day one |
| Not documenting decisions | Same debates repeat, context lost | Use ADRs |
| Poor communication with business | Solution solves the wrong problem | Speak in outcomes, cost and risk |
| Copying big tech | Netflix-scale solutions for a 50-user app | Design for your actual scale |

---

## 7. Exercises

1. List the last five significant technical decisions on your current project. For each, write the options considered, the choice and one downside. Which were one-way doors?
2. Draw your current system as a context diagram: the system as one box, its users and the external systems it talks to.
3. Interview a product owner or business stakeholder for 30 minutes. Write one page: business goal, key users, top three quality attributes, biggest constraint.
4. Write a short job description for "Solution Architect" in your company. Compare it with two public job adverts. What skills are you missing?

## 8. Self-check questions

1. What is the difference between a technical architect and a solution architect?
2. Why is "it depends" a valid architect answer, and what must always follow it?
3. Give two examples of one-way-door decisions and two of two-way-door decisions.
4. Name four deliverables a solution architect produces.
5. How does an architect influence teams they do not manage?

## 9. Further reading

- *Fundamentals of Software Architecture* (Mark Richards, Neal Ford), chapters 1 to 2
- *The Software Architect Elevator* (Gregor Hohpe)
- *97 Things Every Software Architect Should Know* (Richard Monson-Haefel, editor)
- *Staff Engineer* (Will Larson), on technical leadership without management
