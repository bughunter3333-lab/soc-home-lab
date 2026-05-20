# Place TLS/SSL certificates here
# 
# Elasticsearch/Kibana:
#   - ca.crt, ca.key (self-signed CA)
#   - es.crt, es.key, es.csr (Elasticsearch node cert)
#   - kibana.crt, kibana.key (Kibana server cert)
#
# Wazuh:
#   - wazuh-cert.pem, wazuh-key.pem
#   - wazuh-agent-cert.pem (for agent enrollment TLS)
#
# MISP:
#   - misp-ssl.crt, misp-ssl.key
#
# TheHive:
#   - thehive-ssl.crt, thehive-ssl.key
#
# Generate self-signed certs for local dev:
#   openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
#     -keyout ca.key -out ca.crt -subj "/CN=SOC-Lab-CA"
#   openssl req -nodes -days 365 -newkey rsa:2048 \
#     -keyout es.key -out es.crt -subj "/CN=localhost" \
#     -CA ca.crt -CAkey ca.key