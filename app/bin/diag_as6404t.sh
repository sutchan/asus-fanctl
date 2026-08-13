#!/bin/bash
# app/bin/diag_as6404t.sh v1.3.2
# AsustorControl AS6404T Diagnostic Script
#
# Purpose:
#   Collect hardware identification data from an ASUSTOR AS6404T
#   (Apollo Lake / Celeron J3455) running FnOS, so the driver DMI
#   match and GPIO/LED layout can be verified and finalized.
#
#   The driver currently ships an EXPERIMENTAL placeholder for AS6404T
#   (DMI "Insyde"/"Apollolake", reusing the AS61xx GPIO table). This
#   script gathers the ground-truth needed to replace the placeholder.
#
# Usage:
#   sudo bash diag_as6404t.sh
#   # or pipe to a file: sudo bash diag_as6404t.sh > diag.txt 2>&1
#
# No modifications are made to the system; this script is read-only.

echo "============================================================"
echo " AsustorControl AS6404T Diagnostics"
echo " $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo
echo "--------------------- DMI identity ---------------------"
if command -v dmidecode >/dev/null 2>&1; then
    echo "system-manufacturer : $(dmidecode -s system-manufacturer 2>/dev/null)"
    echo "system-product-name  : $(dmidecode -s system-product-name 2>/dev/null)"
    echo "system-product-sku   : $(dmidecode -s system-product-sku 2>/dev/null)"
    echo "baseboard-product    : $(dmidecode -s baseboard-product-name 2>/dev/null)"
else
    echo "dmidecode: NOT AVAILABLE"
fi

echo
echo "--------------------- PCI / SMBus / SuperIO ------------"
if command -v lspci >/dev/null 2>&1; then
    lspci -nn | grep -iE "SMBus|LPC|Super|ITE" || echo "(no SMBus/LPC/SuperIO/ITE devices matched)"
else
    echo "lspci: NOT AVAILABLE"
fi

echo
echo "--------------------- hwmon devices --------------------"
if [ -d /sys/class/hwmon ]; then
    find /sys/class/hwmon -name "name" -exec sh -c 'echo "$1: $(cat "$1")"' _ {} \;
else
    echo "/sys/class/hwmon: NOT PRESENT"
fi

echo
echo "--------------------- it87 / asustor modules -----------"
for m in it87 asustor asustor_it87 asustor_gpio_it87 gpio_ich gpio_pch; do
    if grep -q "^$m " /proc/modules 2>/dev/null; then
        echo "module $m: LOADED"
    else
        echo "module $m: not loaded"
    fi
done

echo
echo "--------------------- GPIO controllers -----------------"
if command -v gpioinfo >/dev/null 2>&1; then
    gpioinfo 2>/dev/null | head -40
else
    echo "gpioinfo: NOT AVAILABLE"
fi

echo
echo "--------------------- LED sysfs ------------------------"
if [ -d /sys/class/leds ]; then
    ls -1 /sys/class/leds 2>/dev/null || echo "(no leds listed)"
    # 自动统计 asustor 磁盘 LED 数量，辅助确认 AS6404T 的盘位（应为 4）。
    _disk_leds=$(ls -1 /sys/class/leds 2>/dev/null | grep -cE 'disk[0-9]+:green' || true)
    echo "asustor disk-green LED count: ${_disk_leds:-0} (AS6404T expected: 4)"
else
    echo "/sys/class/leds: NOT PRESENT"
fi

echo
echo "--------------------- it87 gpled nodes -----------------"
# gpled*_blink / gpled*_blink_freq 用于 LED 闪烁控制，AS6404T 需确认其存在。
_gpled=$(find /sys/devices/platform/asustor_it87.*/hwmon -name 'gpled*_blink' 2>/dev/null | head -20)
if [ -n "$_gpled" ]; then
    echo "$_gpled"
else
    echo "(no asustor_it87 gpled_blink nodes found; LED blink control may be unavailable)"
fi

echo
echo "============================================================"
echo " End of diagnostics. Please attach this output."
echo " This data finalizes the AS6404T DMI match and GPIO/LED table"
echo " (currently EXPERIMENTAL, reusing AS61xx layout)."
echo "============================================================"
