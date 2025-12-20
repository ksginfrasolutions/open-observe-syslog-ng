#!/bin/bash

# Log Generator Script - Sends syslog messages to port 514

# Configuration
SYSLOG_HOST="${SYSLOG_HOST:-localhost}"
SYSLOG_PORT="${SYSLOG_PORT:-514}"
INTERVAL="${INTERVAL:-2}"  # seconds between messages

# Sample log messages - Network Device Syslog
LOG_MESSAGES=(
  "%LINK-3-UPDOWN: Interface GigabitEthernet0/0/1, changed state to up"
  "%LINK-3-UPDOWN: Interface GigabitEthernet0/0/2, changed state to down"
  "%SYS-5-CONFIG_I: Configured from console by admin on vty0"
  "%OSPF-5-ADJCHG: Process 1, Nbr 10.0.0.1 on GigabitEthernet0/0/1 from FULL to DOWN, Neighbor Down: Dead timer expired"
  "%BGP-3-NOTIFICATION: sent to neighbor 10.0.1.1 1/2 (peer deconfigured)"
  "%STP-6-PORT_STATE: Port GigabitEthernet1/0/1 instance 1 moving to forwarding state"
  "%VLAN-3-VLAN_ERROR: Invalid VLAN ID 5000 specified"
  "%MAC_MOVE-3-CONFLICT: MAC address 00:11:22:33:44:55 detected on GigabitEthernet0/0/1 and GigabitEthernet0/0/2"
  "%LINEPROTO-5-UPDOWN: Line protocol on Interface Serial0/0/0, changed state to up"
  "%SECURITY-4-AUTH_FAILED: Authentication failed for user 'admin' via SSH from 192.168.1.100"
  "%SNMP-3-AUTHFAIL: SNMP authentication failure from IP 10.0.0.50"
  "%PLATFORM-2-MOD_STATUS: Module 2 is online (Linecard: IOS 15.x)"
  "%STANDBY-3-STATECHANGE: Hot Standby Protocol transition: Group 1 state is Active"
  "%DL_SWITCH-5-UPDOWN: IP routing on interface VLAN 100, changed to up"
  "%HA_EM-5-RUN: HA_EM: process started successfully"
  "%CRYPTO-6-CRYPTO_ENGINE: Crypto Engine (active) Mode Status: initialized"
  "%IP_SLB-3-SESSION_LIMIT: Maximum sessions limit reached (1000/1000)"
  "%ETHER-4-BAD_FCS: Bad FCS on Ethernet3/1 from Port-channel1"
  "%SW_DAI-4-INVALID_ARP: Invalid ARP packet from 192.168.1.200 (00:1a:2b:3c:4d:5e) on port GigabitEthernet1/0/5"
  "%PS-3-PS_INVALID: Power supply 1 has failed, switching to backup"
  "%TEMP-4-OVER_THRESHOLD: Temperature sensor 2 reading is 85°C (threshold: 80°C)"
  "%LICENSE-3-LICENSE_EXPIRED: License for feature 'Advanced Routing' expired"
  "%RELOAD-3-RELOAD_INITIATED: Reload initiated by admin"
  "%INTERFACE-3-UPDOWN: Interface Port-channel1, changed state to down"
  "%ACL-3-DENY: 10 packets denied by ACL 101 from 203.0.113.50 to 192.168.1.0"
)

# Device types for realistic hostnames
DEVICE_TYPES=("Switch" "Router" "Firewall" "WLC" "ASR" "Nexus")
DEVICE_IDS=(1 2 5 10 15 20)

# Network device IP ranges (simulating different network segments)
DEVICE_IP_RANGES=(
  "10.0.0"
  "10.0.1"
  "10.1.0"
  "192.168.0"
  "192.168.1"
  "172.16.0"
)

# Function to generate random device IP
generate_device_ip() {
  local range=${DEVICE_IP_RANGES[$RANDOM % ${#DEVICE_IP_RANGES[@]}]}
  local octet=$((RANDOM % 255 + 1))
  echo "${range}.${octet}"
}

# Facilities for network devices (mostly local0-local7)
FACILITIES=("local0" "local1" "local2" "local3" "local4" "local5" "local6")
SEVERITIES=("info" "notice" "warning" "err" "crit")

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
  local hostname=$3
  local device_ip=$4
  local message=$5
  
  # Calculate priority (facility * 8 + severity)
  local facility_code=$(get_facility_code "$facility")
  local severity_code=$(get_severity_code "$severity")
  local priority=$((facility_code + severity_code))
  
  # Format syslog message (RFC3164) - Network device style with device IP
  local timestamp=$(date '+%b %d %H:%M:%S')
  local syslog_msg="<${priority}>${timestamp} ${hostname}(${device_ip}) $message"
  
  # Send via netcat (UDP)
  echo "$syslog_msg" | nc -u -w1 "$SYSLOG_HOST" "$SYSLOG_PORT" 2>/dev/null
  
  if [ $? -eq 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✓ Sent ($facility.$severity): $hostname($device_ip) - $message"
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
  
  # Generate realistic device hostname
  device_type=${DEVICE_TYPES[$RANDOM % ${#DEVICE_TYPES[@]}]}
  device_id=${DEVICE_IDS[$RANDOM % ${#DEVICE_IDS[@]}]}
  hostname="${device_type}-${device_id}"
  device_ip=$(generate_device_ip)
  
  # Send the log
  send_syslog "$facility" "$severity" "$hostname" "$device_ip" "$message"
  
  # Wait before sending next message
  sleep "$INTERVAL"
done
