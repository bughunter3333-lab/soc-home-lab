#!/bin/bash
#================================================================
# SOC Home Lab - Kibana Dashboard Import Script
# Imports 4 custom SOC dashboards into Elasticsearch/Kibana
#================================================================
set -e

KIBANA_HOST="${KIBANA_HOST:-http://localhost:5601}"
ES_HOST="${ES_HOST:-https://localhost:9200}"
ES_USER="${ES_USER:-elastic}"
ES_PASS="${ES_PASS:-ElasticPass123!}"
SOC_DIR="/home/node/soc-lab"

echo "[+] Kibana Dashboard Import"
echo "    Kibana : $KIBANA_HOST"
echo "    ES     : $ES_HOST"

# Wait for Kibana to be ready
echo "[*] Waiting for Kibana..."
for i in {1..30}; do
  if curl -sf "$KIBANA_HOST/api/status" &>/dev/null; then
    echo "[✓] Kibana is ready"
    break
  fi
  echo "    ... waiting ($i/30)"
  sleep 2
done

# Create index patterns
echo "[*] Creating index patterns..."
for idx in "zeek-*" "suricata-*" "cowrie-*" "system-*" "wazuh-alerts-*"; do
  echo "  → Creating: $idx"
  curl -X POST "$KIBANA_HOST/api/saved_objects/index-pattern" \
    -H "kbn-xsrf: true" \
    -H "Content-Type: application/json" \
    -u "$ES_USER:$ES_PASS" \
    -d "{\"attributes\":{\"title\":\"$idx\",\"timeFieldName\":\"@timestamp\"}}" \
    2>/dev/null && echo " [OK]" || echo " [SKIP/EXISTS]"
done

# Import dashboards
echo ""
echo "[*] Importing dashboards..."
DASHBOARDS=(
  "soc-overview.ndjson: SOC Overview"
  "network-alerts.ndjson: Network Alerts"
  "edr-events.ndjson: EDR Events"
  "honeypot-activity.ndjson: Honeypot Activity"
)

for dash in "${DASHBOARDS[@]}"; do
  file="${dash%%:*}"
  name="${dash##*:}"
  echo "  → Importing: $name ($file)"
  curl -X POST "$KIBANA_HOST/api/saved_objects/_import" \
    -H "kbn-xsrf: true" \
    -H "Content-Type: application/ndjson" \
    -u "$ES_USER:$ES_PASS" \
    --form "file=@$SOC_DIR/kibana-dashboards/$file" \
    --form "force=true" \
    2>/dev/null | grep -q '"success"' && echo " [OK]" || echo " [CHECK_MANUALLY]"
done

echo ""
echo "[✓] Dashboard import complete!"
echo "[*] Access dashboards at: $KIBANA_HOST/app/dashboards"