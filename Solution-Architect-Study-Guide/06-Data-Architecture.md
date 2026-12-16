# 06. Data Architecture

**Goal of this chapter:** choose the right data stores, model data well, handle consistency and transactions, and design analytics, governance and data migration.

**Time:** 14 to 16 hours.

---

## 1. Choosing a data store

### 1.1 Database families

| Family | Examples (2026) | Strengths | Weaknesses | Typical use |
| --- | --- | --- | --- | --- |
| **Relational (OLTP)** | PostgreSQL, MySQL, SQL Server, Oracle; managed: Aurora, Azure SQL, Cloud SQL, AlloyDB | ACID, joins, constraints, mature tools | Write scaling needs sharding | Transactions, finance, ERP, most business systems |
| **Distributed SQL** | CockroachDB, YugabyteDB, Google Spanner, Aurora DSQL, TiDB | SQL + horizontal scale + strong consistency | Higher latency, cost, fewer features | Global, high-write, strongly consistent systems |
| **Key-value** | DynamoDB, Redis/Valkey, etcd | Very fast, simple, massive scale | Limited queries | Sessions, carts, lookups, high-scale single-key access |
| **Document** | MongoDB, Cosmos DB, Couchbase, Firestore | Flexible schema, nested data | Joins and multi-document transactions weaker | Catalogs, content, user profiles |
| **Wide-column** | Cassandra, ScyllaDB, Bigtable, HBase | Massive write throughput, time-ordered data | Query-driven modelling, eventual consistency | Messaging, IoT, time series at scale |
| **Graph** | Neo4j, Amazon Neptune, Memgraph | Relationship traversal | Not for bulk analytics | Fraud rings, recommendations, knowledge graphs |
| **Time series** | TimescaleDB, InfluxDB, Prometheus, Amazon Timestream | Time-based ingestion and rollups | Specialised | Metrics, IoT, monitoring |
| **Search** | Elasticsearch, OpenSearch | Full-text, relevance, facets | Not a source of truth | Search, log analytics |
| **Vector** | pgvector, OpenSearch, Pinecone, Weaviate, Qdrant, Milvus | Similarity search on embeddings | Approximate results | RAG, semantic search, recommendations |
| **Analytical (OLAP)** | Snowflake, BigQuery, Redshift, Databricks SQL, ClickHouse, DuckDB | Fast aggregations over billions of rows | Not for transactional writes | BI, reporting, analytics |

### 1.2 Decision questions

1. What are the **access patterns**? (by key, by range, ad-hoc queries, full-text, graph traversal, aggregations)
2. What **consistency** is required? (financial: strong; feeds: eventual)
3. What are the **volume and velocity**? (rows, GB/TB, writes per second)
4. What **transactions** span which records?
5. What do the **team and operations** support? (skills, managed service availability)
6. What are the **residency, retention and compliance** rules?

**Default for business systems in 2026:** managed PostgreSQL (or the relational database the organisation already runs well). Add specialised stores only for a measured need: polyglot persistence has an operational cost.

---

## 2. Relational modelling essentials

### 2.1 Normalisation

| Form | Rule (simplified) |
| --- | --- |
| 1NF | Atomic values, no repeating groups |
| 2NF | No partial dependency on part of a composite key |
| 3NF | No transitive dependency (non-key columns depend only on the key) |
| BCNF | Every determinant is a candidate key |

Normalise transactional schemas to 3NF; **denormalise deliberately** for read performance or reporting.

### 2.2 Practical modelling rules

- Every table has a primary key; prefer surrogate keys (UUID v7 or bigint) plus unique constraints on natural keys.
- Store money as fixed-point `numeric/decimal` with an explicit currency; never floating point.
- Store timestamps in UTC (`timestamptz`); keep local dates (`date`) for business dates like policy start.
- Use foreign keys and check constraints as the last line of defence.
- Add audit columns (`created_at/by`, `updated_at/by`) and, for regulated data, full history tables.
- Use soft delete only where the business needs it; it complicates every query.
- Use JSON columns (`jsonb`) for genuinely variable attributes, validated with a schema, not to avoid design.

### 2.3 Temporal and history patterns

| Need | Pattern |
| --- | --- |
| Who changed what | Audit log table written in the same transaction |
| Value as of a date | Effective-dated rows (`valid_from`, `valid_to`) |
| Value as of a date, as known at a time | **Bitemporal** (valid time plus transaction/record time) |
| Full history as source of truth | Event sourcing |
| Slowly changing dimensions in analytics | SCD Type 1 (overwrite), Type 2 (new row per version), Type 3 (previous value column) |

### 2.4 Indexing

