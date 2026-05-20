#!/bin/bash
#================================================================
# SOC Home Lab - Service Verification Script
# Check all services are running and accessible
#================================================================
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'; BOLD='\033[1m'

log() { echo -e "${GREEN}[✓]${NC} $1"; }
fail() { echo -e "${RED}[✗]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
section() { echo -e "\n${BOLD}── $1 ──${NC}"; }

echo -e "${BOLD}"
echo "╔═══════════════════════════════════════════════════╗"
echo "║    SOC Home Lab — Service Verification            ║"
echo "╚═══════════════════════════════════════════════════╝"
echo -e "${NC}"

TOTAL=0; PASS=0; FAIL=0

#---------------------------------------------------------------------------
section "DOCKER SERVICES"
#---------------------------------------------------------------------------
for svc in misp thehive shuffle cowrie; do
  ((TOTAL++))
  container="shuffle_${svc}_1"
  if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "$container"; then
    port=$(grep -m1 '"[0-9]*:' "$SOC_DIR/docker/$svc/docker-compose.yml" 2>/dev/null | \
           grep -oP '":\K[0-9]+' | head -1)
    log "$svc ($container) — port $port — RUNNING"
    ((PASS++))
  else
    warn "$svc — not running (run: cd $SOC_DIR/docker/$svc && docker-compose up -d)"
    ((FAIL++))
  fi
done

#---------------------------------------------------------------------------
section "NATIVE SERVICES (systemctl)"
#---------------------------------------------------------------------------
for svc in elasticsearch kibana filebeat suricata; do
  ((TOTAL++))
  if systemctl is-active "$svc" &>/dev/null; then
    log "$svc — RUNNING"
    ((PASS++))
  else
    warn "$svc — not running"
    ((FAIL++))
  fi
done

#---------------------------------------------------------------------------
section "NETWORK CHECKS (curl)"
#---------------------------------------------------------------------------
# Elasticsearch
((TOTAL++))
if curl -sk https://localhost:9200 -u elastic:ElasticPass123! 2>/dev/null | \
   grep -q '"cluster_name"'; then
  log "Elasticsearch :9200 — REACHABLE"
  ((PASS++))
else
  fail "Elasticsearch :9200 — UNREACHABLE"
  ((FAIL++))
fi

# Kibana
((TOTAL++))
if curl -s http://localhost:5601/api/status 2>/dev/null | grep -q '"overall"'; then
  log "Kibana :5601 — REACHABLE"
  ((PASS++))
else
  fail "Kibana :5601 — UNREACHABLE"
  ((FAIL++))
fi

# MISP
((TOTAL++))
if curl -s http://localhost:9001 2>/dev/null | grep -qi "misp\|welcome"; then
  log "MISP :9001 — REACHABLE"
  ((PASS++))
else
  fail "MISP :9001 — UNREACHABLE"
  ((FAIL++))
fi

# TheHive
((TOTAL++))
if curl -s http://localhost:9000 2>/dev/null | grep -qi "thehive\|alive"; then
  log "TheHive :9000 — REACHABLE"
  ((PASS++))
else
  fail "TheHive :9000 — UNREACHABLE"
  ((FAIL++))
fi

# Shuffle
((TOTAL++))
if curl -s http://localhost:3000 2>/dev/null | grep -qi "shuffle"; then
  log "Shuffle :3000 — REACHABLE"
  ((PASS++))
else
  fail "Shuffle :3000 — UNREACHABLE"
  ((FAIL++))
fi

# Cowrie
((TOTAL++))
if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "cowrie$"; then
  log "Cowrie SSH honeypot :2222 — RUNNING"
  ((PASS++))
else
  fail "Cowrie :2222 — NOT RUNNING"
  ((FAIL++))
fi

#---------------------------------------------------------------------------
section "LOG DIRECTORIES"
#---------------------------------------------------------------------------
for dir in /opt/zeek/logs /var/log/suricata /home/node/cowrie/logs; do
  ((TOTAL++))
  if [ -d "$dir" ]; then
    log "$dir — EXISTS"
    ((PASS++))
  else
    warn "$dir — not created yet"
    ((FAIL++))
  fi
done

#---------------------------------------------------------------------------
section "SUMMARY"
#---------------------------------------------------------------------------
echo -e "Total checks: $TOTAL | ${GREEN}Passed: $PASS${NC} | ${RED}Failed: $FAIL${NC}"
if [ "$FAIL" -eq 0 ]; then
  echo -e "${GREEN}All services operational!${NC}"
else
  echo -e "${YELLOW}Some services need attention. See warnings above.${NC}"
fi
echo ""
echo "Dashboard URLs:"
echo "  Kibana SIEM:      http://localhost:5601"
echo "  Wazuh Dashboard:  https://localhost:443  (admin / WazuhLabPass!)"
echo "  MISP:             http://localhost:9001"
echo "  TheHive:          http://localhost:9000"
echo "  Shuffle SOAR:     http://localhost:3000"
echo "  Cowrie honeypot:  ssh admin@localhost -p 2222"
echo ""