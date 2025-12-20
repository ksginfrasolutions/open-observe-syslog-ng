#!/bin/bash
set -e

echo "=== Environment Setup ==="
# Always ask for critical values
read -p "Enter OO_PORT (default: 5080): " OO_PORT
OO_PORT=${OO_PORT:-5080}

read -p "Enter OO_USER (default: root@example.com): " OO_USER
OO_USER=${OO_USER:-root@example.com}

read -sp "Enter OO_PASSWORD (default: Complexpass#123): " OO_PASSWORD
OO_PASSWORD=${OO_PASSWORD:-Complexpass#123}
echo ""

# Create .env with provided and default values
cat > .env <<ENV
OO_HOST=openobserve
OO_PORT=${OO_PORT}
OO_USER=${OO_USER}
OO_PASSWORD=${OO_PASSWORD}
OO_ORG=default
OO_STREAM=syslog
SYSLOG_UDP_PORT=514
SYSLOG_TCP_PORT=601
ENV

echo "Created .env with provided values."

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
        keep-hostname(yes)
        keep-alive(yes)
    );
    network(
        transport("tcp")
        port(6601)
        keep-hostname(yes)
        keep-alive(yes)
    );
};

# 2. Destination: OpenObserve (HTTP)
destination d_openobserve {
    http(
        url("http://${OO_HOST}:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json")
        method("POST")
        user("${OO_USER}")
        password("${OO_PASSWORD}")
        headers("Content-Type: application/json")
        workers(4)
        batch_lines(1)
        batch_bytes(0)
        batch_timeout(1)
        log-fifo-size(1000)
        time-reopen(10)
        retries(3)
        timeout(10)
        body('[{"timestamp": "\$ISODATE", "hostname": "\$HOST", "program": "\$PROGRAM", "pid": "\$PID", "severity": "\$SEVERITY", "facility": "\$FACILITY", "message": "\$MESSAGE", "source_ip": "\$SOURCEIP"}]')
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
