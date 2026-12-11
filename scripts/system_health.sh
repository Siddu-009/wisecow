
#!/usr/bin/env bash

# System Health Monitoring Script
# Alerts when CPU, memory or disk usage exceeds 80%.

set -u

THRESHOLD=80

echo "======================================"
echo "       SYSTEM HEALTH REPORT"
echo "======================================"
echo "Date: $(date)"
echo "Hostname: $(hostname)"
echo

# CPU usage
CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | cut -d. -f1)
CPU_USAGE=$((100 - ${CPU_IDLE:-0}))

echo "CPU Usage: ${CPU_USAGE}%"

if [ "$CPU_USAGE" -ge "$THRESHOLD" ]; then
    echo "ALERT: High CPU usage!"
fi

echo

# Memory usage
MEMORY_USAGE=$(free | awk '/Mem:/ {printf "%.0f", ($3/$2)*100}')

echo "Memory Usage: ${MEMORY_USAGE}%"

if [ "$MEMORY_USAGE" -ge "$THRESHOLD" ]; then
    echo "ALERT: High memory usage!"
fi

echo

# Disk usage
echo "Disk Usage:"

df -hP | awk 'NR>1 {
    usage=$5
    gsub("%", "", usage)
    printf "%s: %s%%\n", $6, usage

    if (usage >= 80) {
        printf "ALERT: High disk usage on %s!\n", $6
    }
}'

echo

# Top 5 processes by CPU usage
echo "Top 5 Processes by CPU Usage:"

ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6

echo
echo "======================================"
echo "       HEALTH CHECK COMPLETED"
echo "======================================"
