# SOC Home Lab — Service Status Report
**Generated:** 2026-05-20 11:45 UTC  
**Host:** Debian 12 (Bookworm) x86_64  
**Lab Root:** `/home/node/soc-lab`

---

## ⚠️ Pre-Installation Status

> **Root/sudo access is not available in this environment.**  
> All files have been generated and ready for deployment. Services will start
> once the lab is provisioned on hardware with elevated privileges.

---

## Service Status Matrix

| Component | Package/Image | Status | Port | Notes |
|-----------|--------------|--------|------|-------|
| **Elasticsearch** | elasticsearch (DEB) | ⏸️ Pending | 9200 | Single-node, security ON |
| **Kibana** | kibana (DEB) | ⏸️ Pending | 5601 | SIEM + Fleet |
| **Fleet Agent** | elastic-agent (DEB) | ⏸️ Pending | 8220 | Agent management |
| **Filebeat** | filebeat (DEB) | ⏸️ Pending | — | Zeek/Suricata ingest |
| **Wazuh Manager** | wazuh-manager (DEB) | ⏸️ Pending | 1514/443 | All-in-one |
| **Zeek** | zeek (DEB) | ⏸️ Pending | 47760 | Network monitor |
| **Suricata** | suricata (DEB) | ⏸️ Pending | 1/UDP | IDS + ET Open rules |
| **MISP** | ghcr.io/misp/misp:2.4.170 | ⏸️ Pending | 9001 | Docker |
| **TheHive** | thehiveproject/thehive:4.1.6 | ⏸️ Pending | 9000 | Docker |
| **Cortex** | thehiveproject/cortex:4.1.8 | ⏸️ Pending | 9001 | Docker |
| **Shuffle SOAR** | shuffler/shuffler:latest | ⏸️ Pending | 3000 | Docker |
| **Cowrie** | cowrie/cowrie:latest | ⏸️ Pending | 2222 | Docker SSH honeypot |
| **UFW Firewall** | ufw (apt) | ⏸️ Pending | — | Per-service rules |

---

## Installation Readiness

| Item | Status | Details |
|------|--------|---------|
| **Docker installed** | ❌ | Not present (needs root) |
| **Elastic repo added** | ⏸️ | Ready to add via install-all.sh |
| **Wazuh repo added** | ⏸️ | Ready to add via install-all.sh |
| **Zeek repo added** | ⏸️ | Ready to add via install-all.sh |
| **Config files** | ✅ Ready | All configs in configs/ |
| **Docker Compose files** | ✅ Ready | All 4 services in docker/ |
| **Install scripts** | ✅ Ready | 4 scripts in scripts/ |
| **Dashboard NDJSON** | ✅ Ready | 4 dashboards in kibana-dashboards/ |
| **Test data** | ✅ Ready | Synthetic logs in scripts/generate-test-data.sh |
| **README/docs** | ✅ Ready | README.md + ARCHITECTURE.md |

---

## Open Ports (Current — none active)

```
Proto  Local Address         State    Service
─────────────────────────────────────────
(No services running)
```

**Expected after installation:**
```
Proto  Local Address         State    Service
─────────────────────────────────────────
tcp    127.0.0.1:9200       LISTEN   Elasticsearch
tcp    127.0.0.1:5601       LISTEN   Kibana
tcp    0.0.0.0:443          LISTEN   Wazuh Dashboard
tcp    0.0.0.0:9000         LISTEN   TheHive
tcp    0.0.0.0:9001         LISTEN   MISP/Cortex/MinIO
tcp    0.0.0.0:3000         LISTEN   Shuffle SOAR
tcp    0.0.0.0:2222         LISTEN   Cowrie SSH honeypot
udp    0.0.0.0:47760        LISTEN   Zeek
udp    0.0.0.0:1514         LISTEN   Wazuh agent comms
```

---

## Deployment Instructions

### Step 1: Provision Machine
```bash
# On a Debian 12 machine with sudo:
git clone <repo> /home/node/soc-lab
cd /home/node/soc-lab
```

### Step 2: Run Master Install
```bash
sudo bash /home/node/soc-lab/scripts/install-all.sh
```

### Step 3: Generate Test Data
```bash
bash /home/node/soc-lab/scripts/generate-test-data.sh
```

### Step 4: Import Dashboards
```bash
bash /home/node/soc-lab/scripts/setup-kibana-dashboards.sh
```

### Step 5: Verify All Services
```bash
bash /home/node/soc-lab/scripts/verify-all.sh
```

---

## Component-to-URL Mapping

| Service | URL | Login |
|---------|-----|-------|
| Kibana SIEM | http://localhost:5601 | elastic / ElasticPass123! |
| Wazuh Dashboard | https://localhost:443 | admin / WazuhLabPass! |
| Elasticsearch | https://localhost:9200/_cluster/health | elastic / ElasticPass123! |
| MISP | http://localhost:9001 | admin@mem.gov.au / Test1234 |
| TheHive | http://localhost:9000 | admin / HivePass123! |
| Shuffle SOAR | http://localhost:3000 | admin / ShufflePass123! |
| Cowrie SSH | ssh localhost -p 2222 | Try any username/password |

---

## Quick Health Check

```bash
# Run full verification
/home/node/soc-lab/scripts/verify-all.sh

# Check individual services
systemctl status elasticsearch --no-pager
systemctl status kibana --no-pager
systemctl status suricata --no-pager
docker ps

# Check logs
tail -f /var/log/elasticsearch/soc-lab.log
tail -f /var/log/suricata/suricata.log
docker logs misp_misp_1
docker logs thehive
```

---

## Troubleshooting

### Elasticsearch won't start
```bash
# Check JVM memory
grep -i memory_lock /etc/elasticsearch/elasticsearch.yml
# Disable bootstrap check
echo "bootstrap.memory_lock: false" >> /etc/elasticsearch/jvm.options.d/soc-lab.options
systemctl restart elasticsearch
```

### Kibana won't connect to Elasticsearch
```bash
# Generate enrollment tokens
/usr/share/elasticsearch/bin/elasticsearch-create-enrollment-token -s kibana
# Enroll Kibana
/usr/share/kibana/bin/kibana-setup --enrollment-token <token>
```

### Docker containers won't start
```bash
# Check Docker daemon
systemctl status docker
# Check disk space
docker system df
# Prune if needed
docker system prune -af
```

### Wazuh won't install
```bash
# Check RAM (needs 4GB minimum)
free -h
# Check disk
df -h /
```

---

## Next Steps After Installation

1. **Enroll real endpoints** → Run `enroll-agent.sh` on target machines
2. **Configure Suricata** → Update `interface` in `configs/suricata/suricata.yaml`
3. **Configure Zeek** → Update `interface` in `configs/zeek/zeek-config.cfg`
4. **Create MISP event** → Login, create "SOC Lab Test Event 001" with indicators
5. **Create TheHive case** → Login as admin, create "Phishing Investigation Case-001"
6. **Build Shuffle workflows** → Login, build a phishing → TheHive → MISP workflow
7. **Connect Cowrie** → Expose port 2222, wait for attackers 😈

---

*Status report generated automatically.*  
*Update this file by running: `/home/node/soc-lab/scripts/verify-all.sh > /home/node/soc-lab/STATUS.md`*