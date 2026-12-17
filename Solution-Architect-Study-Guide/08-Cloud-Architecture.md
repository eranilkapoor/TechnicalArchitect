# 08. Cloud Architecture

**Goal of this chapter:** design secure, reliable, cost-effective solutions on AWS, Azure or Google Cloud, using well-architected principles, landing zones, sound networking, the right compute model, multi-region strategies and FinOps.

**Time:** 16 to 20 hours (plus a certification, see [chapter 19](19-Certifications-and-Resources.md)).

---

## 1. Cloud fundamentals

### 1.1 Service models

| Model | You manage | Provider manages | Examples |
| --- | --- | --- | --- |
| IaaS | OS, runtime, app, data | Hardware, virtualisation, network | EC2, Azure VMs, Compute Engine |
| CaaS / containers | Containers, app, data | Cluster control plane (and nodes in serverless containers) | EKS, AKS, GKE, ECS Fargate, Cloud Run, Azure Container Apps |
| PaaS | App and data | Runtime, scaling, patching | App Service, Elastic Beanstalk, App Engine, managed databases |
| FaaS / serverless | Function code | Everything else | Lambda, Azure Functions, Cloud Run functions |
| SaaS | Configuration and data | Everything | Microsoft 365, Salesforce, Workday |

### 1.2 Shared responsibility model

The provider secures **the cloud** (data centres, hardware, hypervisor, managed service internals). You secure **what you put in the cloud** (identity, configuration, data, network rules, application code). The higher up the stack (towards SaaS), the more the provider handles; you are **always** responsible for identities, access and data.

### 1.3 Global infrastructure

- **Region:** a geographic area with several data centres (for example `ap-southeast-1` Singapore, `westeurope`, `us-central1`).
- **Availability Zone (AZ):** one or more isolated data centres in a region with independent power and networking, connected by low-latency links. Design production for **at least two, preferably three AZs**.
- **Edge locations / points of presence:** CDN and DNS endpoints close to users.
- **Local Zones, Outposts, Azure Stack, Google Distributed Cloud:** cloud services on-premises or in metro locations for latency or residency.
- **Sovereign clouds:** separate partitions for government or regulated use (AWS GovCloud, AWS European Sovereign Cloud, Azure Government, Azure China, AWS China operated by local partners).

---

## 2. Well-architected frameworks

All three providers publish a framework with similar pillars.

| Pillar | AWS Well-Architected | Azure Well-Architected | Google Cloud Architecture Framework |
| --- | --- | --- | --- |
| Operational excellence | ✓ | ✓ | ✓ |
| Security | ✓ | ✓ | ✓ |
| Reliability | ✓ | ✓ | ✓ |
| Performance efficiency | ✓ | ✓ | ✓ |
| Cost optimisation | ✓ | ✓ | ✓ |
| Sustainability | ✓ | (within other pillars) | ✓ |

**Use them actively:** run a Well-Architected review (the AWS Well-Architected Tool, Azure Well-Architected Review assessment) before go-live and yearly. Each pillar has design principles worth memorising; for example AWS reliability: automatically recover from failure, test recovery procedures, scale horizontally, stop guessing capacity, manage change through automation.

---

## 3. Service mapping across clouds

