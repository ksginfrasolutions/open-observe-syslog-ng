# OpenObserve + syslog-ng Quickstart

Forward Syslog messages to OpenObserve using a minimal Docker Compose setup. This repo includes:
- `openobserve` (OpenObserve server)
- `syslog-ng` (receives Syslog and forwards as JSON over HTTP)
- Scripts to deploy and generate test logs

## Prerequisites

- Docker (Desktop or Engine)
- Docker Compose plugin
- macOS/Linux shell (tested on macOS)

## Clone the Repository

```bash
git clone https://github.com/ksginfrasolutions/open-observe-syslog-ng
cd open-observe-syslog-ng
```

## Make Scripts Executable (required on some systems)

If the scripts are not executable (common on remote machines or fresh clones), set the execute bit:

```bash
chmod +x deploy.sh log_generator.sh
```

## Deploy

The deploy script creates a `.env` with sensible defaults (if missing), generates `syslog-ng.conf` (with near-zero buffering), and starts the stack.

```bash
./deploy.sh
```

Defaults used if `.env` is missing:
- `OO_HOST=openobserve`
- `OO_PORT=5080`
- `OO_USER=root@example.com`
- `OO_PASSWORD=Complexpass#123`
- `OO_ORG=default`
- `OO_STREAM=syslog`
- `SYSLOG_UDP_PORT=514` (host)
- `SYSLOG_TCP_PORT=601` (host)

Notes:
- `syslog-ng.conf` is generated from `.env` and is git‑ignored.
- OpenObserve UI is available at: `http://localhost:5080`.
- Login with the credentials from `.env` (default `root@example.com` / `Complexpass#123`).

## Send Test Logs

Use the included generator to send RFC3164 Syslog messages to UDP `514` on localhost.

```bash
timeout 8 ./log_generator.sh
# or for more messages
INTERVAL=0.1 timeout 10 ./log_generator.sh
```

The generator sends to `SYSLOG_HOST=${SYSLOG_HOST:-localhost}` and `SYSLOG_PORT=${SYSLOG_PORT:-514}` via UDP.

## View Logs in OpenObserve

1. Open `http://localhost:5080` in a browser.
2. Log in using the `.env` credentials.
3. Select organization `default` and stream `syslog`.
4. You should see your Syslog events. Each event includes `timestamp`, `ISODATE`, and `source_ip` (the sender IP captured by `syslog-ng`).

## Common Tasks

```bash
# Stop the stack
docker compose down

# Restart syslog-ng after config changes
docker compose restart syslog-ng

# Tail logs
docker compose logs -f syslog-ng
docker compose logs -f openobserve
```

## Configuration Details

- Syslog inputs: `udp/5514` and `tcp/6601` inside the container, mapped to host `514/udp` and `601/tcp`.
- Destination: HTTP POST to `http://${OO_HOST}:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json` with Basic Auth (`OO_USER`/`OO_PASSWORD`).
- JSON body is produced via `format-json` and includes `timestamp`, macro fields, and `source_ip` derived from `syslog-ng`'s `SOURCE_IP` macro.
- Minimal buffering / near real-time: `workers(4)`, `batch_lines(1)`, `batch_bytes(0)`, `batch_timeout(1)`, `flush_lines(1)`, `log-fifo-size(100)`, `retries(1)`, `time-reopen(1)`, `timeout(1)`.

## Environment Variables

Edit `.env` to customize:

- `OO_HOST`, `OO_PORT`: OpenObserve endpoint (the compose service name is used by default).
- `OO_USER`, `OO_PASSWORD`: OpenObserve credentials.
- `OO_ORG`, `OO_STREAM`: Target organization and stream names.
- `SYSLOG_UDP_PORT`, `SYSLOG_TCP_PORT`: Host ports for Syslog UDP/TCP.

Security note: `.env` contains credentials and is ignored by git.

## Troubleshooting

- No logs in OpenObserve:
	- Confirm the stream (`OO_STREAM`) and org (`OO_ORG`) match the UI selection.
	- Check container logs: `docker compose logs -f syslog-ng`.
	- Validate ingestion via curl:
		```bash
		curl -u "$OO_USER:$OO_PASSWORD" -H "Content-Type: application/json" \
			-d '{"msg":"health-check"}' \
			"http://localhost:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json"
		```
- Messages queued but not written:
	- Ensure `timeout(1)` and `batch_lines(1)` exist in `syslog-ng.conf`.
	- Restart: `docker compose restart syslog-ng`.
- macOS `logger -n` not supported:
	- Use the provided `log_generator.sh` (uses `nc -u`).

## Repository Structure

- `docker-compose.yml` – Services and networking.
- `deploy.sh` – Creates `.env`, generates `syslog-ng.conf`, and starts the stack.
- `log_generator.sh` – Sends test Syslog messages to UDP `514`.
- `syslog-ng.conf` – Generated config (ignored by git).
- `.env` – Environment and credentials (ignored by git).
- `coverage/` – Placeholder for coverage artifacts.

---

Project URL: https://github.com/ksginfrasolutions/open-observe-syslog-ng