- B-tree for equality and range; hash for equality only; GIN for JSON, arrays and full-text; GiST/BRIN for geospatial and large append-only tables.
- Composite index column order: equality columns first, then range, then sort.
- Covering indexes avoid table lookups.
- Every index slows writes; monitor unused indexes.
- Use `EXPLAIN (ANALYZE)` before and after.

---

## 3. NoSQL modelling

**Model for your queries, not your entities.**

### 3.1 DynamoDB single-table example

| PK | SK | Attributes |
| --- | --- | --- |
| `CUSTOMER#42` | `PROFILE` | name, email |
| `CUSTOMER#42` | `ORDER#2027-01-05#9001` | total, status |
| `CUSTOMER#42` | `ORDER#2027-02-11#9077` | total, status |
| `ORDER#9001` | `LINE#1` | sku, qty, price |

One query `PK = CUSTOMER#42 AND begins_with(SK, "ORDER#")` returns a customer's orders sorted by date. Global secondary indexes serve other access patterns.

### 3.2 Document modelling: embed or reference

| Embed when | Reference when |
| --- | --- |
| Data is read together | Data is shared by many documents |
| Child count is bounded and small | Child count grows without limit |
| Child has no independent life | Child is updated independently and often |

---

## 4. Transactions and consistency

### 4.1 ACID and isolation levels

| Isolation level | Prevents | Allows |
| --- | --- | --- |
| Read uncommitted | – | Dirty reads |
| Read committed (PostgreSQL default) | Dirty reads | Non-repeatable reads, phantoms, lost updates |
| Repeatable read / snapshot | + non-repeatable reads | Write skew |
| Serializable | All anomalies | Lower throughput, retries on conflicts |

**Concurrency control:**

- **Optimistic locking:** version column or ETag; reject the update if the version changed. Good default for business apps.
- **Pessimistic locking:** `SELECT ... FOR UPDATE`; for high-contention resources (seat booking, stock), keep transactions short.

### 4.2 Distributed transactions