| Need | AWS | Azure | Google Cloud |
| --- | --- | --- | --- |
| Virtual machines | EC2 | Virtual Machines | Compute Engine |
| Managed Kubernetes | EKS | AKS | GKE |
| Serverless containers | ECS on Fargate, App Runner | Container Apps | Cloud Run |
| Functions | Lambda | Functions | Cloud Run functions |
| Object storage | S3 | Blob Storage | Cloud Storage |
| Block storage | EBS | Managed Disks | Persistent Disk |
| File storage | EFS, FSx | Azure Files, NetApp Files | Filestore |
| Relational DB | RDS, Aurora | Azure SQL, Database for PostgreSQL/MySQL | Cloud SQL, AlloyDB, Spanner |
| NoSQL | DynamoDB, DocumentDB | Cosmos DB | Firestore, Bigtable |
| Cache | ElastiCache (Valkey/Redis), MemoryDB | Azure Cache for Redis / Azure Managed Redis | Memorystore |
| Queue | SQS | Service Bus queues, Storage Queues | Pub/Sub, Cloud Tasks |
| Pub/sub and events | SNS, EventBridge | Service Bus topics, Event Grid | Pub/Sub, Eventarc |
| Streaming | Kinesis, MSK | Event Hubs | Pub/Sub, Managed Kafka |
| Workflow | Step Functions | Logic Apps, Durable Functions | Workflows |
| API gateway | API Gateway | API Management | Apigee, API Gateway |
| CDN | CloudFront | Front Door | Cloud CDN |
| DNS | Route 53 | Azure DNS, Traffic Manager | Cloud DNS |
| Identity for workforce | IAM Identity Center | Microsoft Entra ID | Cloud Identity |
| Identity for customers | Cognito | Entra External ID | Identity Platform |
| Secrets and keys | Secrets Manager, KMS, CloudHSM | Key Vault, Managed HSM | Secret Manager, Cloud KMS |
| Monitoring | CloudWatch, X-Ray | Azure Monitor, Application Insights | Cloud Monitoring, Cloud Trace |
| Data warehouse | Redshift | Fabric / Synapse | BigQuery |
| AI platform | Bedrock, SageMaker | Azure AI Foundry, Azure OpenAI | Vertex AI |
| IaC (native) | CloudFormation, CDK | Bicep, ARM | Deployment Manager / Infrastructure Manager (Terraform) |
| Governance | Organizations, Control Tower | Management Groups, Azure Policy, Landing Zones | Resource Manager, Organization Policy |

---

## 4. Landing zones and governance

A **landing zone** is a pre-configured, secure, multi-account (AWS), multi-subscription (Azure) or multi-project (GCP) environment that every workload lands into.

### 4.1 Components

- **Account / subscription structure:** separate by environment (prod, non-prod), workload, and sometimes business unit or country. Accounts are the strongest isolation boundary.
- **Identity:** single sign-on from the corporate directory; no long-lived user credentials; break-glass accounts.
- **Guard rails:** preventive policies (AWS SCPs, Azure Policy deny, GCP Organization Policy) and detective controls (AWS Config, Azure Policy audit, Security Command Center).
- **Centralised logging:** organisation-wide audit trails into a locked log archive account.
- **Security tooling account:** threat detection, posture management, vulnerability scanning delegated centrally.
- **Networking:** hub-and-spoke or transit network, central egress and inspection, DNS.
- **Tagging and cost allocation:** mandatory tags (owner, cost centre, environment, data classification).

### 4.2 Tools

AWS Control Tower with Account Factory (or Landing Zone Accelerator), Azure Landing Zones (Cloud Adoption Framework), Google Cloud Foundation blueprints / Fabric FAST, plus Terraform modules for each.

---

## 5. Cloud networking

### 5.1 VPC / VNet design

- Plan non-overlapping CIDR ranges across all environments and on-premises networks (use an IP address management plan).
- Subnet tiers: **public** (load balancers, NAT), **private** (applications), **isolated** (databases, no internet route).
- Spread every tier across 3 AZs.
- Security groups / NSGs as stateful, least-privilege firewalls per resource.
- Private access to cloud services via **VPC endpoints / PrivateLink / Private Endpoints / Private Service Connect**.

### 5.2 Connecting networks

| Need | Options |
| --- | --- |
| Many VPCs in a region | Transit Gateway (AWS), Virtual WAN or hub VNet (Azure), Network Connectivity Center / shared VPC (GCP) |
| On-premises connectivity | Site-to-site VPN (quick, internet-based), dedicated links (Direct Connect, ExpressRoute, Cloud Interconnect) for bandwidth and predictability |
| Service-to-service across accounts | PrivateLink / Private Endpoints (no network merge) |
| Users to private apps | Zero-trust access (AWS Verified Access, Entra Private Access, Google IAP, Zscaler, Cloudflare Access) instead of a VPN |

### 5.3 Egress and inspection

