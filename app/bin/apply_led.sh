#!/bin/bash
# AsustorControl LED Control Script
# Reads wizard settings and applies LED configuration.

set -e

# 载入安装时写入的机型特定 env（如 AS6404T 的 wizard_led_disk_count=4）。
# 该文件不存在时忽略，保持对其他机型的向后兼容。
if [ -f /etc/asustor-control/asustor-control.env ]; then
    # shellcheck disable=SC1091
    . /etc/asustor-control/asustor-control.env
fi

echo "AsustorControl: Applying LED settings..."

# ============================================================
# Find LED paths
# ============================================================

# The it87 driver exposes LEDs via /sys/class/leds/
# and blink control via hwmon gpled* files

find_gpled_blink() {
    ls /sys/devices/platform/asustor_it87.*/hwmon/hwmon*/gpled1_blink 2>/dev/null | head -1
}

find_gpled_blink_freq() {
    ls /sys/devices/platform/asustor_it87.*/hwmon/hwmon*/gpled1_blink_freq 2>/dev/null | head -1
}

GPLED_BLINK=$(find_gpled_blink)
GPLED_FREQ=$(find_gpled_blink_freq)

echo "  gpled1_blink: ${GPLED_BLINK:-not found}"
echo "  gpled1_blink_freq: ${GPLED_FREQ:-not found}"

# ============================================================
# Helper to set LED brightness
# ============================================================
set_led() {
    local name="$1"
    local value="$2"
    local led_path="/sys/class/leds/${name}/brightness"
    if [ -f "$led_path" ]; then
        echo "$value" > "$led_path" && echo "  LED $name = $value"
    else
        echo "  LED $name not found at $led_path"
    fi
}

set_led_trigger() {
    local name="$1"
    local trigger="$2"
    local trig_path="/sys/class/leds/${name}/trigger"
    if [ -f "$trig_path" ]; then
        echo "$trigger" > "$trig_path" && echo "  LED $name trigger = $trigger"
    else
        echo "  LED trigger $name not found"
    fi
}

# ============================================================
# Green status LED (the blinking one)
# ============================================================
if [ "${wizard_led_green_status:-true}" = "true" ]; then
    # Stop blinking, set always on
    if [ -n "$GPLED_BLINK" ]; then
        # Disable hardware blink on the green status GPIO
        # On AS6604T, green status is GPIO 47
        echo 0 > "$GPLED_BLINK" 2>/dev/null || true
        echo "  Stopped green status LED blinking via gpled1_blink"
    fi
    if [ -n "$GPLED_FREQ" ]; then
        # Set frequency mode 11 = always on
        echo 11 > "$GPLED_FREQ" 2>/dev/null || true
    fi
    # Also set via LED class
    set_led "green:status" 1
else
    # Restore blinking on GPIO 47
    if [ -n "$GPLED_BLINK" ]; then
        echo 47 > "$GPLED_BLINK" 2>/dev/null || true
    fi
    set_led "green:status" 0
fi

# ============================================================
# Blue power LED
# ============================================================
case "${wizard_led_power_blue:-on}" in
    on)  set_led "blue:power" 1 ;;
    off) set_led "blue:power" 0 ;;
esac

# ============================================================
# Green USB LED
# ============================================================
case "${wizard_led_usb_green:-off}" in
    on)  
        set_led_trigger "green:usb" "none"
        set_led "green:usb" 1 
        ;;
    off) 
        set_led_trigger "green:usb" "none"
        set_led "green:usb" 0 
        ;;
    usb-activity) 
        set_led_trigger "green:usb" "usb-host"
        ;;
esac

# ============================================================
# Blue LAN LED
# ============================================================
case "${wizard_led_lan_blue:-on}" in
    on)
        set_led_trigger "blue:lan" "none"
        set_led "blue:lan" 1
        ;;
    off)
        set_led_trigger "blue:lan" "none"
        set_led "blue:lan" 0
        ;;
    link)
        # Try to find network interface for link trigger
        local net_trigger=""
        for iface in /sys/class/net/eth*; do
            if [ -d "$iface" ]; then
                local ifname=$(basename "$iface")
                # Kernel netdev LED trigger naming: <driver>-<instance>:<port>:link
                # Try common patterns
                for pattern in "r8169" "igc" "e1000e" "tg3"; do
                    if grep -q "$pattern" "/sys/class/leds/blue:lan/trigger" 2>/dev/null; then
                        net_trigger=$(grep -o "${pattern}[^]]*link" "/sys/class/leds/blue:lan/trigger" 2>/dev/null | head -1)
                        break 2
                    fi
                done
            fi
        done
        if [ -n "$net_trigger" ]; then
            set_led_trigger "blue:lan" "$net_trigger"
        else
            set_led "blue:lan" 1
            echo "  Could not find net link trigger, defaulting to on"
        fi
        ;;
esac

# ============================================================
# Green disk LEDs
# ============================================================
# disk_count: 实际盘位数，默认 6（兼容 AS66/AS67/AS54 等机型）。
# AS6404T 为 4 盘位，安装流程会按机型写入 wizard_led_disk_count=4，
# 避免访问不存在的 disk5/disk6 LED 节点。
DISK_COUNT="${wizard_led_disk_count:-6}"
case "${wizard_led_disk_green:-off}" in
    on)
        for i in $(seq 1 "$DISK_COUNT"); do
            set_led "disk${i}:green" 1 2>/dev/null || true
        done
        ;;
    off)
        for i in $(seq 1 "$DISK_COUNT"); do
            set_led "disk${i}:green" 0 2>/dev/null || true
        done
        ;;
esac

# ============================================================
# Also handle red status LED (turn off for normal operation)
# ============================================================
set_led "red:status" 0 2>/dev/null || true

echo "AsustorControl: LED configuration complete."
