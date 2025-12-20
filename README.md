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
chmod +x deploy.sh log_generator.sh cleanup.sh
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
4. You should see your Syslog events. Each event includes `timestamp`, `host`, `program`, `message`, and `source_ip` (the sender IP captured by `syslog-ng`).

## Cleanup

To completely reset the environment and remove all data:

```bash
./cleanup.sh
```

This will:
- Stop and remove Docker containers
- Delete the `zoo_data` directory (OpenObserve data)
- Remove the generated `syslog-ng.conf`

After cleanup, you can run `./deploy.sh` again to start fresh.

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
- JSON body format: Array with syslog fields `[{"timestamp": "$ISODATE", "host": "$HOST", "program": "$PROGRAM", "pid": "$PID", "severity": "$SEVERITY", "facility": "$FACILITY", "message": "$MESSAGE", "source_ip": "$SOURCEIP"}]`.
- Batching for efficiency: `workers(4)`, `batch_lines(100)`, `batch_bytes(1024000)`, `batch_timeout(5)`, `log-fifo-size(1000)`, `retries(3)`, `time-reopen(10)`, `timeout(10)`.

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
			-d '[{"msg":"health-check"}]' \
			"http://localhost:${OO_PORT}/api/${OO_ORG}/${OO_STREAM}/_json"
		```
- HTTP 400 errors:
	- OpenObserve's `_json` endpoint requires a JSON array format `[{...}]`, not a single object.
	- Verify the body format in `syslog-ng.conf` is correct.
- Authentication errors (HTTP 401):
	- If you change credentials after initial setup, run `./cleanup.sh` and redeploy.
	- OpenObserve stores credentials in the `zoo_data` directory.
- Messages queued but not written:
	- Check syslog-ng logs for errors: `docker compose logs syslog-ng`.
	- Restart: `docker compose restart syslog-ng`.
- macOS `logger -n` not supported:
	- Use the provided `log_generator.sh` (uses `nc -u`).

## Repository Structure

- `docker-compose.yml` – Services and networking.
- `deploy.sh` – Creates `.env`, generates `syslog-ng.conf`, and starts the stack.
- `cleanup.sh` – Stops containers and removes all data for a fresh start.
- `log_generator.sh` – Sends test Syslog messages to UDP `514`.
- `syslog-ng.conf` – Generated config (ignored by git).
- `.env` – Environment and credentials (ignored by git).
- `zoo_data/` – OpenObserve data directory (ignored by git).

---



This is a very common issue when running Docker inside Proxmox LXC, especially with recent updates to containerd and Proxmox. 🐳

Here is the step-by-step fix, starting with the most likely solution.

### 🛠️ Solution 1: Enable "Nesting" (Standard Fix)

If you haven't already, you must tell Proxmox to allow this container to run other containers inside it.

1.  🛑 **Stop the LXC container:** `pct stop <ID>` (or use the GUI).
2.  🖥️ **Go to the Proxmox Web GUI.**
3.  📦 **Select your LXC container.**
4.  ⚙️ **Go to Options -> Features.**
5.  ☑️ **Check the box for Nesting.**
6.  🔑 *(Optional but recommended)* **Check keyctl** if available (helps with older Docker versions).
7.  🚀 **Start the container** and try running Docker again.

Project URL: https://github.com/ksginfrasolutions/open-observe-syslog-ng
