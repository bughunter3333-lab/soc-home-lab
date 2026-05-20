#!/bin/bash
#================================================================
# SOC Home Lab - Master Install Script
# Installs all native packages then docker services
# Run as: sudo bash install-all.sh
#================================================================
set -e

SOC_DIR="/home/node/soc-lab"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

log() { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err() { echo -e "${RED}[X]${NC} $1"; exit 1; }

log "SOC Home Lab — Full Installation"
log "================================"

# Check root
if [ "$EUID" -ne 0 ]; then
  warn "Run as root (sudo bash install-all.sh)"
  exit 1
fi

#---------------------------------------------------------------------------
# Phase 1: Docker
#---------------------------------------------------------------------------
log "Phase 1: Installing Docker..."
if ! command -v docker &>/dev/null; then
  apt-get update -qq
  apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg2 lsb-release
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/debian/gpg | \
    gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/debian $(lsb_release -cs) stable" | \
    tee /etc/apt/sources.list.d/docker.list > /dev/null
  apt-get update -qq
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
  systemctl enable docker --now
  log "Docker installed."
else
  log "Docker already present."
fi

#---------------------------------------------------------------------------
# Phase 2: Elasticsearch + Kibana + Fleet
#---------------------------------------------------------------------------
log "Phase 2: Installing Elastic Stack..."
if [ ! -f /etc/apt/sources.list.d/elastic-8.x.list ]; then
  wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | \
    gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] \
    https://artifacts.elastic.co/8.15 stable main" | \
    tee /etc/apt/sources.list.d/elastic-8.x.list
  apt-get update -qq
fi
apt-get install -y elasticsearch kibana elastic-agent filebeat
systemctl daemon-reload
systemctl enable elasticsearch kibana elastic-agent filebeat --now
sleep 5
log "Elastic Stack installed."

#---------------------------------------------------------------------------
# Phase 3: Wazuh
#---------------------------------------------------------------------------
log "Phase 3: Installing Wazuh..."
if ! command -v wazuh-manager &>/dev/null; then
  apt-get install -y gnupg2
  curl -sO https://packages.wazuh.com/4.9/wazuh-install.sh
  chmod +x wazuh-install.sh
  ./wazuh-install.sh all-in-one -a -o -n
fi
log "Wazuh installed."

#---------------------------------------------------------------------------
# Phase 4: Zeek
#---------------------------------------------------------------------------
log "Phase 4: Installing Zeek..."
if ! command -v zeek &>/dev/null; then
  apt-get install -y gnupg2
  echo 'deb http://download.opensuse.org/repositories/security:/zeek/Debian_12/ /' | \
    tee /etc/apt/sources.list.d/security:zeek.list
  apt-get update -qq
  apt-get install -y zeek
  mkdir -p /opt/zeek/logs
fi
log "Zeek installed."

#---------------------------------------------------------------------------
# Phase 5: Suricata
#---------------------------------------------------------------------------
log "Phase 5: Installing Suricata..."
if ! command -v suricata &>/dev/null; then
  apt-get install -y suricata suricata-update
  suricata-update enable-source et/open
  # Configure to monitor eth0
  sed -i 's/^interface:.*/interface: eth0/' /etc/suricata/suricata.yaml || true
fi
systemctl enable suricata --now
log "Suricata installed."

#---------------------------------------------------------------------------
# Phase 6: Docker Compose Services (MISP, TheHive, Shuffle, Cowrie)
#---------------------------------------------------------------------------
log "Phase 6: Starting Docker Compose services..."
for svc in misp thehive shuffle cowrie; do
  log "  → Starting $svc..."
  (cd "$SOC_DIR/docker/$svc" && docker-compose up -d) || warn "  $svc failed"
done

#---------------------------------------------------------------------------
# Phase 7: UFW Firewall
#---------------------------------------------------------------------------
log "Phase 7: Configuring firewall (UFW)..."
apt-get install -y ufw
ufw default deny incoming
ufw allow 22/tcp comment 'SSH'
ufw allow 5601 comment 'Kibana'
ufw allow 443 comment 'Wazuh Dashboard'
ufw allow 9200 comment 'Elasticsearch'
ufw allow 9001 comment 'MISP/Cortex'
ufw allow 9000 comment 'TheHive'
ufw allow 3000 comment 'Shuffle SOAR'
ufw allow 2222 comment 'Cowrie SSH Honeypot'
ufw --force enable
log "UFW configured."

log "================================"
log "Installation complete!"
log "Run: /home/node/soc-lab/scripts/verify-all.sh"
log "================================"