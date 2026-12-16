# Non-Functional Requirements Checklist

Use this checklist in discovery workshops. For each item, write a **measurable** requirement or mark it "not applicable" with a reason. Prioritise with the business: not every attribute can be at the highest level.

| Attribute | Questions to ask | Example measurable requirement | Requirement for this solution |
| --- | --- | --- | --- |
| **Users and load** | How many users (total, concurrent, peak)? Growth over 3 years? Seasonal peaks? | 2,000 concurrent users at month-end, growing 30% a year | |
| **Performance** | Acceptable response times for key operations? Batch windows? | Search p95 < 500 ms; nightly batch < 2 hours | |
| **Throughput** | Transactions per second or per hour at peak? | 300 orders/s at peak | |
| **Availability** | Hours of operation? Acceptable downtime? Planned maintenance windows? | 99.9% monthly, 24×7 | |
| **Resilience** | Which failures must the system survive without user impact? | Survive loss of one AZ with < 1 minute disruption | |
| **Recoverability** | RTO and RPO per data set? | RTO 1 h, RPO 5 min for orders | |
| **Scalability** | Scale up/down automatically? Scale per component? | Scale to 3× load within 10 minutes | |
| **Security: authentication** | Who logs in, how? MFA? SSO? | SSO via corporate IdP with MFA for all staff | |
| **Security: authorisation** | Roles, data-level restrictions, segregation of duties? | Users see only their branch's customers; maker-checker on payments | |
| **Security: data protection** | Data classification? Encryption? Masking? | Restricted data encrypted at field level; masked in UI by default | |
| **Security: standards** | Which standard applies (ASVS level, PCI DSS, ISO 27001)? | OWASP ASVS 5.0 Level 2 | |
| **Privacy** | Personal data processed? Consent? Data subject rights? | Erasure requests completed within 30 days | |
| **Compliance** | Which laws, regulators, audits? | Meets GDPR, SOC 2 Type II controls | |
| **Data residency** | Where must data be stored and processed? | EU customer data stays in EU regions | |
| **Data retention** | How long to keep each data class? Archiving? Deletion? | Financial records 7 years; logs 1 year | |
| **Auditability** | What must be audited? Who reads audit logs? | Every change to customer data logged with before/after values | |
| **Observability** | Required monitoring, alerting, dashboards? | Alerts within 5 minutes of SLO burn | |
| **Maintainability** | Expected change rate? Team size? Code standards? | Release weekly; critical domain logic 80% unit-test coverage | |
| **Deployability** | Release frequency? Downtime allowed during release? | Zero-downtime deployments | |
| **Testability** | Test environments? Test data? | Masked production-like data in UAT | |
| **Interoperability** | Standards and protocols to support? | REST/JSON with OpenAPI 3.1; ISO 20022 for payments | |
| **Usability** | User types, devices, task efficiency? | Key data-entry tasks completable by keyboard only | |
| **Accessibility** | Required level? | WCAG 2.2 AA | |
| **Internationalisation** | Languages, currencies, time zones, formats? | English, Japanese, Thai; multi-currency | |
| **Portability** | Must it run on another cloud or on-premises? | Containerised; exit plan documented | |
| **Cost** | Budget for build and run? Cost per transaction target? | Run cost < 25,000 USD/month at expected load | |
| **Capacity / storage** | Data volume now and in 5 years? | 5 TB growing 1 TB/year | |
| **Sustainability** | Carbon or energy targets? | Use low-carbon regions where residency allows | |
| **Supportability** | Support hours, tiers, SLAs with vendors? | 24×7 L1, business-hours L3 | |
| **Licensing** | Licence constraints or preferences? | Prefer open source; no AGPL in distributed software | |