Route outbound traffic through NAT and a firewall (AWS Network Firewall, Azure Firewall, Cloud NGFW) with domain allow-lists. Log flows (VPC Flow Logs, NSG flow logs).

---

## 6. Choosing compute

```mermaid
flowchart TD
    A["Workload"] --> B{"Event-driven, short tasks,<br/>spiky or low traffic?"}
    B -->|"Yes"| F["Functions<br/>Lambda, Azure Functions, Cloud Run functions"]
    B -->|"No"| C{"Containerised web app or API,<br/>no need for Kubernetes features?"}
    C -->|"Yes"| G["Serverless containers<br/>ECS Fargate, Container Apps, Cloud Run"]
    C -->|"No"| D{"Many teams, complex platform needs,<br/>portability, service mesh?"}
    D -->|"Yes"| H["Managed Kubernetes<br/>EKS, AKS, GKE (Autopilot / Auto Mode)"]
    D -->|"No"| E{"Special OS, licensing,<br/>GPU or legacy software?"}
    E -->|"Yes"| I["Virtual machines<br/>with autoscaling groups"]
    E -->|"No"| G
```

**Cost levers for compute:** ARM processors (AWS Graviton, Azure Cobalt, Google Axion) usually 20% or more cheaper for the same work; commitment discounts (Savings Plans, Reserved Instances, committed use discounts); spot/preemptible capacity for fault-tolerant work; right-sizing; scaling to zero in non-production.

---

## 7. Storage and data services

- Choose **managed databases** by default (backups, patching, failover handled).
- Object storage classes and lifecycle rules to move data to cheaper tiers automatically.
- Encrypt everything at rest with customer-managed keys where regulation or separation of duties requires it.
- Back up across accounts (and regions where allowed) with immutable vaults.

---

## 8. Multi-AZ, multi-region and multi-cloud

### 8.1 Disaster recovery strategies

| Strategy | Description | RTO | RPO | Cost |
| --- | --- | --- | --- | --- |
| Backup and restore | Restore from backups in another region | Hours to days | Hours | Low |
| Pilot light | Core data replicated, minimal infrastructure off; scale up on disaster | Tens of minutes to hours | Minutes | Low to medium |
| Warm standby | Scaled-down full copy running | Minutes | Seconds to minutes | Medium to high |
| Multi-site active/active | Full capacity in several regions serving traffic | Near zero | Near zero | Highest |

### 8.2 Multi-region design concerns

- **Data:** replication mode (async global databases, multi-region tables), conflict resolution, residency rules.
- **Routing:** DNS failover, latency-based routing, global load balancers, health checks.
- **State:** sessions, caches and queues are usually regional; design for regional independence.
- **Deployments:** deploy region by region; never change all regions at once.
- **Testing:** run failover drills.

### 8.3 Multi-cloud: when and when not

| Good reasons | Poor reasons |
| --- | --- |
| Regulatory requirement for exit plans or concentration risk | "Avoid lock-in" without a concrete risk |
| Acquired companies on different clouds | Wanting to use every provider's "best" service |
| Specific service only on one provider (for example a particular AI model) | Negotiating leverage alone |
| Data must stay in a country where only one provider has a region | |

Multi-cloud **portability** (running the same workload on any cloud) costs a lot: lowest-common-denominator services, more skills, more tooling. A practical middle ground: one primary cloud, portable application code (containers, open databases, Terraform), a documented and tested **exit plan**, and SaaS where appropriate.

### 8.4 Hybrid cloud

Common in enterprises: on-premises systems (mainframes, ERP, factories) plus cloud. Key topics: network connectivity, identity federation, data synchronisation, consistent management (Azure Arc, Google Distributed Cloud, AWS Outposts / EKS Anywhere), latency to on-premises dependencies.

---

## 9. FinOps and cost architecture

### 9.1 Principles (FinOps Foundation)

Teams take ownership of their cloud usage; decisions are driven by business value; a central FinOps team enables; reports are accessible and timely; take advantage of the variable cost model.

### 9.2 Cost drivers architects control

