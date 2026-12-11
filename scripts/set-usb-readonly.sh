#!/bin/sh
# Linux: make USB drives read-only as soon as they are plugged in, and not mounted automatically.
# Usage:
#   chmod +x set-usb-readonly.sh
#   sudo ./set-usb-readonly.sh [--undo]
set -e
rule=/etc/udev/rules.d/99-usb-readonly.rules

if [ "$1" = --undo ]; then
    rm -f "$rule"
else
    echo 'ACTION=="add", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", SUBSYSTEMS=="usb", ENV{UDISKS_AUTO}="0", RUN+="/usr/sbin/blockdev --setro /dev/%k"' > "$rule"
fi

udevadm control --reload-rules
