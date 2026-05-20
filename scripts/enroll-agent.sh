#!/bin/bash
#================================================================
# SOC Home Lab - Elastic Agent Enrollment Script
# Run this on endpoint machines to enroll them in Fleet
#================================================================
set -e

WAZUH_MANAGER="${WAZUH_MANAGER:-192.168.56.10}"
AGENT_NAME="${AGENT_NAME:-soc-lab-endpoint}"
AGENT_GROUP="${AGENT_GROUP:-default}"

echo "[+] Elastic Agent Fleet Enrollment"
echo "    Manager : $WAZUH_MANAGER"
echo "    Agent   : $AGENT_NAME"
echo "    Group   : $AGENT_GROUP"
echo ""

# Detect OS and install appropriate package
OS_ID=$(grep "^ID=" /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')
ARCH=$(dpkg --print-architecture 2>/dev/null || echo "amd64")

echo "[+] Detected: $OS_ID / $ARCH"

case "$OS_ID" in
  debian|ubuntu)
    echo "[+] Installing Elastic Agent DEB..."
    curl -L -O https://artifacts.elastic.co/downloads/beats/elastic-agent/elastic-agent-8.15.0-amd64.deb
    dpkg -i elastic-agent-8.15.0-amd64.deb
    ;;
  centos|rhel|rocky|alma)
    echo "[+] Installing Elastic Agent RPM..."
    rpm -ivh https://artifacts.elastic.co/downloads/beats/elastic-agent/elastic-agent-8.15.0-x86_64.rpm
    ;;
  *)
    echo "[!] Unsupported OS: $OS_ID"
    exit 1
    ;;
esac

# Enroll in Fleet
echo "[+] Enrolling in Fleet..."
echo "    FLEET_URL=https://192.168.56.10:8220"
echo "    VERIFICATION_POLICY_ID=fleet-server-policy"

elastic-agent enroll \
  --url="https://192.168.56.10:8220" \
  --fleet-server-policy-id=fleet-server-policy \
  --verification-policy-id=elastic-agent-policy \
  --enrollment-token="$(cat /tmp/fleet-token 2>/dev/null || echo 'INSERT_TOKEN_HERE')" \
  --agent-binary-source=network

# Enable integrations
echo "[+] Installing integrations..."
elastic-agent integration install \
  --policy-id=elastic-agent-policy \
  --name osquery \
  --version 1.0.0

elastic-agent integration install \
  --policy-id=elastic-agent-policy \
  --name system \
  --version 1.0.0

echo "[✓] Enrollment complete!"
echo "[*] Agent running at: /var/lib/elastic-agent/agent.sock"
echo "[*] Logs at: /var/lib/elastic-agent/data/elastic-agent-*/*/logs/"