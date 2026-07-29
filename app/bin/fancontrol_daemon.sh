#!/bin/bash
# AsustorControl Fan Control Daemon
# This script reads wizard settings from environment variables
# and runs the adaptive fan control loop.

set -e

# ============================================================
# Configuration from wizard (with defaults)
# ============================================================
TARGET_TEMP="${wizard_fan_target_temp:-50}"
MIN_PWM="${wizard_fan_min_pwm:-60}"
MAX_PWM="${wizard_fan_max_pwm:-255}"
HDD_THRESHOLD="${wizard_fan_hdd_threshold:-40}"
SYS_THRESHOLD="${wizard_fan_target_temp:-50}"
FREQUENCY="${wizard_fan_check_interval:-10}"
RATIO_SYS_TO_HDD=12
DEBUG=1

echo "AsustorControl Fan Daemon starting..."
echo "  Target temp: ${TARGET_TEMP}°C"
echo "  Min PWM: ${MIN_PWM}"
echo "  Max PWM: ${MAX_PWM}"
echo "  HDD threshold: ${HDD_THRESHOLD}°C"
echo "  Check interval: ${FREQUENCY}s"

# ============================================================
# Detect hwmon paths
# ============================================================
find_hwmon_it87() {
    for hw in /sys/class/hwmon/hwmon*; do
        if [ -f "$hw/name" ] && grep -qi "it87\|it86" "$hw/name" 2>/dev/null; then
            echo "$hw"
            return 0
        fi
    done
    # fallback: try platform path
    local plat=$(ls -d /sys/devices/platform/asustor_it87.*/hwmon/hwmon* 2>/dev/null | head -1)
    if [ -n "$plat" ]; then
        echo "$plat"
        return 0
    fi
    return 1
}

find_hwmon_coretemp() {
    for hw in /sys/class/hwmon/hwmon*; do
        if [ -f "$hw/name" ] && grep -qi "coretemp" "$hw/name" 2>/dev/null; then
            echo "$hw"
            return 0
        fi
    done
    return 1
}

find_hwmon_acpi() {
    for hw in /sys/class/hwmon/hwmon*; do
        if [ -f "$hw/name" ] && grep -qi "acpitz" "$hw/name" 2>/dev/null; then
            echo "$hw"
            return 0
        fi
    done
    # try thermal_zone
    local tz=$(ls -d /sys/class/hwmon/hwmon*/device/thermal_zone 2>/dev/null | head -1)
    if [ -n "$tz" ]; then
        dirname "$tz"
        return 0
    fi
    return 1
}

HW_IT87=$(find_hwmon_it87)
HW_CORE=$(find_hwmon_coretemp)
HW_ACPI=$(find_hwmon_acpi)

if [ -z "$HW_IT87" ]; then
    echo "ERROR: IT87 hwmon not found. Is the driver loaded?"
    echo "Try: modprobe asustor_it87"
    exit 1
fi

echo "  IT87 hwmon: $HW_IT87"
echo "  Coretemp hwmon: ${HW_CORE:-N/A}"
echo "  ACPI hwmon: ${HW_ACPI:-N/A}"

PWM_PATH="$HW_IT87/pwm1"
FAN_INPUT="$HW_IT87/fan1_input"

# Verify PWM control exists
if [ ! -f "$PWM_PATH" ]; then
    echo "ERROR: PWM control not found at $PWM_PATH"
    exit 1
fi

# ============================================================
# Helper functions
# ============================================================

set_fan_speed() {
    local pwm=$1
    # Clamp
    [ "$pwm" -lt 0 ] && pwm=0
    [ "$pwm" -gt 255 ] && pwm=255
    echo "$pwm" > "$PWM_PATH"
}

get_fan_rpm() {
    [ -f "$FAN_INPUT" ] && cat "$FAN_INPUT" || echo "0"
}

get_sys_temp() {
    local cpu_temp=0
    local acpi_temp=0

    if [ -n "$HW_CORE" ] && [ -f "$HW_CORE/temp1_input" ]; then
        cpu_temp=$(cat "$HW_CORE/temp1_input" 2>/dev/null || echo 0)
        cpu_temp=$((cpu_temp / 1000))
    fi

    if [ -n "$HW_ACPI" ] && [ -f "$HW_ACPI/temp1_input" ]; then
        acpi_temp=$(cat "$HW_ACPI/temp1_input" 2>/dev/null || echo 0)
        acpi_temp=$((acpi_temp / 1000))
    fi

    # Use the higher of the two
    if [ "$cpu_temp" -gt "$acpi_temp" ]; then
        echo "$cpu_temp"
    else
        echo "$acpi_temp"
    fi
}

