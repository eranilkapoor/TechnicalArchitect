# 16. Migration and Modernization

**Goal of this chapter:** assess legacy systems, choose modernization strategies, plan incremental migrations with low risk, and move data safely. (See also the [migration techniques deep dive](deep-dives/Migration-Techniques.md) and the [insurance broking case study](../Case-Studies/Insurance-Broking-Platform/Technical-Architecture.md#19-migration-architecture-and-roadmap).)

**Time:** 10 to 12 hours.

---

## 1. Why modernize

| Driver | Examples |
| --- | --- |
| Risk | End-of-support software, security vulnerabilities, key people retiring |
| Cost | Expensive licences (mainframe MIPS, proprietary databases), data centre exit, Citrix |
| Agility | Changes take months; cannot hire for old technology |
| Business | New channels (APIs, mobile), new markets, regulatory changes |
| Scale | Cannot handle growth |

Modernization is **expensive and risky**. Do it for a business reason, measured in business terms.

---

## 2. Assessing the portfolio

### 2.1 Discovery

- Inventory applications: owner, users, business criticality, technology, dependencies, data, costs, support status.
- Map dependencies (application dependency mapping tools: AWS Application Discovery Service / Transform, Azure Migrate, Google Migration Center, Dynatrace, CAST).
- Measure code health (size, complexity, test coverage, duplication: SonarQube, CAST Highlight).
- Interview users and operators about pain points.

### 2.2 Gartner TIME model

| | Low technical quality | High technical quality |
| --- | --- | --- |
| **High business value** | **Migrate / modernize** | **Invest** |
| **Low business value** | **Eliminate** | **Tolerate** |

---

## 3. The 7 Rs of migration

| R | Meaning | Effort | Benefit | Example |
| --- | --- | --- | --- | --- |
| **Retire** | Switch it off | Lowest | Removes cost | Unused reporting tool |
| **Retain** | Keep as is for now | None | – | Recently upgraded or to be replaced later |
| **Rehost** (lift and shift) | Move VMs to cloud unchanged | Low | Data centre exit, quick | Move app servers to EC2/Azure VMs |
| **Relocate** | Move a whole platform (VMware) to cloud | Low | Fast data centre exit | VMware Cloud on AWS, Azure VMware Solution |
| **Replatform** (lift, tinker and shift) | Small changes to use managed services | Medium | Lower ops cost | Move database to RDS, app to containers |
| **Repurchase** | Replace with SaaS | Medium | Stop maintaining it | Custom CRM → Salesforce or Dynamics |
| **Refactor / re-architect** | Rebuild for cloud-native | Highest | Agility, scalability | Monolith → modular, event-driven services |

Most portfolios use several Rs. A common sequence: rehost quickly to exit the data centre, then replatform and refactor the systems that matter most. Rehost, replatform and refactor are compared in detail, with pros, cons and examples, in the [migration techniques deep dive](deep-dives/Migration-Techniques.md).

---

## 4. Incremental modernization patterns

### 4.1 Strangler Fig

Put a routing layer (API gateway, reverse proxy, YARP, NGINX) in front of the legacy system. Build new functionality in the new system and route those requests to it. Over time the legacy system "is strangled" and retired.

```mermaid
flowchart LR
    U["Users and integrations"] --> R["Routing layer<br/>(gateway / proxy)"]
    R -->|"migrated features"| N["New system"]
    R -->|"everything else"| L["Legacy system"]
    N <-->|"sync during transition"| L
```

### 4.2 Other patterns

| Pattern | Use |
| --- | --- |
| **Branch by abstraction** | Introduce an interface inside the code, build the new implementation behind it, switch over, remove the old |
| **Anti-corruption layer** | Translate between legacy and new models so legacy concepts do not leak |
| **Event interception** | Capture legacy changes (via CDC or triggers) and publish events for new services |
| **Parallel run** | Run old and new side by side; compare outputs before switching (critical for calculations) |
| **Feature toggles** | Switch users or segments gradually |
| **Dark launching** | Send real traffic to the new system without using its responses |
| **Change data capture** | Replicate legacy data to the new system continuously |
| **Bubble context** | A small new bounded context with a clean model, protected by an ACL |

### 4.3 Slicing a migration

| Slice by | Pros | Cons |
| --- | --- | --- |
| Feature / module | Value early; small changes | Data shared between old and new |
| User group / tenant / country | Clean data ownership per slice | Need all features for that group first |
| Read before write | Reads are safer to move first | Writes stay in legacy longer |
| Integration surface | Partners switch transparently | Requires routing layer |

**Single-writer rule:** at any time, each piece of data has exactly one system of record. Avoid two systems writing the same data.

---

## 5. Legacy-specific modernization

### 5.1 Desktop and client-server applications

WinForms, WPF, VB6, PowerBuilder, Delphi, Oracle Forms often delivered via Citrix. Options: rebuild as web apps module by module, keep business logic by porting it to modern runtimes, and run both during transition with deep links between them.

### 5.2 Mainframe

| Option | Description |
| --- | --- |
| Retain and expose | Wrap COBOL/CICS transactions as APIs; offload reads to cloud via CDC |
| Replatform / emulate | Run COBOL on cloud (Micro Focus / Rocket, AWS Mainframe Modernization runtimes) |
| Automated refactoring | Convert COBOL to Java or C# with tools (AWS Transform, Blu Age, others) |
| Rewrite | Rebuild selected capabilities; highest risk, highest flexibility |

### 5.3 Database modernization

Proprietary to open source (Oracle/SQL Server → PostgreSQL) using schema conversion tools (AWS DMS Schema Conversion, Ora2Pg, SQLines), moving business logic from stored procedures into application code, CDC-based data migration with reconciliation.

### 5.4 Framework and runtime upgrades

.NET Framework → modern .NET, Java 8 → Java 21/25, AngularJS → Angular or React, Python 2 → 3. Tools: .NET Upgrade Assistant, AWS Transform for .NET, OpenRewrite (Java), framework migration guides. **AI coding agents** now speed up these migrations considerably; keep tests and human review as the safety net.

---

## 6. Data migration in modernization

See [chapter 06 section 9](06-Data-Architecture.md#9-data-migration) for approaches and checklist. Additional points for legacy:

- Expect poor data quality: duplicates, missing values, free-text codes. Budget time for cleansing and business decisions.
- Build **reconciliation reports** the business signs off: counts, financial totals, sample record comparisons.
- Keep legacy read-only (archive) for audit and lookups after cutover, with a retirement date.

---

## 7. Proving correctness: characterization and parity testing

Legacy behaviour is the specification, including its quirks.

1. Capture real inputs and outputs from production (anonymised).
2. Write **characterization tests** that record current behaviour (snapshot/approval testing).
3. Run the same inputs through the new system; compare outputs automatically.
4. Investigate every difference: bug in new, bug in old (decide with the business), or accepted change.
5. Gate releases on parity for migrated modules.

---

## 8. Planning and governance

| Phase | Activities | Outputs |
| --- | --- | --- |
| Assess | Discovery, TIME, 7R per application, business case | Portfolio plan, business case |
| Mobilise | Landing zone, platform, team, migration factory, pilot selection | Foundations, pilot plan |
| Migrate in waves | Group applications by dependency and risk; pilot first with a low-risk, representative system | Waves migrated, lessons learned |
| Optimise | Right-size, refactor, retire legacy | Cost and agility gains |

**Wave planning:** move tightly coupled applications together, start with low risk and high learning value, avoid business peaks, schedule cutovers with business sign-off and rollback plans.

**Cutover checklist:** go/no-go criteria, freeze windows, final data sync, smoke tests, reconciliation, communications, hypercare period with extra support, rollback trigger and procedure.

---

## 9. Common modernization failures

| Failure | Prevention |
| --- | --- |
| Big-bang rewrite that never finishes | Incremental Strangler Fig with production releases every few months |
| Rebuilding the old system's problems in new technology | Redesign around current business needs; question every old feature |
| Underestimated data migration | Start data work on day one; rehearse often |
| Missing hidden business rules | Characterization tests; involve long-time users |
| Two systems writing the same data | Single-writer rule |
| Losing business support mid-way | Deliver visible value early; track business KPIs |
| No legacy retirement | Plan and fund decommissioning; otherwise costs double |

---

## 10. Exercises

1. Classify ten applications you know (or invent a portfolio) using TIME and assign a 7R strategy to each.
2. Plan a Strangler Fig migration of a monolithic e-commerce site: routing layer, first three slices, data synchronisation, retirement criteria.
3. Design a parity testing approach for migrating an insurance premium calculation engine.
4. Write a cutover runbook for migrating a CRM database over a weekend.
5. Build a migration wave plan for 30 applications with dependencies.

## 11. Self-check questions

1. List the 7 Rs with an example of each.
2. How does the Strangler Fig pattern reduce risk?
3. What is the single-writer rule and why does it matter?
4. What are characterization tests?
5. Why is a pilot migration important, and how do you choose it?

## 12. Further reading

- *Monolith to Microservices* (Sam Newman)
- *Working Effectively with Legacy Code* (Michael Feathers)
- *Kill It with Fire* (Marianne Bellotti)
- *Refactoring*, 2nd edition (Martin Fowler)
- AWS Prescriptive Guidance on migration strategies; Azure Cloud Adoption Framework (Migrate); Google Cloud migration guides
- Martin Fowler's articles on Strangler Fig and patterns of legacy displacement
