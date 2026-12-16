# 09. Security Architecture

**Goal of this chapter:** design systems that are secure by default: threat model them, design identity and access, protect data, secure the software supply chain, and meet compliance requirements.

**Time:** 16 to 18 hours.

---

## 1. Security principles

| Principle | Meaning |
| --- | --- |
| **Defence in depth** | Several independent layers of control; no single control is trusted alone |
| **Least privilege** | Every user, service and process gets only the access it needs, for only as long as needed |
| **Zero trust** | Never trust based on network location; verify identity, device and context on every request |
| **Secure by default** | Safe settings out of the box; insecure options require explicit action |
| **Fail securely** | Errors deny access rather than grant it |
| **Separation of duties** | No single person can complete a sensitive action alone (maker-checker) |
| **Minimise attack surface** | Fewer exposed endpoints, ports, features and dependencies |
| **Assume breach** | Design detection, containment and recovery, not only prevention |
| **Economy of mechanism** | Simple security designs are easier to get right |
| **Complete mediation** | Check authorisation on every access, not only the first |

### The CIA triad (plus)

- **Confidentiality:** only authorised parties can read data.
- **Integrity:** data is not changed without authorisation, and changes are detectable.
- **Availability:** systems are usable when needed.
- Often added: **authenticity**, **non-repudiation** (proof of who did what), **privacy**.

---

## 2. Threat modelling

Threat modelling answers four questions (Adam Shostack):

1. What are we working on? (draw a data flow diagram)
2. What can go wrong? (identify threats)
3. What are we going to do about it? (mitigations)
4. Did we do a good job? (validate)

### 2.1 STRIDE

| Threat | Violates | Example | Typical mitigations |
| --- | --- | --- | --- |
| **S**poofing | Authenticity | Attacker uses stolen credentials | MFA, strong authentication, mTLS |
| **T**ampering | Integrity | Changing a payment amount in transit | TLS, signatures, input validation, integrity checks |
| **R**epudiation | Non-repudiation | User denies approving a refund | Audit logs, signed records, timestamps |
| **I**nformation disclosure | Confidentiality | Leaking PII via logs or an IDOR bug | Encryption, access checks per object, data masking |
| **D**enial of service | Availability | Flooding the login endpoint | Rate limits, WAF, autoscaling, DDoS protection |
| **E**levation of privilege | Authorisation | Regular user calls an admin API | Server-side authorisation, least privilege |

### 2.2 Process

1. Draw a **data flow diagram**: external entities, processes, data stores, data flows and **trust boundaries** (internet to DMZ, app to database, your system to third party).
2. For each element crossing a trust boundary, walk through STRIDE.
3. Rate each threat (likelihood × impact, or DREAD, or CVSS for vulnerabilities).
4. Decide: mitigate, accept (with sign-off), transfer (insurance, vendor) or avoid (remove the feature).
5. Track mitigations as backlog items; revisit when the design changes.

Other methods: **PASTA** (risk-centric, seven stages), **LINDDUN** (privacy threats), **attack trees**, **MITRE ATT&CK** (attacker techniques for detection design). Tools: OWASP Threat Dragon, Microsoft Threat Modeling Tool, IriusRisk, Threat Composer (AWS). Template: [Threat-Model-Template.md](templates/Threat-Model-Template.md).

---

## 3. Identity and access management

### 3.1 Authentication versus authorisation

- **Authentication (AuthN):** who are you? (passwords, passkeys, MFA, certificates)
- **Authorisation (AuthZ):** what are you allowed to do? (roles, attributes, policies)

### 3.2 Standards you must know

