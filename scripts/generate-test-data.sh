#!/bin/bash
#================================================================
# SOC Home Lab - Generate Test Data & Simulate Events
# Creates synthetic logs for testing dashboards
#================================================================
set -e

SOC_DIR="/home/node/soc-lab"
RED='\033[0;31m'; GREEN='\033[0;32m'; NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

log "Generating synthetic SOC test data..."

mkdir -p "$SOC_DIR/logs"

#---------------------------------------------------------------------------
# 1. Generate fake Zeek conn.log entries
#---------------------------------------------------------------------------
cat > "$SOC_DIR/logs/test-conn.log" << 'EOF'
#separator \x09
#set_separator	,
#empty_field	(empty)
#unset_field	-
#path	conn
#open	2026-05-20-10-00-00
#fields	uid	orig_h	orig_p	resp_h	resp_p	proto	duration	orig_bytes	resp_bytes	conn_state	local_orig	local_resp	missed_bytes	history	orig_pkts	resp_pkts
#types	string	addr	port	addr	port	enum	interval	count	count	string	string	bool	count	string	count	count
CzqGVN1f5bWtgLJJX9l	192.168.56.20	49212	192.168.56.10	443	tcp	4.23	1240	3892	SHR_ARC	F	T	0	Sd	12	18
CzqGVN2f5bWtgLJJX9m	192.168.56.30	49300	8.8.8.8	53	udp	0.05	52	67	OTH	F	T	0	ShadDT	1	1
CzqGVN3f5bWtgLJJX9n	192.168.56.25	49321	93.184.216.34	80	tcp	2.15	324	1842	SHR_TZ	F	T	0	S	8	10
CzqGVN4f5bWtgLJJX9o	10.220.81.16	49345	192.168.56.10	22	tcp	45.3	2890	5120	SF	F	F	0	Ss	24	31
CzqGVN5f5bWtgLJJX9p	192.168.56.50	49400	192.168.56.10	1514	udp	0.01	120	80	CON	S	T	0	D	2	2
#close	2026-05-20-11-00-00
EOF
log "Zeek conn.log written"

#---------------------------------------------------------------------------
# 2. Generate fake Suricata EVE JSON alerts
#---------------------------------------------------------------------------
cat > "$SOC_DIR/logs/test-eve.json" << 'EOF'
{"timestamp":"2026-05-20T10:15:23.445678Z","event_type":"alert","src_ip":"192.168.56.200","src_port":49234,"dest_ip":"192.168.56.10","dest_port":443,"proto":"TCP","alert":{"signature":"ET SCAN Potential SSH Scan","signature_id":2101000,"category":"Attempted Information Leak","severity":2}}
{"timestamp":"2026-05-20T10:16:01.123456Z","event_type":"alert","src_ip":"192.168.56.210","src_port":50321,"dest_ip":"192.168.56.10","dest_port":22,"proto":"TCP","alert":{"signature":"ET SCAN SSH Brute Force Attempt","signature_id":2009354,"category":"Attempted User Privilege Gain","severity":1}}
{"timestamp":"2026-05-20T10:17:00.000000Z","event_type":"http","src_ip":"192.168.56.30","src_port":49300,"dest_ip":"93.184.216.34","dest_port":80,"proto":"TCP","http":{"hostname":"suspicious-domain.xyz","url":"\/download\/payload.exe","http_method":"GET","http_user_agent":"Mozilla/4.0 (compatible; MSIE 6.0; Windows NT 5.1)","status_code":200,"length":18432}}
{"timestamp":"2026-05-20T10:18:45.678901Z","event_type":"alert","src_ip":"192.168.56.200","src_port":49234,"dest_ip":"192.168.56.10","dest_port":3389,"proto":"TCP","alert":{"signature":"ET SCAN External RDP Scan","signature_id":2001210,"category":"Attempted Reconnaissance","severity":2}}
{"timestamp":"2026-05-20T10:20:00.111222Z","event_type":"dns","src_ip":"192.168.56.25","src_port":49321,"dest_ip":"8.8.8.8","dest_port":53,"proto":"UDP","dns":{"query":"malware-zone.xyz","type":"A"}}
EOF
log "Suricata EVE JSON written"

