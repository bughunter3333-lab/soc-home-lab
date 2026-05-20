# Architecture Document - SOC Home Lab

## Overview

This document details the architecture, network topology, and component interactions for the SOC Home Lab running on Debian 12 (Bookworm).

---

## Environment Details

| Item | Value |
|------|-------|
| Host OS | Debian GNU/Linux 12 (Bookworm) |
| Host Kernel | 6.12.68-92.122.amzn2023.x86_64 |
| Host Architecture | x86_64 |
| Memory | 4 GB |
| CPUs | 8 |
| Disk | 80 GB (root), 9.8 GB (workspace) |
| Host External IP | 10.220.81.16 |
| Lab Internal Net | 192.168.56.0/24 |
| Lab Host IP | 192.168.56.10 (assigned) |
| Python | 3.11.2 |

---

## Component Architecture

### SIEM Layer

```
┌──────────────────────────────────────────────────────────┐
│                     Kibana (:5601)                         │
│              SIEM App + Fleet Management                   │
└──────────────────────┬───────────────────────────────────┘
                       │ HTTPS (9200)
┌──────────────────────▼───────────────────────────────────┐
│                Elasticsearch (:9200)                       │
│           Single-node cluster, security enabled            │
│  Indices: zeek-*, suricata-*, system-*, wazuh-*           │
└──────────────────────────────────────────────────────────┘
                       │ Agent enroll
┌──────────────────────▼───────────────────────────────────┐
│              Elastic Agent (Fleet Server)                   │
│     Integrations: osquery, system, Zeek, Suricata           │
│         Installed on enrolled endpoint machines             │
└──────────────────────────────────────────────────────────┘
```

### EDR Layer

```
┌──────────────────────────────────────────────────────────┐
│              Wazuh Dashboard (:443) [HTTPS]               │
│         Wazuh Manager + Indexer + Dashboard              │
└──────────────────────┬───────────────────────────────────┘
                       │
┌──────────────────────▼───────────────────────────────────┐
│              Wazuh Agents (enrolled endpoints)             │
│  osquery FIM + Syscheck + Rootcheck + Network monitoring  │
└──────────────────────────────────────────────────────────┘
```

### Network Monitoring Layer

```
┌─────────────────┐     ┌────────────────────┐
│   Zeek (:47760) │────▶│  /opt/zeek/logs/    │
│  Network Monitor │     │  conn.log, dns.log  │
└────────┬────────┘     └──────────────────────┘
         │ Filebeat
         ▼
┌─────────────────┐     ┌────────────────────┐
│  Suricata (IDS)  │────▶│  /var/log/suricata/ │
│  Port 1 (EVE)   │     │    eve.json         │
└─────────────────┘     └──────────────────────┘
         │
         │ ufw logging
         ▼
┌────────────────────┐
│   Cowrie Honeypot  │
│   SSH (:2222)      │
└────────────────────┘
```

### Automation & Case Management

```
┌──────────────┐   ┌──────────────┐   ┌──────────────────┐
│  Shuffle     │◀──▶  MISP       │◀──▶  TheHive + Cortex │
│  SOAR (:3000)│   │(:9001)       │   │   (:9000/:9001)   │
└──────┬───────┘   └──────────────┘   └─────────┬────────┘
       │                                       │
       └─────────────── Elasticsearch ─────────┘
```

---

## Port Allocation

| Port | Protocol | Service | Notes |
|------|----------|---------|-------|
| 443 | TCP | Wazuh Dashboard | HTTPS, auth required |
| 9200 | TCP | Elasticsearch | TLS, auth required |
| 5601 | TCP | Kibana | HTTP, auth required |
| 9000 | TCP | TheHive | HTTP, auth required |
| 9001 | TCP | MISP / Cortex / MinIO | HTTP, auth required |
| 3000 | TCP | Shuffle SOAR | HTTP, auth required |
| 2222 | TCP | Cowrie SSH Honeypot | Open to internet |
| 47760 | UDP | Zeek | Internal monitoring |
| 1514 | UDP | Wazuh Agent Comms | Internal agents |
| 1 | UDP | Suricata EVE | Internal IDS |

---

## Docker Container Architecture

### MISP
```
misp_misp_1 (ghcr.io/misp/misp:2.4.170)
  ├── Port 9001 → 443
  ├── Depends: misp_db, misp_redis
  ├── Volumes: webroot/upload, app/tmp/logs, attachments, galaxy
  └── Environment: MISP_ADMIN_EMAIL=admin@mem.gov.au
```

### TheHive Stack
```
thehive_elasticsearch
  ├── Port 9200 → 9200
  ├── ES JVM: 1GB heap
  └── Volume: es_data
thehive_minio
  ├── Port 9001 → 9001
  └── Volume: minio_data
cortex (thehiveproject/cortex:4.1.8)
  ├── Port 9001 → 9001
  └── Depends: elasticsearch
thehive (thehiveproject/thehive:4.1.6)
  ├── Port 9000 → 9000
  └── Depends: elasticsearch, minio
```

### Shuffle SOAR
```
shuffle_shuffler_1
  ├── Port 3000 → 3000
  ├── Depends: mongo, redis, es, minio
  └── Volume: shuffler_data, shuffler_apps
shuffle_mongo (mongo:6.0)
  ├── Port: internal only
  └── Volume: mongo_data
shuffle_redis (redis:7-alpine)
  ├── Port: internal only
  └── Volume: redis_data
shuffle_elasticsearch
  ├── Port: internal only (no host mapping)
  └── Volume: shuffle_es_data
shuffle_minio
  ├── Port: internal only
  └── Volume: shuffle_minio_data
```

### Cowrie Honeypot
```
cowrie (cowrie/cowrie:latest)
  ├── Port 2222 → 2222 (SSH)
  ├── Port 2223 → 2223 (Telnet)
  └── Volumes: logs, downloads, json
```

---

## Log Flow Architecture

```
Real-time Events:
  Endpoint machines → Wazuh Agent → Wazuh Manager (:1514/UDP)
                                  → Elasticsearch direct

Network Traffic:
  eth0 → Zeek → /opt/zeek/logs/current/*.log → Filebeat → Elasticsearch
       → Suricata → /var/log/suricata/eve.json → Filebeat → Elasticsearch

Honeypot:
  Internet → Cowrie (:2222) → /home/node/cowrie/logs/ → Filebeat → Elasticsearch

All Events:
  Elasticsearch ← Kibana (SIEM dashboards)
  Elasticsearch ← TheHive (case creation)
  Elasticsearch ← Shuffle SOAR (automation triggers)
```

---

## Kubernetes/OpenShift Compatibility Note

This lab is designed for bare-metal/Docker deployment. For Kubernetes deployment:
- MISP: Helm chart or Kustomize with MySQL + Redis sidecars
- TheHive: Deploy with Elasticsearch, MinIO as StatefulSets
- Shuffle: Requires Docker-in-Docker for shuffle-sharedb worker
- Cowrie: Deploy as a DaemonSet with host networking
- Suricata/Zeek: Run as privileged DaemonSets with host networking
- Elasticsearch: Elastic Cloud on Kubernetes (ECK) operator
- Wazuh: Kubernetes operator or DaemonSet-based agents