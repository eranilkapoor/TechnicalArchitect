# 05. System Design

**Goal of this chapter:** design scalable, reliable systems end to end with a repeatable method: clarify, estimate, design, deep-dive, and evaluate trade-offs.

**Time:** 18 to 22 hours (plus continuous practice in [chapter 17](17-Case-Studies-and-Practice.md)).

---

## 1. A repeatable design method

Use this structure in real projects and in interviews.

| Step | What you do | Output |
| --- | --- | --- |
| 1. Clarify requirements | Functional scope, users, quality attributes, constraints | Bullet list of in and out of scope; ranked NFRs |
| 2. Estimate | Traffic, storage, bandwidth, peak factor | Back-of-envelope numbers |
| 3. Define APIs and data | Main operations and entities | API sketch, data model |
| 4. High-level design | Components and data flow | Container diagram |
| 5. Deep-dive | The 2 or 3 hardest parts | Detailed design of bottlenecks |
| 6. Trade-offs and risks | What you gave up, what could fail | Trade-off list, failure modes, next steps |

Never skip step 1. Most bad designs answer the wrong question.

---

## 2. Back-of-the-envelope estimation

### 2.1 Numbers to remember

| Item | Approximate value |
| --- | --- |
| Seconds per day | 86,400 (round to 100,000) |
| Requests per second from requests per day | Divide by 100,000 |
| Peak factor | 2 to 10 times average (use 3 if unknown) |
| 1 million users × 10 requests/day | About 100 requests/second average |
| L1 cache reference | about 1 ns |
| Main memory reference | about 100 ns |
| SSD random read | about 16 to 100 µs |
| Network round trip within an AZ | about 0.5 ms |
| Round trip between AZs in a region | about 1 to 2 ms |
| Round trip Singapore to Sydney | about 90 to 100 ms |
| Round trip US East to Europe | about 70 to 90 ms |
| Read 1 MB sequentially from memory | about 3 to 10 µs |
| Read 1 MB from SSD | about 50 to 200 µs |

### 2.2 Worked example: photo-sharing service

- 50 million daily active users; each views 30 photos and uploads 0.2 photos per day.
- **Reads:** 50M × 30 = 1.5 billion/day ≈ 15,000/s average, about 45,000/s peak.
- **Writes:** 50M × 0.2 = 10 million uploads/day ≈ 100/s average, 300/s peak.
- **Storage:** 10M × 2 MB average = 20 TB/day ≈ 7.3 PB/year (before replicas and thumbnails).
- **Bandwidth out:** 45,000/s × 200 KB (thumbnail/web size) ≈ 9 GB/s at peak, which means a CDN is mandatory.

**Conclusions from the numbers:** read-heavy (150:1), object storage plus CDN for images, metadata database sized for about 3.6 billion rows/year, upload path can be asynchronous.

---

## 3. Building blocks

### 3.1 Load balancing

| Type | Layer | Examples | Use |
| --- | --- | --- | --- |
| DNS load balancing | DNS | Route 53, Azure Traffic Manager, Cloud DNS | Global distribution, failover between regions |
| Layer 4 | TCP/UDP | AWS NLB, Azure Load Balancer | Very high throughput, non-HTTP protocols, static IPs |
| Layer 7 | HTTP | AWS ALB, Azure Application Gateway, Google HTTP(S) LB, NGINX, Envoy | Path/host routing, TLS termination, WAF |
| Global anycast | Edge | CloudFront, Azure Front Door, Cloudflare, Google global LB | Low latency for worldwide users |

**Algorithms:** round robin, least connections, least response time, consistent hashing (sticky by key), weighted (for canary releases).

### 3.2 Caching

**Where to cache:** browser, CDN edge, API gateway, application memory, distributed cache (Redis, Valkey, Memcached), database buffer cache.

| Strategy | How it works | Good for | Risk |
| --- | --- | --- | --- |
| Cache-aside (lazy loading) | App reads cache; on miss reads DB and fills cache | Most read-heavy cases | Stale data until TTL or invalidation |
| Read-through | Cache loads from DB itself | Libraries that support it | Same |
| Write-through | Write to cache and DB together | Data read right after write | Write latency |
| Write-behind (write-back) | Write to cache, flush to DB later | Very high write rates | Data loss if cache fails |
| Refresh-ahead | Refresh hot keys before expiry | Predictable hot data | Wasted refreshes |

**Problems to design for:**

- **Cache stampede (thundering herd):** many requests miss at once after expiry. Use request coalescing, locks, jittered TTLs, refresh-ahead.
- **Hot keys:** one key gets most traffic. Replicate it, add a local in-process cache, or split the key.
- **Invalidation:** "There are only two hard things in computer science: cache invalidation and naming things." Prefer event-driven invalidation plus short TTLs.
- **Consistency:** never cache data that must be strongly consistent (balances) unless you accept staleness explicitly.

**Eviction policies:** LRU (most common), LFU, FIFO, TTL-based.

### 3.3 Content delivery networks

