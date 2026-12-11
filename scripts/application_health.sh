
#!/usr/bin/env bash

# Application Health Monitoring Script

URL="${1:-}"

if [ -z "$URL" ]; then
    echo "Usage: bash application_health.sh <URL>"
    exit 1
fi

echo "======================================"
echo "     APPLICATION HEALTH CHECK"
echo "======================================"

echo "Application URL: $URL"

HTTP_STATUS=$(curl -k -L -s -o /dev/null \
    -w "%{http_code}" \
    --connect-timeout 5 \
    --max-time 10 \
    -H "Host: wisecow.local" \
    "$URL")

if [[ "$HTTP_STATUS" =~ ^[0-9]{3}$ ]] &&
   [ "$HTTP_STATUS" -ge 200 ] &&
   [ "$HTTP_STATUS" -lt 400 ]; then
    echo "HTTP Status: $HTTP_STATUS"
    echo "Application Status: UP"
    exit 0
else
    echo "HTTP Status: ${HTTP_STATUS:-000}"
    echo "Application Status: DOWN"
    exit 1
fi