| Driver | Design response |
| --- | --- |
| Compute hours | Right-size, autoscale, ARM instances, spot for batch, scale non-prod to zero |
| Data transfer | Keep chatty components in the same AZ/region, use CDNs, avoid cross-region replication you do not need, watch NAT gateway processing charges |
| Storage | Lifecycle policies, compression, delete old snapshots and logs |
| Managed service pricing models | Compare provisioned versus on-demand / serverless at your load |
| Logging and monitoring | Sampling, log levels, retention tiers; logs often become a top-5 cost |
| Licences | Open-source databases and Linux remove licence cost |
| Idle resources | Tag ownership, scheduled shutdown (hands-on: [scheduled EC2 start and stop](deep-dives/EC2-Scheduled-Start-Stop.md)), automated clean-up |

### 9.3 Practices

- Tagging policy enforced at creation; cost allocation by team and product.
- Budgets and anomaly detection alerts per account.
- **Unit economics:** cost per order, per active user, per policy. Track them like a business KPI.
- Commitments (Savings Plans, reservations) only for the steady baseline.
- Architecture reviews include a cost estimate (AWS Pricing Calculator, Azure Pricing Calculator, Google Cloud Pricing Calculator, Infracost in pull requests).

---

## 10. Sustainability

- Choose regions with lower carbon intensity where residency allows.
- Use efficient hardware (ARM), managed and serverless services (higher utilisation).
- Scale down idle resources; delete unused data.
- Use provider carbon tools (AWS Customer Carbon Footprint Tool, Azure Emissions Impact Dashboard, Google Cloud Carbon Footprint).

---

## 11. Reference architecture: three-tier web application on AWS

```mermaid
flowchart TB
    U["Users"] --> R53["Route 53"] --> CF["CloudFront + WAF"]
    CF --> S3["S3: static frontend"]
    CF --> ALB["Application Load Balancer<br/>(3 AZs)"]
    subgraph VPC["VPC"]
        ALB --> ECS["ECS on Fargate<br/>API service, autoscaling"]
        ECS --> RDS[("Aurora PostgreSQL<br/>writer + reader, Multi-AZ")]
        ECS --> EC[("ElastiCache")]
        ECS --> SQS["SQS"] --> WK["Worker service"]
    end
    ECS -.-> SM["Secrets Manager"]
    ECS -.-> CW["CloudWatch, X-Ray"]
    WK --> SES["SES email"]
```

Translate the same design into Azure (Front Door, App Service or Container Apps, Azure Database for PostgreSQL, Azure Cache, Service Bus) and Google Cloud (Cloud CDN, Cloud Run, Cloud SQL, Memorystore, Pub/Sub) as an exercise.

---

## 12. Exercises

1. Design a landing zone account structure for a company with 3 business units, dev/test/prod environments, and a requirement to keep EU data in the EU.
2. Plan the CIDR ranges and subnets for 3 environments in 2 regions with on-premises connectivity.
3. Choose compute for: a nightly 2-hour batch job, a public REST API with steady 2,000 requests/s, an image thumbnail generator, a legacy Windows application, an ML training job on GPUs.
4. Write a DR plan with RTO 1 hour and RPO 5 minutes for an e-commerce site. Which strategy and which services?
5. Estimate the monthly cost of the reference architecture in section 11 at 500 requests/s using a pricing calculator. List the top 3 cost drivers and how to reduce them.
6. Redraw the section 11 architecture on Azure and on Google Cloud.

## 13. Self-check questions

1. Explain the shared responsibility model for a managed database.
2. What is a landing zone and what are its main components?
3. Why separate workloads into different accounts or subscriptions?
4. Compare pilot light and warm standby.
5. Give two good and two poor reasons for multi-cloud.
6. Name five architecture decisions that change cloud cost significantly.

## 14. Further reading

- AWS Well-Architected Framework and its lenses (Serverless, SaaS, Financial Services)
- Azure Well-Architected Framework and Cloud Adoption Framework
- Google Cloud Architecture Framework and Architecture Center
- AWS Builders' Library
- *Cloud FinOps*, 2nd edition (J.R. Storment, Mike Fuller)
- FinOps Foundation framework (finops.org)