| Standard | Purpose |
| --- | --- |
| **OAuth 2.0 / 2.1** | Delegated authorisation: a client gets an access token to call an API on behalf of a user or itself |
| **OpenID Connect (OIDC)** | Identity layer on OAuth: ID tokens, user info, single sign-on |
| **SAML 2.0** | Older XML-based SSO, still common in enterprises |
| **SCIM** | Automated user provisioning and de-provisioning between systems |
| **JWT** | Signed token format for access and ID tokens |
| **FIDO2 / WebAuthn / passkeys** | Phishing-resistant passwordless authentication |
| **mTLS** | Both client and server prove identity with certificates |
| **SPIFFE / SPIRE** | Workload identity for services |

### 3.3 OAuth flows to use in 2026

| Client | Flow |
| --- | --- |
| Web app with backend, SPA via BFF | Authorization Code with PKCE; tokens kept server-side |
| Native mobile / desktop app | Authorization Code with PKCE, system browser |
| Service to service | Client Credentials (or workload identity federation) |
| Devices without browser (TV, CLI) | Device Authorization Grant |
| **Do not use** | Implicit flow, Resource Owner Password Credentials (removed in OAuth 2.1) |

**Token practices:** short-lived access tokens (5 to 15 minutes), refresh token rotation, validate signature, issuer, audience and expiry on every request, never put tokens in URLs, prefer HttpOnly Secure SameSite cookies through a Backend-for-Frontend for browser apps.

### 3.4 Authorisation models

| Model | Description | Use |
| --- | --- | --- |
| RBAC (role-based) | Permissions grouped into roles | Most business apps |
| ABAC (attribute-based) | Decisions based on user, resource and context attributes | Multi-tenant, region, amount limits |
| ReBAC (relationship-based) | Decisions based on relationships (owner, member of folder) | Document sharing, collaboration (Google Zanzibar model) |
| Policy-as-code | Policies outside code, evaluated by an engine | OPA/Rego, Cedar (Amazon Verified Permissions), OpenFGA, SpiceDB, Cerbos |

**Always authorise on the server, per object.** Broken object-level authorisation (IDOR: changing `/orders/123` to `/orders/124`) is the top API vulnerability.

### 3.5 Workforce and privileged access

- SSO with MFA for every internal system; phishing-resistant MFA (passkeys, security keys) for admins.
- No shared accounts; no long-lived cloud access keys for humans.
- **Just-in-time privileged access** with approval and session recording (PAM tools: CyberArk, Entra PIM, Teleport, StrongDM).
- Joiner-mover-leaver processes automated with SCIM; quarterly access reviews.

### 3.6 Workload identity

Services authenticate with **platform-issued identities** (IAM roles for tasks/pods, Azure managed identities, GCP service accounts with workload identity federation), not stored secrets. CI/CD pipelines use **OIDC federation** to the cloud, not static keys.

---

## 4. Zero trust architecture

Based on NIST SP 800-207:

1. All data sources and services are resources.
2. All communication is secured regardless of network location.
3. Access is granted per session, with least privilege.
4. Access is decided by dynamic policy (identity, device health, location, behaviour).
5. The organisation monitors the integrity and security posture of all assets.
6. Authentication and authorisation are strictly enforced before access.
7. Collect as much information as possible to improve security posture.

**In practice:** identity-aware proxies instead of VPNs, device posture checks, micro-segmentation, mTLS between services, continuous verification and logging.

---

## 5. Application security

### 5.1 OWASP Top 10 (2025 edition)

1. Broken access control (now includes server-side request forgery)
2. Security misconfiguration
3. Software supply chain failures
4. Cryptographic failures
5. Injection
6. Insecure design
7. Authentication failures
8. Software or data integrity failures
9. Security logging and alerting failures
10. Mishandling of exceptional conditions

Compared with the 2021 list, supply chain failures and error handling are new, and SSRF folded into access control.

### 5.2 OWASP API Security Top 10 (2023)

Broken object-level authorisation, broken authentication, broken object property-level authorisation, unrestricted resource consumption, broken function-level authorisation, unrestricted access to sensitive business flows, SSRF, security misconfiguration, improper inventory management, unsafe consumption of APIs.

### 5.3 OWASP ASVS

