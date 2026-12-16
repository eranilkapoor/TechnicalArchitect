# 07. Integration and API Design

**Goal of this chapter:** design APIs and integrations that are easy to use, safe to evolve, secure and reliable, using the right style for each need.

**Time:** 12 to 14 hours.

---

## 1. Integration styles

| Style | Coupling | Latency | Use |
| --- | --- | --- | --- |
| File transfer (SFTP, object storage drops) | Low runtime, high format | Hours | Batch exchange with banks, insurers, legacy partners |
| Shared database | Very high | Low | Avoid between systems |
| Synchronous API (REST, GraphQL, gRPC) | Medium (runtime dependency) | Milliseconds | Queries, commands that need an immediate answer |
| Asynchronous messaging (queues, events) | Low runtime | Milliseconds to minutes | Notifications, workflows, decoupled processing |
| Streaming | Low | Sub-second | Analytics, CDC, real-time features |

Rule of thumb: **use synchronous calls for queries and for commands where the caller needs the result now; use events for telling others something happened.**

---

## 2. API styles compared

| Style | Strengths | Weaknesses | Best for |
| --- | --- | --- | --- |
| **REST (HTTP + JSON)** | Universal, cacheable, simple tooling, OpenAPI | Over/under-fetching, chatty for complex screens | Public and partner APIs, CRUD, most internal APIs |
| **GraphQL** | Client chooses fields, one round trip, strong schema | Caching harder, query cost control, N+1 on server | Rich UIs combining many entities, BFF layers |
| **gRPC (HTTP/2 + Protobuf)** | Fast, typed contracts, streaming | Browser support needs proxy (gRPC-Web), less human-readable | Internal service-to-service, mobile at scale |
| **WebSockets / SSE** | Real-time push | Connection management | Live updates, chat, streaming AI output |
| **Async APIs (events)** | Decoupled, scalable | Eventual consistency | Integration between domains |
| **Webhooks** | Push to partners over HTTP | Delivery and security handling | Notifying external systems (payments, SaaS) |
| **SOAP** | Strict contracts, WS-Security | Verbose, legacy | Integrating with older enterprise and government systems |

---

## 3. REST API design

### 3.1 Resource design

- Nouns for resources, plural: `/orders`, `/orders/{id}`, `/orders/{id}/lines`.
- HTTP methods for actions: `GET` read, `POST` create or action, `PUT` replace, `PATCH` partial update, `DELETE` remove.
- For business actions that are not CRUD, use a sub-resource or action resource: `POST /policies/{id}/endorsements`, `POST /payments/{id}/refunds`, rather than `POST /updatePolicyStatus`.
- Keep URLs stable; never put verbs or implementation details in them.

### 3.2 Status codes that matter

| Code | Meaning |
| --- | --- |
| 200 OK | Success with body |
| 201 Created | Resource created; return `Location` header |
| 202 Accepted | Work accepted, processing asynchronously; return a status resource |
| 204 No Content | Success, no body |
| 400 Bad Request | Malformed request |
| 401 Unauthorized | Not authenticated |
| 403 Forbidden | Authenticated but not allowed |
| 404 Not Found | Resource does not exist (or hidden for security) |
| 409 Conflict | State conflict (duplicate, invalid transition) |
| 412 Precondition Failed | ETag mismatch on `If-Match` |
| 422 Unprocessable Content | Validation failed |
| 429 Too Many Requests | Rate limited; send `Retry-After` |
| 500 / 502 / 503 / 504 | Server or upstream errors |

### 3.3 Errors: RFC 9457 Problem Details

```json
{
  "type": "https://api.example.com/problems/insufficient-credit",
  "title": "Insufficient credit",
  "status": 422,
  "detail": "Order total 1,250.00 SGD exceeds available credit 1,000.00 SGD.",
  "instance": "/orders/9001",
  "code": "ORDER_CREDIT_LIMIT",
  "traceId": "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
}
```

### 3.4 Pagination, filtering, sorting

- **Cursor pagination** (`?after=eyJpZCI6...&limit=50`) for large or changing datasets; **offset pagination** only for small, stable lists.
- Filtering: `?status=open&createdAfter=2027-01-01`.
- Sorting: `?sort=-createdAt,name`.
- Field selection (sparse fieldsets): `?fields=id,total,status`.

### 3.5 Idempotency

