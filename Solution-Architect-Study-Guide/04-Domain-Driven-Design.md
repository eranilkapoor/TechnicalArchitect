# 04. Domain-Driven Design

**Goal of this chapter:** use Domain-Driven Design (DDD) to find service and module boundaries, model complex business rules, and align architecture with the business.

**Time:** 10 to 12 hours.

---

## 1. Why DDD matters to architects

Most architecture failures in business systems are **boundary failures**: modules or services split in the wrong places, so every change touches many of them. DDD gives you a method to find boundaries from the business itself.

DDD has two halves:

- **Strategic design:** subdomains, bounded contexts, context maps. This is where architects spend most effort.
- **Tactical design:** aggregates, entities, value objects, domain events, repositories. This guides the code inside a context.

---

## 2. Strategic design

### 2.1 Domain and subdomains

The **domain** is the business area (insurance broking, e-commerce, logistics). It splits into **subdomains**:

| Subdomain type | Meaning | Strategy | Example in e-commerce |
| --- | --- | --- | --- |
| **Core** | Gives competitive advantage | Build in-house, best people, rich model | Pricing and recommendations |
| **Supporting** | Needed and specific to you, but not a differentiator | Build simply or customise | Returns handling |
| **Generic** | Same for everyone | Buy or use SaaS | Payments, email, identity, accounting |

This classification directly drives **build versus buy** decisions ([chapter 15](15-Leadership-Strategy-and-Business.md)).

### 2.2 Ubiquitous language

A shared vocabulary used by business experts and developers **in conversation, documents and code**. If the business says "bind a policy", the code has `Policy.Bind()`, not `updateStatus(3)`.

The same word can mean different things in different parts of the business. "Customer" in Sales (a lead with contact history) differs from "Customer" in Billing (an account with payment terms). That is a sign of different bounded contexts.

### 2.3 Bounded context

A **bounded context** is a boundary within which a model and its language are consistent. Inside it, every term has one meaning.

- A bounded context is a good candidate for a **module** in a modular monolith or a **service** (or small group of services) in microservices.
- Each context owns its data.
- One team should own a context; a team may own several.

### 2.4 Context mapping

Context maps show how bounded contexts relate. The relationship patterns:

| Pattern | Meaning | When to use |
| --- | --- | --- |
| **Partnership** | Two teams coordinate closely and succeed or fail together | Tightly linked contexts with aligned teams |
| **Shared kernel** | Small shared model both depend on | Very stable shared concepts (Money, Country); keep tiny |
| **Customer–supplier** | Upstream supplies what downstream needs; downstream has a say in priorities | Internal teams with clear dependency |
| **Conformist** | Downstream adopts upstream's model as is | You cannot influence the upstream (big vendor) and its model is acceptable |
| **Anti-corruption layer (ACL)** | Downstream translates upstream's model into its own | Legacy or external systems with poor models |
| **Open host service** | Upstream offers a well-defined protocol for many consumers | Public or widely used APIs |
| **Published language** | Shared, documented exchange format | Industry standards (ACORD in insurance, HL7 FHIR in health, ISO 20022 in payments) |
| **Separate ways** | No integration; duplicate if needed | Integration cost exceeds benefit |

**Example context map (e-commerce):**

```mermaid
flowchart LR
    CAT["Catalog<br/>(core)"]
    ORD["Ordering<br/>(core)"]
    PAY["Payments<br/>(generic, SaaS)"]
    INV["Inventory<br/>(supporting)"]
    SHP["Shipping<br/>(supporting)"]
    CRM["Legacy CRM"]
    CAT -- "Open host service:<br/>product API" --> ORD
    ORD -- "Customer–supplier:<br/>OrderPlaced event" --> INV
    ORD -- "Customer–supplier" --> SHP
    PAY -- "Conformist:<br/>provider's API" --> ORD
    CRM -- "Anti-corruption layer" --> ORD
```

### 2.5 Finding bounded contexts: heuristics

- Different meanings of the same word.
- Different business experts or departments.
- Different rates of change.
- Different consistency needs (what must be updated together in one transaction).
- Natural business process steps with clear hand-offs.
- Different quality attributes (a real-time pricing engine versus monthly reporting).

---

## 3. Event Storming

**Event Storming** (Alberto Brandolini) is a workshop that discovers the domain with business experts and engineers together, using sticky notes on a long wall.

### 3.1 Colour conventions

| Colour | Element | Example |
| --- | --- | --- |
| Orange | Domain event (past tense) | `Policy Bound`, `Payment Received` |
| Blue | Command (intent) | `Bind Policy` |
| Yellow (small) | Actor / user role | Broker, Finance approver |
| Lilac / purple | Policy (business rule: "whenever X, then Y") | "When payment received, allocate to debit note" |
| Pink | External system | Payment gateway, insurer API |
| Green | Read model / information needed | Outstanding premium list |
| Large yellow | Aggregate | Policy, Debit Note |
| Red | Hot spot (question, conflict, problem) | "Who approves refunds above 10k?" |

### 3.2 Workshop flow

1. **Chaotic exploration (big picture):** everyone writes domain events, places them on a timeline.
2. **Enforce the timeline:** order events, remove duplicates, discuss gaps.
3. **Mark hot spots:** questions, disagreements, pain points.
4. **Add commands, actors, external systems, policies.**
5. **Find aggregates:** group commands and events around the thing that enforces rules.
6. **Draw boundaries:** where language or ownership changes, draw bounded contexts.

**Outputs:** candidate bounded contexts, a shared language, a list of integration events between contexts, risks and open questions. Run it remotely with Miro or Mural if needed.

### 3.3 Related techniques