get_hdd_temp() {
    local max_temp=0
    for disk in /dev/sd[a-z]; do
        [ -e "$disk" ] || continue
        local bn=$(basename "$disk")
        local rot="/sys/block/${bn}/queue/rotational"
        # Skip SSDs (rotational=0)
        if [ -f "$rot" ] && [ "$(cat "$rot")" = "0" ]; then
            continue
        fi
        local temp=$(smartctl -A "$disk" 2>/dev/null | grep -i "Temperature" | awk '{print $10}' | head -1)
        if [ -n "$temp" ] && [ "$temp" -gt "$max_temp" ]; then
            max_temp=$temp
        fi
    done
    echo "$max_temp"
}

# ============================================================
# PWM calculation (temperature-difference squared algorithm)
# ============================================================

map_sys_temp() {
    local sys_temp=$1
    local desired=0
    if [ "$sys_temp" -le "$SYS_THRESHOLD" ]; then
        desired=$MIN_PWM
    else
        local delta=$((sys_temp - SYS_THRESHOLD))
        delta=$((delta / 2))
        desired=$((MIN_PWM + delta * delta))
    fi
    [ "$desired" -gt "$MAX_PWM" ] && desired=$MAX_PWM
    echo "$desired"
}

map_hdd_temp() {
    local hdd_temp=$1
    local desired=0
    if [ "$hdd_temp" -le "$HDD_THRESHOLD" ]; then
        desired=$MIN_PWM
    else
        local delta=$((hdd_temp - HDD_THRESHOLD))
        desired=$((MIN_PWM + delta * delta))
    fi
    [ "$desired" -gt "$MAX_PWM" ] && desired=$MAX_PWM
    echo "$desired"
}

# ============================================================
# Main loop
# ============================================================

sys_temp=$(get_sys_temp)
hdd_temp=$(get_hdd_temp)

echo "Initial temps - System: ${sys_temp}°C, HDD: ${hdd_temp}°C"

sys_pwm=$(map_sys_temp "$sys_temp")
hdd_pwm=$(map_hdd_temp "$hdd_temp")

if [ "$hdd_pwm" -gt "$sys_pwm" ]; then
    desired_pwm=$hdd_pwm
else
    desired_pwm=$sys_pwm
fi

last_pwm=$desired_pwm
last_sys_temp=$sys_temp
last_hdd_temp=$hdd_temp

echo "Initial PWM: $desired_pwm (sys_pwm=$sys_pwm, hdd_pwm=$hdd_pwm)"
set_fan_speed "$desired_pwm"

cycles=$RATIO_SYS_TO_HDD

while true; do
    sys_temp=$(get_sys_temp)

    # Read HDD temps less frequently
    if [ "$cycles" -le 1 ]; then
        hdd_temp=$(get_hdd_temp)
        cycles=$RATIO_SYS_TO_HDD
    else
        cycles=$((cycles - 1))
    fi

    sys_pwm=$(map_sys_temp "$sys_temp")
    hdd_pwm=$(map_hdd_temp "$hdd_temp")

    if [ "$hdd_pwm" -gt "$sys_pwm" ]; then
        desired_pwm=$hdd_pwm
    else
        desired_pwm=$sys_pwm
    fi

    # Increase: immediate response
    if [ "$desired_pwm" -gt "$last_pwm" ]; then
        rpm=$(get_fan_rpm)
        echo "[$(date +%H:%M:%S)] FAN UP: sys=${sys_temp}°C hdd=${hdd_temp}°C rpm=$rpm pwm=$desired_pwm"
        set_fan_speed "$desired_pwm"
        last_pwm=$desired_pwm
        last_sys_temp=$sys_temp
        last_hdd_temp=$hdd_temp
    fi

    # Decrease: add hysteresis (2°C for HDD, 4°C for system)
    if [ "$desired_pwm" -lt "$last_pwm" ]; then
        hdd_delta=$((last_hdd_temp - hdd_temp))
        sys_delta=$((last_sys_temp - sys_temp))
        if [ "$hdd_delta" -gt 2 ] || [ "$sys_delta" -gt 4 ]; then
            rpm=$(get_fan_rpm)
            echo "[$(date +%H:%M:%S)] FAN DOWN: sys=${sys_temp}°C hdd=${hdd_temp}°C rpm=$rpm pwm=$desired_pwm"
            set_fan_speed "$desired_pwm"
            last_pwm=$desired_pwm
            last_sys_temp=$sys_temp
            last_hdd_temp=$hdd_temp
        fi
    fi

    sleep "$FREQUENCY"
done
