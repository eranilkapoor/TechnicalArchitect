# Architecture Review Checklist

Use before build starts (design review) and before go-live (readiness review). Mark each item ✅ (done), ⚠️ (partial, with action) or ❌ (missing), and record actions with owners.

## 1. Business alignment

- [ ] Business goals and success metrics are stated and measurable
- [ ] Scope (in and out) is agreed with the business owner
- [ ] Stakeholders are identified and have reviewed the design
- [ ] Build/buy decisions are justified
- [ ] Cost estimate and funding are approved

## 2. Requirements

- [ ] Functional scope is clear and prioritised
- [ ] NFRs are measurable (see [NFR checklist](NFR-Checklist.md))
- [ ] Constraints and assumptions are documented
- [ ] Architecturally significant requirements are identified

## 3. Architecture

- [ ] Context and container diagrams exist and are current
- [ ] Architecture style is justified by quality attributes
- [ ] Module/service boundaries follow business capabilities or bounded contexts
- [ ] Key decisions are recorded as ADRs with alternatives
- [ ] The design fits the organisation's principles and standards (or exceptions are approved)
- [ ] Single points of failure are identified and addressed
- [ ] The design is as simple as the requirements allow

## 4. Data

- [ ] Data ownership is clear for every entity
- [ ] Data stores are justified for their access patterns
- [ ] Consistency requirements are understood (strong versus eventual) and designed for
- [ ] Data classification, residency and retention are defined and implemented
- [ ] Migration and reconciliation approach is defined
- [ ] Reporting and analytics needs are covered without querying live write databases

## 5. Integration

- [ ] All interfaces are listed with owner, style, format, volume and SLA
- [ ] APIs are specified (OpenAPI/AsyncAPI) and versioned
- [ ] Idempotency, retries and error handling are designed
- [ ] Events are published reliably (outbox) and consumed idempotently
- [ ] External dependencies have timeouts, circuit breakers and fallbacks

## 6. Security

- [ ] Threat model completed and mitigations tracked
- [ ] Authentication uses the corporate standard (SSO, MFA)
- [ ] Authorisation is enforced server-side, per object
- [ ] Data encrypted in transit and at rest; keys managed
- [ ] Secrets are in a secrets manager; no credentials in code or config
- [ ] Network exposure is minimal; admin access is controlled
- [ ] Supply chain controls in CI (SAST, SCA, secrets scan, image scan, SBOM)
- [ ] Compliance requirements mapped to controls and evidence

## 7. Reliability and operations

- [ ] SLOs are defined for key user journeys
- [ ] Multi-AZ (or equivalent) for production
- [ ] Backup and DR strategy meets RTO/RPO, and has been tested
- [ ] Monitoring, logging, tracing and alerting are in place; alerts have runbooks
- [ ] Capacity plan and load test results meet targets
- [ ] Support model and on-call are agreed
- [ ] Runbooks exist for common operational tasks and incidents

## 8. Delivery

- [ ] CI/CD pipeline automates build, test, security checks and deployment
- [ ] Infrastructure is defined as code
- [ ] Release strategy allows rollback (blue/green, canary, feature flags)
- [ ] Database changes are backward compatible (expand and contract)
- [ ] Test strategy covers unit, integration, contract, E2E and non-functional tests
- [ ] Environments and test data are available

## 9. Cost and sustainability

- [ ] Run-cost estimate exists and fits budget
- [ ] Cost allocation tags are applied
- [ ] Right-sizing, autoscaling and non-production shutdown are planned
- [ ] Unit cost metric is defined (cost per order, per user)

## 10. Risks and debt

- [ ] Risks are recorded with owners and mitigations
- [ ] Known technical debt is recorded with a plan
- [ ] Open questions have owners and dates

## Review outcome

| Outcome | Approved / Approved with conditions / Not approved |
| --- | --- |
| Conditions and actions | <action, owner, due date> |
| Reviewers | <names, date> |
