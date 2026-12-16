# Solution Design Document: <solution name>

| | |
| --- | --- |
| **Version** | 0.1 |
| **Status** | Draft / In review / Approved |
| **Author** | <solution architect> |
| **Reviewers** | <enterprise architecture, security, data, operations, business owner> |
| **Date** | YYYY-MM-DD |

## 1. Executive summary

<Half a page: the problem, the recommended solution, cost, timeline, key risks, decision needed.>

## 2. Business context

- **Business goals and outcomes** (measurable): <...>
- **Stakeholders:** <name, role, interest>
- **Business capabilities affected:** <...>
- **Current pain points:** <...>

## 3. Scope

| In scope | Out of scope |
| --- | --- |
| <...> | <...> |

**Assumptions:** <...>
**Dependencies:** <other projects, vendors, approvals>

## 4. Requirements

### 4.1 Functional requirements (summary)

| ID | Requirement | Priority (MoSCoW) |
| --- | --- | --- |
| FR-01 | <...> | Must |

### 4.2 Non-functional requirements

Use the [NFR checklist](NFR-Checklist.md). Summarise the targets here.

| ID | Attribute | Requirement (measurable) |
| --- | --- | --- |
| NFR-01 | Availability | 99.9% during business hours |

### 4.3 Constraints

<Mandated technology, regulation, budget, deadlines, skills.>

## 5. Current state architecture

<Context diagram of today's systems, integrations and data flows; problems with the current state.>

## 6. Target state architecture

### 6.1 Solution overview

<C4 system context diagram and a short description.>

### 6.2 Container / component view

<C4 container diagram; responsibilities of each container; technology choices.>

### 6.3 Key scenarios

<Sequence diagrams for 2 to 4 important flows, including one failure scenario.>

### 6.4 Architecture decisions

| ADR | Decision | Status |
| --- | --- | --- |
| ADR-0001 (link to your ADR file) | <...> | Accepted |

## 7. Integration design

| Interface | Source → Target | Style (API/event/file) | Protocol / format | Frequency / volume | Error handling | Owner |
| --- | --- | --- | --- | --- | --- | --- |
| INT-01 | <...> | | | | | |

## 8. Data design

- **Data entities and ownership:** <...>
- **Data stores:** <...>
- **Data flows and lineage:** <...>
- **Classification and residency:** <...>
- **Retention and archiving:** <...>
- **Reporting and analytics:** <...>

## 9. Security design

- **Identity and access:** authentication, authorisation model, privileged access
- **Data protection:** encryption in transit and at rest, key management, masking
- **Network security:** segmentation, ingress, egress
- **Threat model summary:** link to [threat model](Threat-Model-Template.md); top threats and mitigations
- **Compliance mapping:** requirement → control → evidence

## 10. Infrastructure and deployment

- **Hosting and environments:** <cloud, regions, accounts, environments>
- **Deployment diagram:** <...>
- **CI/CD and release strategy:** <...>
- **Scalability approach:** <...>

## 11. Operations

- **Monitoring and alerting:** SLIs, SLOs, dashboards, alerts
- **Logging and audit:** <...>
- **Backup and disaster recovery:** RTO, RPO, strategy, test plan
- **Support model:** <teams, hours, escalation>
- **Runbooks:** <links>

## 12. Migration and transition

<Transition states, data migration approach, cutover plan, rollback plan, decommissioning.>

## 13. Cost estimate

| Item | One-off | Annual run |
| --- | --- | --- |
| Infrastructure | | |
| Licences / SaaS | | |
| Build effort | | |
| Operations and support | | |
| **Total** | | |

## 14. Risks, issues and technical debt

| ID | Risk | Likelihood | Impact | Mitigation | Owner |
| --- | --- | --- | --- | --- | --- |
| R-01 | <...> | M | H | <...> | |

## 15. Roadmap and delivery plan

<Phases, milestones, releases.>

## 16. Approvals

| Role | Name | Decision | Date |
| --- | --- | --- | --- |
| Business owner | | | |
| Enterprise architecture | | | |
| Security | | | |
| Operations | | | |

## Appendix

- Glossary
- References
- Open questions