#---------------------------------------------------------------------------
# 3. Generate fake Wazuh alerts
#---------------------------------------------------------------------------
mkdir -p "$SOC_DIR/logs"
cat > "$SOC_DIR/logs/test-wazuh-alerts.json" << 'EOF'
{"timestamp":"2026-05-20T10:15:00Z","rule":{"id":"1002","level":2,"description":"Syslog attack"},"agent":{"id":"001","name":"test-endpoint-01"},"full_log":"May 20 10:15:00 test-endpoint-01 sshd[12345]: Failed password for root from 203.0.113.50 port 49211 ssh2","srcip":"203.0.113.50","src_port":49211,"dstcp":"22","location":"\/var\/log\/auth.log"}
{"timestamp":"2026-05-20T10:16:00Z","rule":{"id":"1003","level":3,"description":"Authentication failure"},"agent":{"id":"001","name":"test-endpoint-01"},"full_log":"May 20 10:16:00 test-endpoint-01 sudo: pam_unix(sudo:auth): auth failure; logname= uid=1000 euid=0 tty=/dev/pts/0 ruser=user rhost=192.168.56.99 user=root","srcip":"192.168.56.99","location":"\/var\/log\/secure"}
{"timestamp":"2026-05-20T10:17:00Z","rule":{"id":"2502","level":10,"description":"Host-based intrusion detection event"},"agent":{"id":"001","name":"test-endpoint-01"},"full_log":"May 20 10:17:00 test-endpoint-01 ossec-syscheck: File integrity monitoring checksum changed: \/etc\/passwd","srcip":"","dstcp":"","location":"syscheck"}
{"timestamp":"2026-05-20T10:18:00Z","rule":{"id":"5710","level":10,"description":"Network connection from client to server (DROPPED)"},"agent":{"id":"001","name":"test-endpoint-01"},"full_log":"May 20 10:18:00 test-endpoint-01 kernel: iptables DROPPED: IN=eth0 SRC=192.168.56.200 DST=192.168.56.10 PROTO=TCP DPT=445","srcip":"192.168.56.200","src_port":49300,"dstcp":"445","location":"firewall"}
EOF
log "Wazuh alerts written"

#---------------------------------------------------------------------------
# 4. Generate fake Cowrie honeypot logs
#---------------------------------------------------------------------------
cat > "$SOC_DIR/logs/test-cowrie.json" << 'EOF'
{"timestamp":"2026-05-20T10:00:00Z","eventid":"cowrie.session.connect","src_ip":"203.0.113.50","src_port":49211,"dst_ip":"192.168.56.10","dst_port":2222,"protocol":"ssh","session":"abc123def456","version":"SSH-2.0-OpenSSH_7.2p2 Ubuntu-4ubuntu2.13"}
{"timestamp":"2026-05-20T10:00:05Z","eventid":"cowrie.login.success","username":"root","password":"admin","src_ip":"203.0.113.50","session":"abc123def456"}
{"timestamp":"2026-05-20T10:00:08Z","eventid":"cowrie.command.success","session":"abc123def456","input":"cat /etc/passwd"}
{"timestamp":"2026-05-20T10:01:00Z","eventid":"cowrie.session.connect","src_ip":"198.51.100.10","src_port":38432,"dst_ip":"192.168.56.10","dst_port":2222,"protocol":"ssh","session":"def789ghi012","version":"SSH-2.0-Putty_Release_0.70"}
{"timestamp":"2026-05-20T10:01:02Z","eventid":"cowrie.login.fail","username":"admin","password":"123456","src_ip":"198.51.100.10","session":"def789ghi012"}
{"timestamp":"2026-05-20T10:01:05Z","eventid":"cowrie.login.fail","username":"root","password":"password","src_ip":"198.51.100.10","session":"def789ghi012"}
{"timestamp":"2026-05-20T10:01:10Z","eventid":"cowrie.session.closed","src_ip":"198.51.100.10","session":"def789ghi012","duration":"10"}
EOF
log "Cowrie JSON logs written"

#---------------------------------------------------------------------------
# 5. Copy test logs to expected locations (if directories exist)
#---------------------------------------------------------------------------
if [ -d "/opt/zeek/logs" ]; then
  cp "$SOC_DIR/logs/test-conn.log" /opt/zeek/logs/test-conn.log
  log "Copied Zeek test logs to /opt/zeek/logs/"
fi

if [ -d "/var/log/suricata" ]; then
  cp "$SOC_DIR/logs/test-eve.json" /var/log/suricata/test-eve.json
  log "Copied Suricata test logs to /var/log/suricata/"
fi

if [ -d "/home/node/cowrie/logs" ]; then
  cp "$SOC_DIR/logs/test-cowrie.json" /home/node/cowrie/logs/
  log "Copied Cowrie test logs"
fi

log "All synthetic test data generated in $SOC_DIR/logs/"
echo ""
echo "Use these files to:"
echo "  1. Import into Elasticsearch via Filebeat"
echo "  2. Load into Kibana for dashboard testing"
echo "  3. Verify alert rules are triggering correctly"
echo "  4. Train analysts on log format recognition"