The **Application Security Verification Standard (ASVS 5.0)** is a checklist of verifiable requirements at three levels: L1 (basic, all apps), L2 (most business apps handling sensitive data), L3 (critical systems: finance, health, infrastructure). Use it to set security NFRs: "The system meets ASVS 5.0 Level 2."

### 5.4 Controls checklist for every application

- Input validation (allow-lists), output encoding, parameterised queries.
- Server-side authorisation on every endpoint and object.
- Secure headers: Content-Security-Policy, Strict-Transport-Security, X-Content-Type-Options, frame-ancestors.
- CSRF protection for cookie-authenticated requests.
- Secure file uploads: type checks, size limits, malware scanning, storage outside the web root.
- Rate limiting and account lockout or throttling for authentication.
- Secrets never in code, config files or logs.
- Errors that do not leak internals.
- Dependency scanning and patching.

---

## 6. Data protection and cryptography

| Topic | Guidance |
| --- | --- |
| In transit | TLS 1.3 preferred, 1.2 minimum; HSTS; mTLS for service-to-service in sensitive systems |
| At rest | AES-256 via cloud KMS; customer-managed keys for separation of duties |
| Envelope encryption | Data encrypted with a data key; data key encrypted with a master key in KMS/HSM |
| Field-level encryption | Encrypt the most sensitive fields (national IDs, bank accounts) in the application |
| Tokenisation | Replace sensitive values with tokens (card numbers via payment provider) to reduce scope |
| Hashing passwords | Argon2id, scrypt or bcrypt with per-user salt; never plain SHA-256 |
| Key management | Rotation, separation of duties, HSMs (FIPS 140-3) for high assurance, audit every key use |
| Secrets management | Vault, AWS Secrets Manager, Azure Key Vault, GCP Secret Manager; automatic rotation |
| Post-quantum readiness | Inventory cryptography (crypto-agility); plan migration to NIST post-quantum standards (ML-KEM, ML-DSA) for long-lived sensitive data, starting with hybrid TLS key exchange already supported by major browsers and cloud load balancers |

**Data classification** (public, internal, confidential, restricted) drives which controls apply. **Data minimisation:** do not collect or keep what you do not need.

---

## 7. Software supply chain security

| Control | Practice |
| --- | --- |
| Dependency scanning (SCA) | Dependabot, Renovate, Snyk, GitHub Advanced Security, OWASP Dependency-Check |
| SBOM | Generate CycloneDX or SPDX SBOMs per build; store with releases |
| Signing | Sign artifacts and container images (Sigstore cosign, Notation, AWS Signer); verify before deploy |
| Provenance | SLSA levels; GitHub artifact attestations; reproducible builds |
| Static analysis (SAST) | CodeQL, SonarQube, Semgrep, Checkmarx |
| Secrets scanning | GitHub push protection, Gitleaks, TruffleHog |
| Container scanning | Trivy, Grype, cloud registry scanning |
| IaC scanning | Checkov, Trivy config, tfsec, KICS |
| Dynamic testing (DAST) | OWASP ZAP, Burp Suite |
| Base images | Minimal, pinned, regularly rebuilt (distroless, chiseled, Wolfi/Chainguard) |
| Branch protection | Required reviews, signed commits, protected main, CODEOWNERS |

---

## 8. Infrastructure and cloud security

- **Posture management (CSPM/CNAPP):** AWS Security Hub, Microsoft Defender for Cloud, Google Security Command Center, Wiz, Prisma Cloud.
- **Threat detection:** GuardDuty, Defender, Security Command Center threat detection, SIEM (Microsoft Sentinel, Splunk, Google SecOps, Elastic).
- **Network:** private subnets, security groups, WAF, DDoS protection, egress filtering.
- **Kubernetes:** RBAC, Pod Security Standards, network policies, admission control (Kyverno, OPA Gatekeeper), runtime security (Falco), secrets from external stores.
- **Logging:** centralised, immutable audit logs (CloudTrail, Azure Activity Log, Cloud Audit Logs) retained per regulation.