Network retries can repeat a request. For operations that are not naturally idempotent (`POST` creating payments), require an **`Idempotency-Key` header**:

1. Client generates a unique key per logical operation.
2. Server stores key + request hash + response.
3. A repeat with the same key returns the stored response; a repeat with a different body returns `422`.

`GET`, `PUT` and `DELETE` should be idempotent by design.

### 3.6 Concurrency control

Return an `ETag` with each resource; clients send `If-Match` on updates; the server returns `412` if the resource changed. This prevents lost updates.

### 3.7 Long-running operations

Return `202 Accepted` with `Location: /operations/{id}`; the client polls or receives a webhook/event when done.

### 3.8 Versioning

| Approach | Example | Notes |
| --- | --- | --- |
| URL path | `/v1/orders` | Most visible and common |
| Header | `Api-Version: 2027-01-01` | Clean URLs; date-based versions (Stripe style) |
| Media type | `Accept: application/vnd.example.v2+json` | Precise; less common |

**Evolution rules:**

- **Additive changes** (new optional fields, new endpoints) are not breaking; clients must ignore unknown fields.
- **Breaking changes** (removing or renaming fields, changing types or meaning) need a new version.
- Publish a **deprecation policy** (for example 12 months notice), use `Deprecation` and `Sunset` headers, and monitor who still uses old versions.

### 3.9 Contract-first with OpenAPI

Write or generate an **OpenAPI 3.1** specification; review it like code; generate clients, server stubs, mocks and documentation; check backward compatibility in CI (oasdiff, openapi-diff); lint with Spectral against your style guide.

### 3.10 API maturity (Richardson model)

Level 0 (one endpoint, RPC), Level 1 (resources), Level 2 (HTTP verbs and status codes), Level 3 (hypermedia, HATEOAS). Most good APIs sit at Level 2; hypermedia is rarely worth it outside specific cases.

---

## 4. GraphQL design notes

- Design the schema around client use cases, not database tables.
- Use **DataLoader** (batching) to avoid N+1 queries.
- Protect the server: query depth and complexity limits, persisted queries, timeouts.
- Authorise at the field or resolver level.
- Federation (Apollo Federation, GraphQL Mesh, Hot Chocolate Fusion) composes subgraphs owned by different teams into one graph.

---

## 5. gRPC design notes

- Define services and messages in `.proto` files; version packages (`orders.v1`).
- Never reuse or renumber field numbers; mark removed fields `reserved`.
- Use deadlines on every call; propagate them.
- Use streaming for large result sets or real-time feeds.
- Use Buf for linting and breaking-change detection.

---

## 6. Event and message design

### 6.1 Commands versus events

| | Command | Event |
| --- | --- | --- |
| Meaning | "Please do X" | "X happened" |
| Naming | Imperative: `ReserveStock` | Past tense: `StockReserved` |
| Receivers | One handler | Zero or many subscribers |
| Can be rejected | Yes | No (it already happened) |

### 6.2 Event envelope (CloudEvents)

```json
{
  "specversion": "1.0",
  "id": "0193f2a8-7c1e-7b3a-9f10-2b6c4d1e9a77",
  "source": "/orders",
  "type": "com.example.orders.order-placed.v1",
  "time": "2027-03-01T10:15:22Z",
  "subject": "order/9001",
  "datacontenttype": "application/json",
  "data": { "orderId": "9001", "customerId": "42", "total": "125.00", "currency": "SGD" }
}
```

Use the CNCF **CloudEvents** standard for envelopes and **AsyncAPI** to document event-driven APIs (the equivalent of OpenAPI for events).

### 6.3 Schema evolution

- Use a **schema registry** (Confluent Schema Registry, AWS Glue Schema Registry, Azure Schema Registry) with Avro, Protobuf or JSON Schema.
- Compatibility modes: backward (new consumers read old events), forward (old consumers read new events), full (both).
- Add optional fields freely; never change the meaning of an existing field; publish a new event type version for breaking changes and run both during migration.

### 6.4 Reliability rules for messaging

1. Publish with the **transactional outbox** so state and events never diverge.
2. Make consumers **idempotent** (inbox table or natural idempotency).
3. Configure **dead-letter queues** and alerts.
4. Handle **out-of-order** delivery (version numbers, sequence per aggregate).
5. Keep messages small; put large payloads in object storage and send a reference (claim-check pattern).
6. Include correlation and causation IDs for tracing.

---

## 7. Enterprise integration patterns