- **Two-phase commit (2PC/XA):** strong, but blocking, slow and poorly supported in cloud services. Avoid across services.
- **Sagas:** local transactions plus compensations ([chapter 03](03-Architecture-Styles-and-Patterns.md#51-data-and-consistency-patterns)).
- **Transactional outbox:** reliably publish events with state changes.
- **Reservations and holds:** reserve first, confirm later, expire if not confirmed (inventory, seats, credit).

### 4.3 Replication

| Type | Behaviour | Trade-off |
| --- | --- | --- |
| Single-leader, synchronous | Commit waits for replica | No data loss on failover; higher latency |
| Single-leader, asynchronous | Replica lags | Fast; possible data loss and stale reads |
| Multi-leader | Writes in several regions | Conflict resolution needed |
| Leaderless (quorum) | Read/write quorums (R + W > N) | Tunable consistency; conflict handling |

---

## 5. Data integration

| Pattern | Use | Tools |
| --- | --- | --- |
| Batch ETL/ELT | Nightly loads to warehouse | dbt, AWS Glue, Azure Data Factory, Fivetran, Airbyte |
| Change data capture | Near-real-time replication of changes | Debezium, AWS DMS, Fivetran, native logical replication |
| Event streaming | Business events to many consumers | Kafka, Kinesis, Event Hubs, Pub/Sub |
| Zero-ETL integrations | Managed replication from OLTP to analytics | Aurora to Redshift zero-ETL, Azure Synapse Link, BigQuery Datastream |
| API-based sync | Low volume, SaaS sources | iPaaS (MuleSoft, Boomi, Workato) |
| Data virtualisation / federation | Query in place | Trino, Athena federated query, Starburst |

**ETL versus ELT:** ELT (load raw data, transform inside the warehouse with SQL/dbt) is the modern default because warehouses are cheap and elastic.

---

## 6. Analytics architecture

### 6.1 Evolution

| Generation | Description |
| --- | --- |
| Data warehouse | Structured, modelled data for BI (Kimball star schemas, Inmon enterprise warehouse) |
| Data lake | Raw files of any type in object storage; cheap but can become a "swamp" |
| **Lakehouse** | Open table formats (Apache Iceberg, Delta Lake, Apache Hudi) on object storage, with ACID, schema evolution and time travel, queried by many engines |
| Data mesh | Organisational model: domain teams own data products |

### 6.2 Medallion architecture

```mermaid
flowchart LR
    SRC["Sources<br/>OLTP, SaaS, events, files"] --> BR["Bronze<br/>raw, as ingested"]
    BR --> SI["Silver<br/>cleaned, conformed,<br/>deduplicated"]
    SI --> GO["Gold<br/>business-level aggregates,<br/>star schemas, features"]
    GO --> BI["BI dashboards"]
    GO --> ML["ML and AI"]
    GO --> API["Data APIs / reverse ETL"]
```

### 6.3 Dimensional modelling (Kimball)

- **Fact tables:** measurable events (sales, premiums, claims) with foreign keys to dimensions and numeric measures.
- **Dimension tables:** descriptive context (customer, product, date, region).
- **Star schema:** facts in the middle, denormalised dimensions around. **Snowflake schema:** normalised dimensions.
- **Grain:** define exactly what one fact row means before anything else.

### 6.4 Data mesh principles (Zhamak Dehghani)

1. **Domain ownership:** the domain that produces data owns it as a product.
2. **Data as a product:** discoverable, addressable, trustworthy, self-describing, secure.
3. **Self-serve data platform:** a platform team provides the tools.
4. **Federated computational governance:** global standards enforced automatically.

Data mesh is an organisational change; it suits large organisations with many data-producing domains, not small teams.

---

## 7. Data governance and quality

| Area | Practice | Tools (examples) |
| --- | --- | --- |
| Ownership | Every dataset has an owner and steward | Data catalog |
| Catalog and lineage | Know what data exists, where it came from | DataHub, OpenMetadata, Collibra, Alation, Microsoft Purview, AWS DataZone / SageMaker Catalog, Unity Catalog |
| Classification | Public, internal, confidential, restricted; PII tagging | Macie, Purview, BigQuery DLP |
| Quality | Tests on freshness, completeness, validity, uniqueness | dbt tests, Great Expectations, Soda, Monte Carlo |
| Contracts | Agreed schemas and SLAs between producers and consumers | Data contracts in YAML, schema registry |
| Master data management | One golden record for customers, products, suppliers | Informatica, Reltio, custom MDM |
| Privacy | Consent, purpose limitation, retention, right to erasure | Privacy tooling, crypto-shredding |
| Access | Least privilege, row/column-level security | Lake Formation, Unity Catalog, Snowflake policies |

**Crypto-shredding:** encrypt each person's personal data with a per-person key; delete the key to make the data unreadable everywhere (including backups), which helps with erasure requests.

---

## 8. Data lifecycle, retention and residency

- Define retention per data class and jurisdiction (for example financial records 7 to 10 years).
- Tier storage by age: hot (database), warm (cheaper storage class), cold (archive tier).
- Use immutable storage (S3 Object Lock, Azure immutable blobs) for records that must not change.
- Data residency: know which country each dataset must stay in; enforce with region choice, policies and encryption keys per region.
- Anonymise or pseudonymise for analytics and test environments.

---

## 9. Data migration

### 9.1 Approaches

| Approach | Description | Downtime | Risk |
| --- | --- | --- | --- |
| Big bang | Stop, migrate all, switch | Hours to days | High |
| Trickle with CDC | Initial load plus continuous replication, then short cutover | Minutes | Medium |
| Dual write | App writes to both old and new | None | High (consistency bugs); avoid if possible |
| Strangler by entity or tenant | Migrate one tenant, country or domain at a time | Per segment | Lower |

### 9.2 Migration checklist

1. Profile source data (quality, volumes, oddities).
2. Map source to target schema; document transformations.
3. Build repeatable, automated migration pipelines.
4. Run several rehearsals with production-sized data.
5. **Reconcile:** row counts, checksums, financial totals per entity and period.
6. Define cutover runbook, rollback plan and go/no-go criteria.
7. Keep the source read-only for an agreed period after cutover.

Tools: AWS DMS and Schema Conversion, Azure Database Migration Service, Google Database Migration Service, Ora2Pg, pgloader, Flyway/Liquibase for schema changes.

---

## 10. Exercises

1. Choose data stores for: a banking ledger, a product catalog with flexible attributes, a social graph, IoT sensor readings at 200,000 writes/s, semantic search over 10 million documents. Justify each.
2. Design a bitemporal table for insurance policy versions. Write the query for "policy as of 31 March, as known on 15 April".
3. Model a DynamoDB single table for an e-commerce app with these access patterns: get customer, list orders by customer by date, get order with lines, list orders by status.
4. Design a medallion pipeline for sales analytics from three source systems. Define the grain of the main fact table.
5. Write a data migration plan for moving 2 TB from Oracle to PostgreSQL with under 30 minutes downtime.

## 11. Self-check questions

1. When would you choose distributed SQL over PostgreSQL?
2. What anomalies does each isolation level allow?
3. Why is 2PC rarely used across microservices?
4. What is a lakehouse and what problem do open table formats solve?
5. Explain the four principles of data mesh.
6. What is crypto-shredding?

## 12. Further reading

- *Designing Data-Intensive Applications* (Kleppmann)
- *The Data Warehouse Toolkit* (Ralph Kimball, Margy Ross)
- *Fundamentals of Data Engineering* (Joe Reis, Matt Housley)
- *Data Mesh* (Zhamak Dehghani)
- *The DynamoDB Book* (Alex DeBrie)
- *Database Internals* (Alex Petrov)
