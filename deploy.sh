#!/bin/bash
set -e

echo "=== Environment Setup (non-interactive) ==="
# Create .env with defaults if missing; otherwise reuse existing
if [ ! -f ".env" ]; then
  cat > .env <<ENV
OO_HOST=openobserve
OO_PORT=5080
OO_USER=root@example.com
OO_PASSWORD=Complexpass#123
OO_ORG=default
OO_STREAM=syslog
SYSLOG_UDP_PORT=514
SYSLOG_TCP_PORT=601
ENV
  echo "Created .env with defaults."
else
  echo ".env exists; using existing values."
fi

echo ""
echo "=== Generating syslog-ng.conf from .env ==="
set -a
. ./.env
set +a

cat > syslog-ng.conf <<CONF
@version: 4.0
@include "scl.conf"

# 1. Source: Network listeners
source s_network {
    network(
        transport("udp")
        port(5514)
    );
    network(
        transport("tcp")
        port(6601)
    );
    internal();
};

# 2. Destination: OpenObserve (HTTP)
destination d_openobserve {
    http(
        url("http://${OO_HOST}:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json")
        method("POST")
        user("${OO_USER}")
        password("${OO_PASSWORD}")
        headers("Content-Type: application/json")
        workers(1)
        batch_lines(1)
        batch_bytes(0)
        timeout(1)
        body('$(format-json 
                --scope selected_macros 
                --scope nv_pairs
                --exclude R_DATE 
                --key ISODATE
                --pair timestamp=${ISODATE}
          --pair source_ip=${SOURCE_IP}
             )')
    );
};

# 3. Log Path
log {
    source(s_network);
    destination(d_openobserve);
    flags(flow-control);
};
CONF

echo ""
echo "=== Starting Docker Compose ==="
docker compose up -d

echo "✓ Docker Compose started in detached mode."
echo "Syslog-ng is now listening on:"
echo "  - UDP: ${SYSLOG_UDP_PORT}"
echo "  - TCP: ${SYSLOG_TCP_PORT}"
echo "Logs will be forwarded to OpenObserve at:"
echo "  http://<your_machine_ip_address or localhost>:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json"
