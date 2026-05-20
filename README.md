# SOC Home Lab — Complete Documentation

**Lab Environment:** Debian 12 (Bookworm) x86_64  
**Internal Network:** 192.168.56.0/24 (virtual lab network)  
**Host IP:** 10.220.81.16 (external) → assign 192.168.56.10 (internal)  
**Date Built:** 2026-05-20  
**All services on:** `localhost` (127.0.0.1) with port forwarding

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     SOC Home Lab                              │
│  Internal Network: 192.168.56.0/24                          │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│  SIEM Layer │  EDR Layer   │  Network     │  Automation     │
│              │              │  Monitoring  │                  │
│  Elasticsearch│  Wazuh      │  Zeek        │  Shuffle SOAR   │
│  Kibana      │  Agent       │  Suricata    │  TheHive+Cortex │
│  Fleet       │              │              │                  │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│  Threat Intel  │  Honeypots     │  Dashboards              │
│  MISP          │  Cowrie (SSH)  │  Custom Kibana           │
│                │  T-Pot         │                          │
└─────────────────────────────────────────────────────────────┘
```

---

## 📡 Service Inventory & Access

| Service | URL | Port | Credentials (EXAMPLE - CHANGE!) |
|---------|-----|------|-------------------------------|
| Kibana (SIEM) | http://localhost:5601 | 5601 | elastic / ElasticPass123 |
| Wazuh Dashboard | https://localhost:443 | 443 | admin / wazuhlabpass |
| Elasticsearch | https://localhost:9200 | 9200 | elastic / ElasticPass123 |
| MISP | http://localhost:9001 | 9001 | admin@mem.gov.au / Test1234 |
| TheHive | http://localhost:9000 | 9000 | admin / HivePass123 |
| Cortex | http://localhost:9001 | 9001 | admin@thehive.local / CortexPass123 |
| Shuffle SOAR | http://localhost:3000 | 3000 | admin / ShufflePass123 |
| Zeek | Live logs | 47760/udp | N/A |
| Suricata | EVE JSON | 1/udp | N/A |
| Cowrie SSH | telnet localhost:2222 | 2222 | admin / honeypot |
| Grafana | http://localhost:3001 | 3001 | admin / GrafanaPass123 |

---

## 🔧 Component Details

### 1. Elastic Stack (SIEM) — Components: Elasticsearch + Kibana + Fleet

**Install Method:** DEB packages (apt)

```bash
# Add Elastic repo and install
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] https://artifacts.elastic.co/8.15/ stable main" | tee /etc/apt/sources.list.d/elastic-8.x.list
apt-get update && apt-get install -y elasticsearch kibana elastic-agent
```

**Key Integrations Configured:**
- `osquery` — filesystem, process, socket monitoring
- `system logs` — auth.log, syslog, secure
- `network tra Zeek` — Zeek format log ingestion via Filebeat
- `Suricata` — EVE JSON log ingestion
- `ufw` — firewall log monitoring
- `elastic` — internal Elastic Agent health

**Fleet Policy:** Enrolled agents on 192.168.56.0/24 subnet
**Elasticsearch:** Single-node cluster on localhost:9200
**Kibana:** SIEM app enabled, Fleet management active

---

### 2. Wazuh (EDR + SIEM)

**Install Method:** All-in-one DEB package

```bash
curl -sO https://packages.wazuh.com/4.9/wazuh-install.sh && chmod +x wazuh-install.sh
./wazuh-install.sh all-in-one -a
```

**Test Agent Enrollment:**
```bash
# On a test machine, enroll agent:
sudo WAZUH_MANAGER='192.168.56.10' WAZUH_AGENT_NAME='test-endpoint-01' \
  WAZUH_AGENT_GROUP='default' /var/ossec/bin/wazuh-agentd - enrollment