Serve static assets and cacheable API responses from edge locations near users. Use versioned file names (`app.3f2a1c.js`) for long cache lifetimes, `Cache-Control` headers, and signed URLs or cookies for private content.

### 3.4 Databases at scale

| Technique | Purpose | Notes |
| --- | --- | --- |
| Vertical scaling | Bigger machine | Simple, has a ceiling |
| Read replicas | Scale reads | Replication lag means stale reads |
| Connection pooling | Many app instances, limited DB connections | PgBouncer, RDS Proxy |
| Partitioning (within one DB) | Manage huge tables | By date range, list or hash |
| Sharding (across DBs) | Scale writes and storage | Choose key carefully; cross-shard queries are hard |
| Denormalisation | Faster reads | Duplicate data, update complexity |
| CQRS read models | Optimised query stores | Eventual consistency |

**Choosing a shard key:** high cardinality, even distribution, matches main access pattern (for example `tenant_id` or `user_id`). Avoid monotonically increasing keys (timestamps) with range sharding, which cause hot spots. **Consistent hashing** lets you add nodes while moving only a fraction of keys.

### 3.5 Message queues and streams

| Kind | Examples | Model | Use |
| --- | --- | --- | --- |
| Queue | Amazon SQS, Azure Service Bus queues, RabbitMQ | Each message processed by one consumer, then deleted | Work distribution, decoupling, load levelling |
| Pub/sub | SNS, Azure Service Bus topics, Google Pub/Sub | Each subscriber gets a copy | Fan-out notifications |
| Log / stream | Apache Kafka, Amazon Kinesis, Azure Event Hubs, Redpanda | Append-only log, consumers track offsets, replayable | Event streaming, analytics, event sourcing, CDC |

**Design concerns:** ordering (per partition or message group), at-least-once delivery and idempotency, dead-letter queues, poison messages, back-pressure, retention, consumer lag monitoring.

### 3.6 Search

Full-text and faceted search in Elasticsearch, OpenSearch, Solr, Typesense or Meilisearch, or built-in database full-text search for smaller needs. Feed the index from change events; accept that the index lags the source of truth by seconds.

### 3.7 Object storage

S3, Azure Blob Storage, Google Cloud Storage: cheap, durable (11 nines), effectively unlimited. Use for files, images, backups, data lakes. Upload directly from clients with **pre-signed URLs** to avoid routing large files through your servers.

### 3.8 Rate limiting

| Algorithm | Behaviour |
| --- | --- |
| Token bucket | Allows bursts up to bucket size; refills at fixed rate. Most common |
| Leaky bucket | Smooth constant output rate |
| Fixed window counter | Simple; burst at window edges |
| Sliding window log / counter | Accurate; more memory |

Implement at the API gateway or with a distributed counter in Redis. Return `429 Too Many Requests` with `Retry-After`.

### 3.9 Unique ID generation

| Approach | Properties |
| --- | --- |
| Database auto-increment | Simple; single point of contention; leaks volume |
| UUID v4 | Random, no coordination; poor index locality |
| **UUID v7** | Time-ordered, no coordination, index-friendly. Good default in 2026 |
| Snowflake-style (timestamp + machine + sequence) | 64-bit, sortable; needs machine ID assignment |
| ULID | Sortable, URL-friendly text |

### 3.10 Real-time communication

| Technique | Direction | Use |
| --- | --- | --- |
| Short polling | Client pulls | Simple, wasteful |
| Long polling | Client pulls, server holds | Fallback |
| Server-Sent Events (SSE) | Server to client | Notifications, live feeds, streaming AI responses |
| WebSockets | Both ways | Chat, collaboration, games, trading |
| WebRTC | Peer to peer | Audio/video |
| Push notifications (APNs, FCM) | Server to device | Mobile alerts |

---

## 4. Scaling playbook: from one server to millions of users

1. **Single server:** app and database on one machine.
2. **Separate the database:** managed database service.
3. **Stateless app tier behind a load balancer:** sessions in a cache or tokens, not in memory.
4. **Add a CDN** for static assets.
5. **Add a cache** for hot reads.
6. **Add read replicas.**
7. **Move slow work to queues and workers** (emails, reports, image processing).
8. **Multi-AZ** for high availability.
9. **Split by domain** (modular boundaries, then services where justified).
10. **Partition / shard data** when one primary cannot handle writes.
11. **Multi-region** for latency, disaster recovery or data residency.
12. **Cells** to limit blast radius at very large scale.

Do each step **only when measurements show you need it.**

---

## 5. Worked example: URL shortener

**Requirements:** create short links, redirect fast, 100 million new links/month, 10:1 read/write ratio, links kept 5 years, custom aliases optional, basic click analytics.

**Estimates:**

- Writes: 100M/month ≈ 40/s average, about 120/s peak.
- Reads: 400/s average, about 1,200/s peak (spiky for viral links: design for 20,000/s).
- Storage: 100M × 12 months × 5 years = 6 billion links × about 500 bytes ≈ 3 TB.

**Key design choices:**

