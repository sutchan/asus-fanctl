#!/bin/bash
# AsustorControl CGI Entry Point
# Provides a web dashboard for fan/led status and manual control

BASE_PATH="/var/apps/AsustorControl/target/www"
URI_NO_QUERY="${REQUEST_URI%%\?*}"
REL_PATH="/"

case "$URI_NO_QUERY" in
    *index.cgi*)
        REL_PATH="${URI_NO_QUERY#*index.cgi}"
        ;;
esac

if [ -z "$REL_PATH" ] || [ "$REL_PATH" = "/" ]; then
    REL_PATH="/index.html"
fi

TARGET_FILE="${BASE_PATH}${REL_PATH}"

# Security: prevent directory traversal
if echo "$TARGET_FILE" | grep -q '\.\.'; then
    echo "Status: 400 Bad Request"
    echo "Content-Type: text/plain; charset=utf-8"
    echo ""
    echo "Bad Request"
    exit 0
fi

# Handle API calls
if echo "$REL_PATH" | grep -q "^/api/"; then
    case "$REL_PATH" in
        /api/status)
            echo "Content-Type: application/json; charset=utf-8"
            echo ""
            # Collect status info
            FAN_RPM="N/A"
            FAN_PWM="N/A"
            SYS_TEMP="N/A"
            
            # Find it87 hwmon
            for hw in /sys/class/hwmon/hwmon*; do
                if [ -f "$hw/name" ] && grep -qi "it87\|it86" "$hw/name" 2>/dev/null; then
                    [ -f "$hw/fan1_input" ] && FAN_RPM=$(cat "$hw/fan1_input")
                    [ -f "$hw/pwm1" ] && FAN_PWM=$(cat "$hw/pwm1")
                    break
                fi
            done
            
            # CPU temp
            for hw in /sys/class/hwmon/hwmon*; do
                if [ -f "$hw/name" ] && grep -qi "coretemp" "$hw/name" 2>/dev/null; then
                    [ -f "$hw/temp1_input" ] && SYS_TEMP=$(( $(cat "$hw/temp1_input") / 1000 ))
                    break
                fi
            done
            
            echo "{"
            echo "  \"fan_rpm\": \"$FAN_RPM\","
            echo "  \"fan_pwm\": \"$FAN_PWM\","
            echo "  \"sys_temp\": \"$SYS_TEMP\""
            echo "}"
            ;;
        /api/leds)
            echo "Content-Type: application/json; charset=utf-8"
            echo ""
            echo "{"
            echo "  \"leds\": ["
            local first=true
            for led in /sys/class/leds/*/brightness; do
                local dir=$(dirname "$led")
                local name=$(basename "$dir")
                local val=$(cat "$led" 2>/dev/null || echo "0")
                [ "$first" = true ] || echo ","
                echo -n "    {\"name\": \"$name\", \"brightness\": $val}"
                first=false
            done
            echo ""
            echo "  ]"
            echo "}"
            ;;
        *)
            echo "Status: 404 Not Found"
            echo "Content-Type: application/json; charset=utf-8"
            echo ""
            echo '{"error": "API endpoint not found"}'
            ;;
    esac
    exit 0
fi

# Serve static files
if [ ! -f "$TARGET_FILE" ]; then
    echo "Status: 404 Not Found"
    echo "Content-Type: text/plain; charset=utf-8"
    echo ""
    echo "404 Not Found"
    exit 0
fi

# Set MIME type
case "${TARGET_FILE##*.}" in
    html|htm) mime="text/html; charset=utf-8" ;;
    css) mime="text/css; charset=utf-8" ;;
    js) mime="application/javascript; charset=utf-8" ;;
    png) mime="image/png" ;;
    jpg|jpeg) mime="image/jpeg" ;;
    svg) mime="image/svg+xml" ;;
    *) mime="application/octet-stream" ;;
esac

echo "Content-Type: $mime"
echo ""
cat "$TARGET_FILE"
