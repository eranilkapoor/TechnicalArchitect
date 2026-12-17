# Deep Dive: Lift-and-Shift, Re-Platforming and Re-Architecting

> Part of the [Solution Architect Study Guide](../README.md). This deep dive expands three of the **7 Rs** covered in [chapter 16, migration and modernization](../16-Migration-and-Modernization.md#3-the-7-rs-of-migration) (the others are retire, retain, relocate and repurchase).

These are the three most common strategies for moving applications or workloads from on-premises infrastructure to the cloud. Each has its own purpose, effort and benefits, depending on the organisation's goals and resources.

---

## 1. Lift-and-shift (rehosting)

The simplest strategy: move an application and its data to the cloud **without significant changes** to its architecture or code.

### Characteristics

- **Effort:** minimal changes to the application.
- **Speed:** fastest way to migrate.
- **Cost:** low migration cost, but may not use cloud resources efficiently, so running costs can be higher.
- **Use case:** quick cloud adoption with minimal disruption, for example a data centre exit with a deadline.

### Advantages

- Quick and simple migration.
- Minimal upfront cost and effort.
- Suitable for legacy systems where changing code is not feasible.
- Can be heavily automated (AWS Application Migration Service, Azure Migrate, Google Migrate to Virtual Machines).

### Disadvantages

- Little use of cloud-native features (managed services, autoscaling).
- Limited cost savings unless instances are right-sized and commitments bought.
- Performance and operational effort largely unchanged.

### Example

Moving a virtual machine running a legacy application from an on-premises data centre to a cloud VM (EC2, Azure VM, Compute Engine) with minimal changes.

---

## 2. Re-platforming ("lift, tinker and shift")

Move the application to the cloud with **targeted optimisations** to use cloud capabilities, such as managed services or a newer runtime, without changing its core architecture.

### Characteristics

- **Effort:** moderate; replace some on-premises components with managed cloud services.
- **Speed:** slower than lift-and-shift, faster than re-architecting.
- **Cost:** moderate, with clear operational savings.
- **Use case:** balance speed with real cloud benefits.

### Advantages

- Better performance, scalability and availability than lift-and-shift.
- Lower operational effort (patching, backups and failover handled by the provider).
- Easier to manage and maintain in the cloud.
- Can remove licence costs (for example moving from a commercial database to managed PostgreSQL).

### Disadvantages

- More effort and testing than lift-and-shift.
- Does not deliver all cloud-native benefits.

### Examples

- Replacing a self-managed database with a managed service such as Amazon RDS / Aurora, Azure SQL or Cloud SQL, leaving the application largely unchanged.
- Containerising an application and running it on a managed container service (ECS on Fargate, Azure Container Apps, Cloud Run).
- Upgrading from .NET Framework on Windows to modern .NET on Linux containers.

---

## 3. Re-architecting (refactoring / re-engineering)

**Redesign** the application to take full advantage of cloud-native capabilities.

### Characteristics

- **Effort:** significant changes; parts or all of the application are rewritten.
- **Speed:** the slowest strategy.
- **Cost:** high initial investment, with potential long-term savings and agility.
- **Use case:** applications that are strategically important and need scalability, resilience and faster change.

### Advantages

- Full use of cloud-native features: autoscaling, managed services, serverless, event-driven integration.
- Better performance, scalability, resilience and cost efficiency.
- Faster delivery of new features afterwards.
- A modern architecture that is easier to hire for.

### Disadvantages

- Requires substantial time, effort and skills.
- Higher risk and complexity; needs careful incremental delivery.

### Example

Breaking a monolithic application into well-bounded modules or services, deployed on containers, with serverless functions for event processing, managed databases and messaging. Do this incrementally with the **Strangler Fig** pattern ([chapter 16 section 4](../16-Migration-and-Modernization.md#4-incremental-modernization-patterns)), and consider a **modular monolith** before microservices ([chapter 03](../03-Architecture-Styles-and-Patterns.md#23-modular-monolith)).

---

## 4. Comparison

| Aspect | Lift-and-shift | Re-platforming | Re-architecting |
| --- | --- | --- | --- |
| **Effort** | Low | Moderate | High |
| **Time to migrate** | Fast | Medium | Slow |
| **Cost** | Low upfront, higher running | Moderate upfront and running | High upfront, lower running |
| **Cloud benefits** | Minimal | Partial | Full |
| **Risk** | Low | Medium | High |
| **Typical use** | Quick cloud adoption, data centre exit | Balanced optimisation | Long-term modernization of strategic systems |

---

## 5. Choosing the right strategy

The choice depends on:

- **Business goals:** speed versus performance versus cost optimisation.
- **Budget and timeline:** resources available for the migration.
- **Application value and health:** use the Gartner TIME model ([chapter 16 section 2.2](../16-Migration-and-Modernization.md#22-gartner-time-model)): invest in valuable, healthy systems; modernize valuable, unhealthy ones; tolerate or eliminate low-value ones.
- **Application complexity:** legacy monoliths versus modern, modular applications.
- **Future scalability:** the need for growth and cloud-native benefits.
- **Skills:** what the team can build and run.

**A common path:** rehost quickly to exit the data centre, then re-platform the databases and runtimes, then re-architect the few systems that differentiate the business. Many systems never need the last step.

---

## 6. Self-check

1. Which strategy would you choose for: a vendor application you cannot change; a custom app on a self-managed Oracle database; the core pricing engine that limits business growth?
2. Why can lift-and-shift cost more to run than the on-premises setup?
3. What makes re-architecting risky, and how does the Strangler Fig pattern reduce that risk?