| Concern | Decision | Reason |
| --- | --- | --- |
| Short code | 7-character base62 (62^7 ≈ 3.5 trillion) generated from a distributed ID (counter ranges per instance, or hash plus collision check) | Short, enough space, no global lock |
| Storage | Key-value store (DynamoDB / Cassandra) keyed by code, or PostgreSQL with hash partitioning | Simple key lookups at high scale |
| Redirect | `301` (cacheable, fewer hits) or `302` (track every click); pick `302` if analytics matter | Trade-off: load versus analytics |
| Caching | CDN plus Redis for hot codes | Viral links |
| Analytics | Publish click events to a stream; aggregate asynchronously | Keep redirect path fast |
| Abuse | Rate limit creation, scan target URLs for malware | Security |

```mermaid
flowchart LR
    U["User"] --> CDN["CDN"] --> LB["Load balancer"] --> API["Shortener API<br/>stateless"]
    API --> C[("Redis cache")]
    API --> KV[("Key-value store<br/>code → URL")]
    API --> S["Click stream<br/>Kafka / Kinesis"] --> AGG["Analytics aggregator"] --> DW[("Analytics store")]
```

---

## 6. Worked example: chat application (deep-dive topics)

- **Connections:** WebSocket gateways; a connection registry (user → gateway node) in Redis.
- **Message flow:** sender → gateway → chat service → persist (partitioned by conversation ID) → publish to recipients' gateways via pub/sub.
- **Ordering:** per-conversation sequence numbers assigned by the conversation's partition owner.
- **Offline users:** store messages; deliver on reconnect; push notifications.
- **Group chats:** fan-out on write for small groups, fan-out on read for very large channels.
- **Presence:** heartbeats with TTL keys; eventual consistency is acceptable.
- **Storage:** wide-column store (Cassandra, ScyllaDB) or partitioned PostgreSQL for messages; object storage for media.
- **End-to-end encryption:** keys on devices (Signal protocol); server stores ciphertext only.

---

## 7. Common system design topics to master

| Topic | Key ideas |
| --- | --- |
| News feed | Fan-out on write versus read; hybrid for celebrities; ranking service |
| Rate limiter | Token bucket, distributed counters, gateway placement |
| Notification system | Templates, channels, preferences, retries, idempotency, provider failover |
| Payment system | Idempotency keys, ledger, state machine, reconciliation, PCI scope |
| Ride matching | Geospatial indexes (geohash, H3, S2), location updates at high frequency |
| Video streaming | Transcoding pipeline, adaptive bitrate (HLS/DASH), CDN |
| Search autocomplete | Trie or prefix index, precomputed top-k, caching |
| Distributed cache | Consistent hashing, replication, eviction |
| Web crawler | URL frontier, politeness, deduplication, distributed workers |
| Ticket booking | Inventory locking, holds with expiry, high contention, queues for fairness |
| Leaderboard | Redis sorted sets, sharding by game or region |
| Metrics / monitoring system | Time-series storage, downsampling, push versus pull |
| Collaborative editing | Operational transforms or CRDTs |
| Multi-tenant SaaS | Tenant isolation models (silo, pool, bridge), noisy neighbours |

---

## 8. Multi-tenancy models

| Model | Isolation | Cost | Use |
| --- | --- | --- | --- |
| **Silo** (stack per tenant) | Highest | Highest | Regulated or very large tenants |
| **Bridge** (shared app, database or schema per tenant) | Medium | Medium | Mid-size B2B |
| **Pool** (everything shared, tenant ID on every row) | Lowest (needs row-level security) | Lowest | Many small tenants |

Mixing is common: pool for standard tenants, silo for premium. Always design tenant context propagation, per-tenant quotas, tenant-aware monitoring and data deletion per tenant.

---

## 9. Exercises

1. Estimate the traffic, storage and bandwidth for a food delivery app with 5 million daily orders.
2. Design a notification service supporting email, SMS and push with user preferences and provider failover. Draw it and list failure modes.
3. Design a ticket booking system for a concert with 50,000 seats and 2 million people trying to buy at the same second.
4. Choose a shard key for: a multi-tenant SaaS invoices table, a messaging app's messages table, an IoT telemetry table. Explain the hot-spot risk of each.
5. Pick any three topics from section 7 and write a one-page design for each using the six-step method.

## 10. Self-check questions

1. Convert 30 million requests per day to average and peak requests per second.
2. Compare cache-aside, write-through and write-behind.
3. What is a cache stampede and how do you prevent it?
4. When do you choose a log/stream over a queue?
5. Why is UUID v7 a better default primary key than UUID v4?
6. Describe the silo, bridge and pool tenancy models.

## 11. Further reading

- *Designing Data-Intensive Applications* (Martin Kleppmann)
- *System Design Interview*, volumes 1 and 2 (Alex Xu, Sahn Lam)
- *Understanding Distributed Systems* (Roberto Vitillo)
- ByteByteGo newsletter, High Scalability blog, engineering blogs of Netflix, Uber, Discord, Stripe, Shopify
- AWS Builders' Library (articles on timeouts, retries, cell-based architecture, shuffle sharding)
