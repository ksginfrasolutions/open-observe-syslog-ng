#!/bin/bash

# Log Generator Script - Sends syslog messages to port 514

# Configuration
SYSLOG_HOST="${SYSLOG_HOST:-localhost}"
SYSLOG_PORT="${SYSLOG_PORT:-514}"
INTERVAL="${INTERVAL:-2}"  # seconds between messages

# Sample log messages
LOG_MESSAGES=(
  "User login successful from 192.168.1.100"
  "Database connection established"
  "API request processed: GET /api/users"
  "Cache hit ratio: 85%"
  "Scheduled backup completed successfully"
  "Memory usage: 2.4GB / 8GB"
  "Failed login attempt from 10.0.0.50"
  "Service health check: OK"
  "New session created: session_id=abc123"
  "Transaction completed: txn_id=TX789456"
  "File uploaded: document.pdf (2.4MB)"
  "Email notification sent to user@example.com"
  "Configuration reloaded"
  "Network latency: 45ms"
  "Certificate expiring in 30 days"
)

# Facilities and severities
FACILITIES=("user" "daemon" "local0" "local1" "local2" "local3" "local4")
SEVERITIES=("info" "notice" "warning" "err")

echo "=========================================="
echo "Syslog Log Generator"
echo "=========================================="
echo "Target: $SYSLOG_HOST:$SYSLOG_PORT"
echo "Interval: ${INTERVAL}s between messages"
echo "Press Ctrl+C to stop"
echo "=========================================="
echo ""

# Counter
count=0

# Function to get facility code
get_facility_code() {
  case "$1" in
    user) echo 8 ;;
    daemon) echo 24 ;;
    local0) echo 128 ;;
    local1) echo 136 ;;
    local2) echo 144 ;;
    local3) echo 152 ;;
    local4) echo 160 ;;
    *) echo 8 ;;
  esac
}

# Function to get severity code
get_severity_code() {
  case "$1" in
    info) echo 6 ;;
    notice) echo 5 ;;
    warning) echo 4 ;;
    err) echo 3 ;;
    *) echo 6 ;;
  esac
}

# Function to send syslog message
send_syslog() {
  local facility=$1
  local severity=$2
  local message=$3
  
  # Calculate priority (facility * 8 + severity)
  local facility_code=$(get_facility_code "$facility")
  local severity_code=$(get_severity_code "$severity")
  local priority=$((facility_code + severity_code))
  
  # Format syslog message (RFC3164)
  local timestamp=$(date '+%b %d %H:%M:%S')
  local hostname=$(hostname)
  local syslog_msg="<${priority}>${timestamp} ${hostname} log_generator: $message"
  
  # Send via netcat (UDP)
  echo "$syslog_msg" | nc -u -w1 "$SYSLOG_HOST" "$SYSLOG_PORT" 2>/dev/null
  
  if [ $? -eq 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✓ Sent ($facility.$severity): $message"
  else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✗ Failed to send message"
  fi
}

# Infinite loop to generate logs
while true; do
  count=$((count + 1))
  
  # Pick random facility, severity, and message
  facility=${FACILITIES[$RANDOM % ${#FACILITIES[@]}]}
  severity=${SEVERITIES[$RANDOM % ${#SEVERITIES[@]}]}
  message=${LOG_MESSAGES[$RANDOM % ${#LOG_MESSAGES[@]}]}
  
  # Add count to message for uniqueness
  message="[$count] $message"
  
  # Send the log
  send_syslog "$facility" "$severity" "$message"
  
  # Wait before sending next message
  sleep "$INTERVAL"
done
