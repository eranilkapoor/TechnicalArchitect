# Threat Model: <system or feature name>

| | |
| --- | --- |
| **Version / date** | 0.1, YYYY-MM-DD |
| **Participants** | <architect, developers, security, product, operations> |
| **Scope** | <what is and is not covered> |
| **Related documents** | <solution design, ADRs, data classification> |

## 1. What are we working on?

### 1.1 Description

<Short description of the system, its users and its purpose.>

### 1.2 Assets

| Asset | Classification | Why it matters |
| --- | --- | --- |
| Customer personal data | Confidential | Privacy law, reputation |
| Payment instructions | Restricted | Financial loss |
| Admin credentials | Restricted | Full system compromise |

### 1.3 Data flow diagram

<Diagram with external entities, processes, data stores, data flows and trust boundaries. Mermaid or draw.io.>

```mermaid
flowchart LR
    U["User (browser)"] -- "HTTPS" --> GW["API gateway"]
    subgraph TB1["Trust boundary: application VPC"]
        GW --> API["Application API"]
        API --> DB[("Database")]
    end
    API -- "HTTPS" --> EXT["Third-party payment provider"]
```

### 1.4 Entry points and trust boundaries

| ID | Entry point / boundary | Who can reach it | Authentication |
| --- | --- | --- | --- |
| E1 | Public API | Internet | OAuth 2.0 tokens via BFF |
| E2 | Admin console | Staff network / zero-trust proxy | SSO + MFA |

## 2. What can go wrong? (STRIDE per element)

| ID | Element / flow | STRIDE category | Threat description | Likelihood (H/M/L) | Impact (H/M/L) | Risk |
| --- | --- | --- | --- | --- | --- | --- |
| T1 | Public API | Spoofing | Stolen session cookie used to impersonate a user | M | H | High |
| T2 | API → DB | Information disclosure | IDOR exposes other customers' orders | M | H | High |
| T3 | Payment webhook | Tampering | Forged webhook marks unpaid order as paid | M | H | High |
| T4 | Admin actions | Repudiation | Admin denies changing a refund limit | L | M | Medium |
| T5 | Login endpoint | Denial of service | Credential stuffing flood | H | M | High |
| T6 | Role management | Elevation of privilege | User assigns themselves admin role | L | H | Medium |

## 3. What are we going to do about it?

| Threat | Response (mitigate / accept / transfer / avoid) | Mitigation | Owner | Status |
| --- | --- | --- | --- | --- |
| T1 | Mitigate | HttpOnly, Secure, SameSite cookies; short sessions; device binding for admins | | |
| T2 | Mitigate | Server-side object-level authorisation; automated tests for access checks | | |
| T3 | Mitigate | Verify webhook signatures and timestamps; confirm payment via provider API | | |
| T4 | Mitigate | Immutable audit log with user, time, before/after | | |
| T5 | Mitigate | WAF rate rules, bot protection, progressive delays, MFA | | |
| T6 | Mitigate | Role changes need second approver; alert on privilege changes | | |

### Accepted risks

| Threat | Reason for acceptance | Accepted by | Review date |
| --- | --- | --- | --- |
| | | | |

## 4. Did we do a good job?

- [ ] All trust boundaries reviewed with STRIDE
- [ ] High risks have mitigations with owners
- [ ] Mitigations added to the backlog and linked
- [ ] Security tests planned for key threats
- [ ] Review date set (and on any major design change)