---

## 9. Security operations and incident response

1. **Prepare:** runbooks, contacts, legal and regulator notification rules, tooling, tabletop exercises.
2. **Detect and analyse:** alerts from SIEM, threat detection, user reports.
3. **Contain:** isolate hosts, revoke credentials, block indicators.
4. **Eradicate and recover:** remove root cause, restore from clean backups.
5. **Post-incident review:** blameless, actions tracked.

Know your **notification deadlines** (for example GDPR: 72 hours to the authority; India CERT-In: 6 hours; many financial regulators: hours to a day).

---

## 10. Compliance and regulatory frameworks

| Framework | Scope |
| --- | --- |
| ISO/IEC 27001:2022 | Information security management system certification |
| SOC 2 Type II | Service organisation controls (security, availability, confidentiality, processing integrity, privacy) |
| PCI DSS v4.0.1 | Card payment data |
| GDPR (EU), UK GDPR | Personal data protection |
| CCPA/CPRA (California), other US state laws | Consumer privacy |
| HIPAA (US) | Health information |
| DPDP Act 2023 (India), PDPA (Singapore, Thailand, Malaysia), APPI (Japan), PIPL (China), Privacy Act (Australia) | National privacy laws |
| NIS2 (EU), DORA (EU financial sector) | Cyber resilience and ICT risk for critical and financial entities |
| EU AI Act | Risk-based rules for AI systems |
| NIST Cybersecurity Framework 2.0, NIST SP 800-53 | Control frameworks |
| CIS Benchmarks and Controls | Hardening baselines |
| Sector regulators (MAS TRM, APRA CPS 234, FFIEC, and others) | Financial services technology risk |

**Architect's role:** translate requirements into design controls, keep a **control mapping** (requirement → control → evidence), design for automated evidence collection, and involve compliance early.

---

## 11. Privacy by design

1. Proactive, not reactive.
2. Privacy as the default setting.
3. Privacy embedded into design.
4. Full functionality (positive-sum, not trade-off).
5. End-to-end lifecycle protection.
6. Visibility and transparency.
7. Respect for user privacy.

**Practical controls:** consent management, purpose limitation, data minimisation, pseudonymisation, retention schedules, data subject request workflows (access, correction, erasure, portability), Data Protection Impact Assessments (DPIAs) for high-risk processing.

---

## 12. Exercises

1. Threat model a password-reset feature with STRIDE. List at least eight threats and mitigations.
2. Design authentication and authorisation for a multi-tenant B2B SaaS: workforce SSO for customers, admin roles, API access for integrations, support staff access to tenant data.
3. Explain, with a sequence diagram, Authorization Code with PKCE through a BFF.
4. Write security NFRs for a healthcare appointment app (use ASVS levels, encryption, logging, retention).
5. Design the supply chain controls for a CI/CD pipeline from commit to production.
6. Map five GDPR requirements to concrete design controls.

## 13. Self-check questions

1. What does each letter of STRIDE stand for, and which security property does it threaten?
2. Why is the implicit flow no longer recommended?
3. What is the difference between RBAC, ABAC and ReBAC?
4. Explain envelope encryption.
5. What is an SBOM and why do regulators and customers ask for it?
6. Name the seven principles of zero trust from NIST SP 800-207 in your own words.

## 14. Further reading

- *Threat Modeling: Designing for Security* (Adam Shostack)
- *Security Engineering*, 3rd edition (Ross Anderson)
- *OAuth 2 in Action* (Justin Richer, Antonio Sanso) and *Solving Identity Management in Modern Applications*
- OWASP ASVS, OWASP Top 10, OWASP API Security Top 10, OWASP Cheat Sheet Series
- NIST SP 800-207 (Zero Trust), NIST CSF 2.0, NIST SP 800-218 (Secure Software Development Framework)
- SLSA framework (slsa.dev)
