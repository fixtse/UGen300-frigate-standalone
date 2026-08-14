#!/usr/bin/env bash
set -euo pipefail

ok() { printf 'OK: %s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

arch="$(uname -m)"
if [[ "$arch" == "x86_64" || "$arch" == "amd64" ]]; then
  ok "AMD64 host detected ($arch)"
else
  fail "This UGen300 configuration expects an AMD64 host; got $arch"
fi

if [[ -r /etc/os-release ]]; then
  . /etc/os-release
  ok "OS: ${PRETTY_NAME:-unknown}"
fi

if command -v docker >/dev/null 2>&1; then
  ok "docker found: $(docker --version)"
else
  fail "docker is not installed"
fi

if docker compose version >/dev/null 2>&1; then
  ok "docker compose found: $(docker compose version --short)"
else
  fail "docker compose plugin is not available"
fi

if command -v lsusb >/dev/null 2>&1; then
  ok "lsusb found"
else
  fail "lsusb is not installed; install the usbutils package"
fi

hailo_usb_id="${HAILO_USB_ID:-0b05:1d6f}"
usb_line="$(lsusb -d "$hailo_usb_id" | head -n 1 || true)"
if [[ -n "$usb_line" ]]; then
  ok "UGen300 found: $usb_line"
else
  fail "UGen300 USB ID $hailo_usb_id not found; verify its cable, USB mode, and ASUS USB driver/firmware installation"
fi

if [[ -d /dev/bus/usb ]]; then
  ok "/dev/bus/usb is available for the container bind mount"
else
  fail "/dev/bus/usb is missing"
fi

if command -v hailortcli >/dev/null 2>&1; then
  ok "hailortcli found"
  if ! hailort_scan="$(hailortcli scan)"; then
    fail "hailortcli scan failed"
  fi
  printf '%s\n' "$hailort_scan"
  if grep -q 'usb/' <<<"$hailort_scan"; then
    ok "HailoRT discovered a USB transport"
  else
    fail "hailortcli scan did not report a usb/ device; install the UGen300 USB-capable HailoRT package"
  fi
  hailortcli fw-control identify || fail "hailortcli identify failed"
else
  fail "hailortcli not found; install the ASUS UGen300 Linux driver package on the host"
fi

if compgen -G '/dev/video*' >/dev/null; then
  ok "Video devices: $(ls /dev/video* | tr '\n' ' ')"
else
  warn "No /dev/video* devices found; RTSP cameras do not need this"
fi