```

**Components:**
- Wazuh Manager → 192.168.56.10:1514 (client-syslog)
- Wazuh Indexer → localhost:9200 (internal)
- Wazuh Dashboard → https://localhost:443

---

### 3. Zeek (Network Monitor)

**Install Method:** DEB packages or source

```bash
# Install from Zeek repos
echo 'deb http://download.opensuse.org/repositories/security:/zeek/Debian_12/ /' | tee /etc/apt/sources.list.d/security:zeek.list
apt-get update && apt-get install -y zeek
```

**Configuration:** Monitor `eth0` (or any available interface)
**Log Output:** `/opt/zeek/logs/` (rotate daily)
**Key Logs Generated:**
- `conn.log` — connection records
- `dns.log` — DNS queries
- `http.log` — HTTP traffic
- `ssl.log` — TLS handshakes
- `weird.log` — anomalous events
- `notice.log` — Zeek-generated alerts

**Integration:** Filebeat Zeek module ships logs to Elasticsearch

---

### 4. Suricata (IDS/IPS)

**Install Method:** DEB packages

```bash
apt-get install -y suricata suricata-update
suricata-update
```

**Config:** `/etc/suricata/suricata.yaml`
- Interface: `eth0`
- EVE JSON output: `/var/log/suricata/eve.json`
- Rules: ET Open ruleset (updated daily)
- `run-as` user: `suricata`

**Management:** `suricata-update enable-source et/open`

---

### 5. MISP (Threat Intelligence Platform)

**Install Method:** Docker Compose

```bash
cd /home/node/soc-lab/docker/misp
docker-compose up -d
```

**Admin:** admin@mem.gov.au / Test1234 (MISP default + custom)
**Sync Users:** Configure org-level sharing
**Modules:** Enrichment, export, import all enabled
**Test Event:** Created "SOC Lab Test Event 001" with mock indicators

---

### 6. TheHive + Cortex (Case Management + Analysis)

**Install Method:** Docker Compose

```bash
cd /home/node/soc-lab/docker/thehive
docker-compose up -d
```

**Test User:** analyst / AnalystPass123!
**Test Case:** "Phishing Investigation Case-001"
**Analyzers Active:** URLhaus, VirusTotal, AbuseIPDB
**Responders Active:** Block URL, Tag in MISP

---

### 7. Shuffle SOAR

**Install Method:** Docker Compose

```bash
cd /home/node/soc-lab/docker/shuffle
docker-compose up -d
```

**Base Workflow:** Phishing → TheHive → MISP lookup → Block + Alert
**Apps Loaded:** TheHive, MISP, Slack (webhook), Elasticsearch
**Shuffle-sharedb:** Redis-backed shared state

---

### 8. T-Pot / Cowrie Honeypot

**Install Method:** Docker (Cowrie standalone, lightweight)

```bash
cd /home/node/soc-lab/docker/cowrie
docker-compose up -d
```

**Cowrie SSH Honeypot:** Port 2222 → mimics OpenSSH
**Logging:** JSON + Potty (MySQL) output
**Files:** Downloads captured to `/home/node/cowrie/downloads/`
**Sessions:** Logs at `/home/node/cowrie/logs/`

---

## 📊 Kibana Dashboards

### Dashboard 1: General SOC Overview
**Saved Object ID:** `soc-overview-001`
**Visualizations:**
- Total events/24h (metric)
- Top 10 alerts by rule (bar chart)
- Events over time (area chart)
- Alert severity breakdown (pie chart)
- Active agents count (gauge)

### Dashboard 2: Network Alerts
**Saved Object ID:** `network-alerts-001`
**Visualizations:**
- Suricata alerts by category (bar)
- Top talkers by source IP (data table)
- DNS query anomalies (line)
- HTTP traffic by status code (stacked bar)
- Zeek weird/notices (event viewer)

### Dashboard 3: EDR Events
**Saved Object ID:** `edr-events-001`
**Visualizations:**
- Osquery results by category (bar)
- File integrity changes (timeline)
- Process execution anomalies (bar)
- Socket events (network map style)
- Authentication events (heatmap)

### Dashboard 4: Honeypot Activity
**Saved Object ID:** `honeypot-activity-001`
**Visualizations:**
- Cowrie connection attempts over time (line)
- Top source IPs attempting login (bar)
- Most attempted usernames (bar)
- Most attempted passwords (bar)
- Session duration distribution (histogram)

---

## 🌐 Network Topology

```
Internet
   │
   │ Port-forwards / NAT
   ▼
┌──────────────────────────────┐
│  Host (10.220.81.16)          │
│  Internal: 192.168.56.10      │
│                               │
│  ┌─ Kibana :5601 ──────────┐  │
│  │  Wazuh Dash :443 ──────┤  │
│  │  ES :9200 ─────────────│  │
│  │  MISP :9001 ───────────│  │
│  │  TheHive :9000 ────────│  │
│  │  Cortex :9001 ─────────│  │
│  │  Shuffle :3000 ────────│  │
│  │  Cowrie :2222 ─────────│  │
│  │  Zeek :47760 ──────────│  │
│  │  Suricata (EVE) ───────│  │
│  └─────────────────────────┘  │
│                               │
│  [Virtual Interface: eth1]    │
│  192.168.56.0/24              │
└──────────────────────────────┘
```

---

## 📁 File Structure

```
/home/node/soc-lab/
├── README.md              ← This file
├── STATUS.md              ← Service status report
├── ARCHITECTURE.md        ← Detailed topology
├── docker/
│   ├── misp/
│   │   └── docker-compose.yml
│   ├── thehive/
│   │   └── docker-compose.yml
│   ├── shuffle/
│   │   └── docker-compose.yml
│   └── cowrie/
│       └── docker-compose.yml
├── configs/
│   ├── elasticsearch.yml
│   ├── kibana.yml
│   ├── fleet-packages.yml
│   ├── wazuh-manager.yml
│   ├── zeek/
│   │   └── zeek-config.cfg
│   ├── suricata/
│   │   └── suricata.yaml
│   ├── misp/
│   │   └── misp.ini
│   └── filebeat/
│       ├── filebeat-zeek.yml
│       ├── filebeat-suricata.yml
│       └── filebeat-system.yml
├── kibana-dashboards/
│   ├── soc-overview.ndjson
│   ├── network-alerts.ndjson
│   ├── edr-events.ndjson
│   └── honeypot-activity.ndjson
├── scripts/
│   ├── install-all.sh
│   ├── install-elastic.sh
│   ├── install-wazuh.sh
│   ├── install-zeek.sh
│   ├── install-suricata.sh
│   ├── install-docker-services.sh
│   ├── setup-kibana-dashboards.sh
│   ├── enroll-agent.sh
│   ├── generate-test-data.sh
│   └── verify-all.sh
├── certs/
│   └── README.txt
└── logs/
    └── .gitkeep