From Hohpe and Woolf's *Enterprise Integration Patterns*; still the shared vocabulary of integration architects.

| Pattern | Purpose |
| --- | --- |
| Message channel, point-to-point, publish-subscribe | Basic messaging topologies |
| Message router, content-based router | Send messages to the right destination by content |
| Message translator, canonical data model | Convert between formats |
| Splitter, aggregator | Break up and recombine messages |
| Scatter-gather | Ask many recipients and combine replies (quotes from several insurers) |
| Process manager | Coordinate multi-step processes with state |
| Claim check | Store payload, pass a reference |
| Guaranteed delivery, dead letter channel | Reliability |
| Idempotent receiver | Safe duplicates |
| Correlation identifier | Match replies to requests |
| Wire tap | Copy messages for monitoring |

---

## 8. API management and gateways

| Capability | Purpose |
| --- | --- |
| Routing and load balancing | Send requests to the right backend |
| Authentication and authorization | Validate tokens, API keys, mTLS |
| Rate limiting, quotas, usage plans | Protect backends, monetise APIs |
| Request validation and transformation | Reject bad input early |
| Caching | Reduce backend load |
| Analytics and monitoring | Usage per consumer |
| Developer portal | Documentation, keys, onboarding |
| Versioning and lifecycle | Publish, deprecate, retire |

**Products:** AWS API Gateway, Azure API Management, Google Apigee, Kong, Tyk, Gravitee, MuleSoft, WSO2; lightweight proxies such as YARP, Envoy, NGINX for internal routing.

**Gateway anti-pattern:** putting business logic in the gateway. Keep it to cross-cutting concerns.

---

## 9. B2B and industry integration

| Domain | Standards |
| --- | --- |
| Payments and banking | ISO 20022 (pain, pacs, camt messages), SWIFT MT (legacy), open banking APIs (UK, EU PSD2/PSD3, Australia CDR, India UPI/Account Aggregator) |
| Healthcare | HL7 FHIR, HL7 v2, DICOM |
| Insurance | ACORD |
| Supply chain | EDI X12, EDIFACT, GS1 |
| Travel | NDC (IATA), OpenTravel |
| Government | National digital identity and e-invoicing schemes (for example Peppol) |

**iPaaS** (Integration Platform as a Service: MuleSoft, Boomi, Workato, Azure Logic Apps, SAP Integration Suite) suits many SaaS-to-SaaS integrations and citizen integrators; custom code suits high-volume, core-domain integrations.

---

## 10. Webhooks done right

- Sign payloads (HMAC with a shared secret, or asymmetric signatures) and include a timestamp to stop replay attacks.
- Deliver at least once with retries and exponential backoff; give each event an ID so receivers can deduplicate.
- Let receivers respond quickly (`2xx`) and process asynchronously.
- Provide a way to list and replay past events.
- **As a receiver:** verify the signature, treat the webhook as a hint and confirm critical state by calling the provider's API.

---

## 11. Exercises

1. Design the REST API (resources, methods, status codes, errors) for a library system: books, copies, members, loans, reservations, fines.
2. Write an OpenAPI 3.1 snippet for `POST /payments` with an idempotency key, `201`, `409` and `422` responses.
3. List five changes to an existing API and classify each as breaking or non-breaking.
4. Design the event catalogue (names, producers, consumers, payload summary) for an online food delivery platform.
5. Design a webhook delivery system for a SaaS product: storage, retries, signing, replay, monitoring.
6. Decide REST, GraphQL or gRPC for: a public partner API, an internal pricing engine called 50,000 times/s, a mobile app home screen combining 8 data sources.

## 12. Self-check questions

1. When do you return `202 Accepted`?
2. How does an idempotency key work end to end?
3. What is the difference between backward and forward schema compatibility?
4. Why should events be named in the past tense?
5. What belongs in an API gateway and what does not?
6. How do you secure a webhook?

## 13. Further reading

- *API Design Patterns* (JJ Geewax)
- *Designing Web APIs* (Jin, Sahni, Shevat) and *The Design of Web APIs* (Arnaud Lauret)
- *Enterprise Integration Patterns* (Hohpe, Woolf)
- Microsoft REST API Guidelines, Google API Design Guide (AIPs), Zalando RESTful API Guidelines
- Stripe API documentation as an example of excellent API design
- OpenAPI, AsyncAPI and CloudEvents specifications