- **Domain Storytelling:** draw user stories as pictographic sequences (actor, work object, activity).
- **Bounded Context Canvas:** a one-page description of each context: purpose, strategic classification, inbound and outbound communication, ubiquitous language, business decisions.
- **Core Domain Chart:** plot contexts by business differentiation and model complexity.

---

## 4. Tactical design

### 4.1 Building blocks

| Block | Meaning | Example |
| --- | --- | --- |
| **Entity** | Has identity that persists over time | Policy (identified by policy ID) |
| **Value object** | Defined only by its values; immutable | Money(1000, "SGD"), Address, DateRange |
| **Aggregate** | Cluster of entities and value objects with one **root**, treated as one unit for changes | Order (root) with OrderLines |
| **Domain event** | Something that happened that domain experts care about | `OrderPlaced` |
| **Domain service** | Domain logic that does not belong to one entity | Premium calculation across risk factors |
| **Repository** | Loads and saves whole aggregates | `IPolicyRepository` |
| **Factory** | Creates complex aggregates in a valid state | `PolicyFactory.FromPlacement(...)` |
| **Application service** | Orchestrates a use case: load aggregate, call method, save, publish | `BindPolicyHandler` |

### 4.2 Aggregate design rules (Vaughn Vernon)

1. **Protect true invariants inside the aggregate boundary.** Rules that must always be true after every change ("order total equals sum of lines") belong inside one aggregate.
2. **Design small aggregates.** Large aggregates cause locking conflicts and slow loads.
3. **Reference other aggregates by identity only** (store `CustomerId`, not the Customer object).
4. **Use eventual consistency between aggregates.** One transaction changes one aggregate; other aggregates react to domain events.

### 4.3 Example: rich versus anaemic model

**Anaemic (logic outside the entity):**

```csharp
order.Status = "Cancelled";
order.RefundAmount = order.Total;   // any code can do this, rules scattered
```

**Rich (rules inside the aggregate):**

```csharp
public sealed class Order
{
    public OrderStatus Status { get; private set; }
    private readonly List<OrderLine> _lines = new();

    public void Cancel(DateTimeOffset now, ICancellationPolicy policy)
    {
        if (Status is OrderStatus.Shipped)
            throw new DomainException("Shipped orders cannot be cancelled; create a return instead.");

        var refund = policy.RefundFor(this, now);   // business rule in one place
        Status = OrderStatus.Cancelled;
        AddEvent(new OrderCancelled(Id, refund));
    }
}
```

Use rich models in **core** subdomains with complex rules. Simple CRUD in **generic** or simple supporting subdomains is fine.

### 4.4 Value objects prevent bugs

```csharp
public readonly record struct Money(decimal Amount, string Currency)
{
    public Money Add(Money other) =>
        other.Currency == Currency
            ? this with { Amount = Amount + other.Amount }
            : throw new InvalidOperationException("Cannot add different currencies.");
}
```

A `Money` type makes "adding SGD to USD" impossible to write by accident, unlike two `decimal` fields.

---

## 5. From DDD to architecture

| DDD concept | Architecture mapping |
| --- | --- |
| Subdomain classification | Build/buy decisions, where to invest senior engineers |
| Bounded context | Module in a modular monolith, or a service / small group of services |
| Context map relationships | Integration style: API, events, ACL, shared kernel |
| Aggregate | Transaction boundary; unit of consistency; often a partition key |
| Domain events | Internal events in a module |
| Integration events | Published, versioned contracts between contexts |
| Ubiquitous language | API resource names, event names, code names |
| Team ownership of contexts | Team topology (stream-aligned teams per context) |

### Sizing services from contexts

- Start with **one module per bounded context**.
- Split a context into several services only if parts have very different scaling, availability or change rates.
- Merge contexts into one service if they always change together and one team owns them.

---

## 6. Common DDD mistakes

| Mistake | Fix |
| --- | --- |
| Doing tactical DDD everywhere (aggregates for simple CRUD) | Apply rich modelling to core domains only |
| Skipping strategic design | Always map contexts first; that is the architectural value |
| One giant "Customer" model shared by all | Separate models per context; share IDs, not objects |
| Aggregates that load half the database | Small aggregates, reference by ID |
| Ubiquitous language only in documents | Use the same names in code, APIs and events |
| Developers modelling without domain experts | Run Event Storming with real business people |

---

## 7. Exercises

1. Run a solo Event Storming on "hotel booking" for 45 minutes. Produce at least 25 domain events, then group them into 4 to 6 bounded contexts.
2. Classify each context as core, supporting or generic. Which would you buy as SaaS?
3. Draw a context map for an online learning platform (courses, enrolment, payments, video delivery, certificates, CRM). Name each relationship pattern.
4. Design the `ShoppingCart` and `Order` aggregates. Which invariants live where? Which consistency is eventual?
5. Fill in a Bounded Context Canvas for one context from exercise 1.

## 8. Self-check questions

1. What is the difference between a subdomain and a bounded context?
2. When should you use an anti-corruption layer?
3. State Vernon's four aggregate design rules.
4. Why should aggregates reference each other by ID?
5. How does subdomain classification influence build versus buy?
6. Name the colours and elements used in Event Storming.

## 9. Further reading

- *Learning Domain-Driven Design* (Vlad Khononov), the best modern introduction
- *Domain-Driven Design* (Eric Evans), the original "blue book"
- *Implementing Domain-Driven Design* and *Domain-Driven Design Distilled* (Vaughn Vernon)
- *Introducing EventStorming* (Alberto Brandolini)
- DDD Crew on GitHub: Bounded Context Canvas, Context Mapping cheat sheets
