# Host Setup: AMD64 Linux and UGen300 USB

The target is an AMD64 Linux server with Docker Compose and an ASUS UGen300 USB Hailo-10H. The UGen300 does not expose `/dev/h1x-0`; HailoRT 5.3 uses `libusb` and reports an identifier such as `usb/001:005`.

## Install the UGen300 runtime

Download and install the ASUS **UGen300 USB AI Accelerator driver for x86-based Linux**, version 5.3.0. Use the USB driver bundle rather than the normal PCIe driver. Its installer provides the device firmware/loader, udev rules, USB-enabled HailoRT runtime, and `hailortcli`.

Install basic host tools if needed:

```bash
sudo apt update
sudo apt install docker.io docker-compose-plugin usbutils
```

Reconnect the UGen300 after installing its driver, then verify all three checks:

```bash
lsusb -d 0b05:1d6f
hailortcli scan
hailortcli fw-control identify
```

Expected results include the ASUS USB ID `0b05:1d6f`, a HailoRT device ID beginning with `usb/`, and `Device Architecture: HAILO10H`. You can run the repository check with `make check-host`.

## HailoRT package files

The container builds need USB-capable AMD64 HailoRT 5.3.0 packages:

```text
services/frigate-h10/packages/hailort_5.3.0_amd64.deb
services/frigate-h10/packages/hailort-5.3.0-cp311-cp311-linux_x86_64.whl
services/hailo-vlm/packages/hailort_5.3.0_amd64.deb
services/hailo-vlm/packages/hailort-5.3.0-cp313-cp313-linux_x86_64.whl
```

Package filenames vary in some ASUS bundles. If yours differ, set `HAILORT_DEB`, `FRIGATE_HAILORT_WHEEL`, and `VLM_HAILORT_WHEEL` in `.env` to the exact filenames. The Python ABI must still match each container: CPython 3.11 for Frigate and CPython 3.13 for VLM.

Run `make check-packages` before building.

## Docker USB access

[compose.yaml](../compose.yaml) bind-mounts `/dev/bus/usb` into both services and grants cgroup access to USB character devices (`major 189`). Binding the whole USB bus keeps a re-enumerated UGen300 visible if its device number changes.

The host's UGen300 udev rule must allow access to USB ID `0b05:1d6f`. If host `hailortcli` works only with `sudo`, fix the ASUS udev installation before starting Docker.

Only use `privileged: true` as a temporary diagnostic. The provided bind mount and cgroup rule should be sufficient.
