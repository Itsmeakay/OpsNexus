

#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# OpsNexus - Linux Server Health Check
# Version: 1.0
# Purpose: Read-only server health monitoring
# ==========================================

# Check operating system
if [[ ! -r /etc/os-release || ! -r /proc/meminfo ]]; then
    echo "ERROR: This script requires a Linux system."
    exit 1
fi

source /etc/os-release

echo "=========================================="
echo "         OpsNexus Server Health"
echo "=========================================="

# 1. Hostname
echo
echo "[1] HOSTNAME"
hostname

# 2. Operating System
echo
echo "[2] OPERATING SYSTEM"
echo "${PRETTY_NAME:-Unknown}"

# 3. Uptime
echo
echo "[3] SYSTEM UPTIME"
uptime -p 2>/dev/null || uptime

# 4. CPU information

# 4. CPU information
echo
echo "[4] CPU INFORMATION"

echo "CPU Cores: $(nproc)"

CPU_MODEL=$(grep -m 1 "model name" /proc/cpuinfo | cut -d ':' -f 2- | xargs || true)
echo "CPU Model: ${CPU_MODEL:-Unknown}"

read_cpu_stats() {
    awk '/^cpu / {
        idle = $5
        total = 0

        for (i = 2; i <= NF; i++) {
            total += $i
        }

        print total, idle
    }' /proc/stat
}

CPU_BEFORE=$(read_cpu_stats)
sleep 1
CPU_AFTER=$(read_cpu_stats)

read -r TOTAL_BEFORE IDLE_BEFORE <<< "$CPU_BEFORE"
read -r TOTAL_AFTER IDLE_AFTER <<< "$CPU_AFTER"

TOTAL_DIFF=$((TOTAL_AFTER - TOTAL_BEFORE))
IDLE_DIFF=$((IDLE_AFTER - IDLE_BEFORE))

if (( TOTAL_DIFF > 0 )); then
    CPU_USAGE=$(awk -v total="$TOTAL_DIFF" -v idle="$IDLE_DIFF" \
        'BEGIN { printf "%.2f", (total-idle)*100/total }')
    echo "CPU Usage: ${CPU_USAGE}%"
else
    echo "CPU Usage: Unable to calculate"
fi


# 5. Memory information
echo
echo "[5] MEMORY USAGE"
free -h

# 6. Disk usage
echo
echo "[6] DISK USAGE"
df -hP

# 7. Network interfaces
echo
echo "[7] NETWORK INTERFACES"

if command -v ip >/dev/null 2>&1; then
    ip -brief address
else
    echo "ip command not available"
fi

# 8. SSH service status
echo
echo "[8] SSH SERVICE STATUS"

if command -v systemctl >/dev/null 2>&1; then
    if systemctl is-active --quiet ssh; then
        echo "SSH: ACTIVE"
    elif systemctl is-active --quiet sshd; then
        echo "SSH: ACTIVE"
    else
        echo "SSH: NOT ACTIVE OR SERVICE NOT FOUND"
    fi
else
    echo "systemctl not available"
fi

echo
echo "=========================================="
echo "       Health Check Completed"
echo "=========================================="
