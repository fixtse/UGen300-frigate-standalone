#!/usr/bin/env python3
"""Teach the upstream VLM add-on to report libusb Hailo devices correctly."""

import os
from pathlib import Path


APP_DIR = Path(os.environ.get("HAILO_VLM_APP_DIR", "/opt/hailo_vlm"))


def replace_once(path: Path, old: str, new: str, description: str) -> None:
    source = path.read_text()
    if source.count(old) != 1:
        raise RuntimeError(
            f"Expected exactly one {description} in {path}, found {source.count(old)}"
        )
    path.write_text(source.replace(old, new))


replace_once(
    APP_DIR / "run.sh",
    """# Check for Hailo device
if [ -e /dev/hailo0 ]; then
    echo "✓ Hailo device found at /dev/hailo0"
    # Test open() access (Hailo driver uses ioctl, not read, so dd won't work)
    if python3 -c "open('/dev/hailo0','rb').close()" 2>/dev/null; then
        echo "✓ Hailo device is accessible"
    else
        echo "✗ Hailo device exists but CANNOT be opened (EPERM)"
        echo "  Disable Protection Mode in the add-on Info tab and restart"
    fi
else
    echo "⚠ WARNING: No Hailo device found at /dev/hailo0"
    echo "  The add-on will start in demo mode without AI inference."
fi
""",
    """# Check for either a kernel-backed PCIe device or a libusb UGen300.
HAILO_DEVICE_FOUND=false
if [ -e /dev/hailo0 ]; then
    echo "✓ Hailo PCIe device found at /dev/hailo0"
    if python3 -c "open('/dev/hailo0','rb').close()" 2>/dev/null; then
        echo "✓ Hailo device is accessible"
        HAILO_DEVICE_FOUND=true
    else
        echo "✗ Hailo device exists but cannot be opened"
    fi
elif hailortcli scan 2>/dev/null | grep -q 'usb/'; then
    echo "✓ Hailo USB device found through libusb"
    HAILO_DEVICE_FOUND=true
else
    echo "⚠ WARNING: No Hailo PCIe or USB device found"
    echo "  The add-on will start in demo mode without AI inference."
fi
export HAILO_DEVICE_FOUND
""",
    "Hailo device diagnostic block",
)

replace_once(
    APP_DIR / "server.py",
    '"hailo_device": os.path.exists("/dev/hailo0"),',
    '"hailo_device": os.environ.get("HAILO_DEVICE_FOUND") == "true" '
    'or os.path.exists("/dev/hailo0"),',
    "Hailo status expression",
)

print("Patched VLM add-on for UGen300/libusb device discovery")