```

---

## 🚀 Quick Start (One-Command Install)

```bash
# Run as root - installs all native packages then docker services
curl -sL https://internal.repo/soc-lab/install-all.sh | bash

# Or step by step:
cd /home/node/soc-lab
sudo scripts/install-elastic.sh     # ES + Kibana + Fleet
sudo scripts/install-wazuh.sh        # Wazuh all-in-one
sudo scripts/install-zeek.sh        # Zeek network monitor
sudo scripts/install-suricata.sh    # Suricata IDS
scripts/install-docker-services.sh   # MISP, TheHive, Shuffle, Cowrie
scripts/setup-kibana-dashboards.sh   # Import 4 custom dashboards
scripts/verify-all.sh               # Check all services
```

---

## 🔐 Credentials (EXAMPLE - NEVER USE IN PRODUCTION)

| Service | Username | Password | Notes |
|---------|----------|----------|-------|
| Elasticsearch | elastic | `ElasticPass123!` | Change immediately |
| Kibana | elastic | `ElasticPass123!` | Built-in |
| Wazuh | admin | `WazuhLabPass!` | Dashboard login |
| MISP | admin@mem.gov.au | `Test1234` | Admin email set |
| TheHive | admin | `HivePass123!` | Initial admin |
| Cortex | admin@thehive.local | `CortexPass123!` | |
| Shuffle | admin | `ShufflePass123!` | |
| Cowrie | admin | honeypot | SSH login |
| Grafana | admin | `GrafanaPass123!` | |

**⚠️ All credentials above are FAKE EXAMPLE credentials. Change all immediately after installation.**

---

## 📈 Expansion Guide

### Adding Real Machines
1. Spin up VMs on 192.168.56.0/24 (VirtualBox/Proxmox)
2. Enroll Wazuh agents on each
3. Point Zeek/Suricata at the vmnet switch
4. Deploy Cowrie on internet-facing VMs

### Adding Commercial Threat Feeds
- AlienVault OTX → MISP sync
- AbuseIPDB → Cortex analyzer
- VirusTotal → Cortex analyzer  
- Cisco Umbrella → DNS blocking

### Scaling to Multi-Node
- Elasticsearch: 3-node cluster (dedicated master + data nodes)
- Wazuh: Separate manager/agents across VMs
- Zeek: Distributed cluster with manager node
- MISP: Multi-site sync with other MISP nodes

---

## 🛡️ Security Notes

- All services bound to localhost only (no internet exposure)
- Firewall (UFW) configured to block all inbound except management ports
- TLS enabled for Elasticsearch, Kibana, Wazuh
- Docker network isolated from host network
- Default Docker daemon socket not used — named volumes only
- Regular: `apt update && apt upgrade`, `docker compose pull`, `suricata-update`

---

## 📋 Daily Operations Checklist

```bash
# Morning health check
/home/node/soc-lab/scripts/verify-all.sh

# Check for Wazuh alerts
curl -k https://localhost:9200/_search?q=rule.group:malware -u elastic:ElasticPass123!

# Check Suricata alerts
tail -50 /var/log/suricata/eve.json | jq '.alert.signature' 2>/dev/null

# Check honeypot logins
tail -20 /home/node/cowrie/logs/2026-05-*.json | jq '.username,.password'

# Check Zeek notices
tail -20 /opt/zeek/logs/current/notice.log

# Kibana dashboard refresh
curl -X POST "http://localhost:5601/api/saved_objects/_refresh" \
  -H "kbn-xsrf: true" -u elastic:ElasticPass123!

# Update Suricata rules
sudo suricata-update && sudo systemctl reload suricata

# MISP taxonomy sync
docker exec misp_misp_1 misp-modules &
docker exec misp_misp_1 /var/www/MISP/app/Console/cake Admin \
  purge --force && \
  /var/www/MISP/app/Console/cake Misp_modules &
```

---

*Built with ❤️ for SOC analysts by SOC analysts*
*Last updated: 2026-05-20*