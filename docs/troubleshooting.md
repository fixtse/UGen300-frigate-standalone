# Troubleshooting

## UGen300 Is Not Discovered

Check the host first:

```bash
lsusb -d 0b05:1d6f
hailortcli scan
hailortcli fw-control identify
```

The UGen300 has no `/dev/h1x-0` or `/dev/hailo0` node. A working USB-capable HailoRT 5.3 installation reports a device such as `usb/001:005`. If `lsusb` sees it but `hailortcli scan` does not, reinstall the ASUS UGen300 USB driver/firmware bundle.

## Container Cannot Open the UGen300

Symptoms usually mention `EPERM`, permission denied, or HailoRT failing to create a device.

Try these in order:

1. Run `make check-host` on the server.
2. Confirm [compose.yaml](../compose.yaml) mounts `/dev/bus/usb` and includes `device_cgroup_rules: ["c 189:* rmw"]`.
3. Run `docker compose exec frigate-h10 hailortcli scan`; it must report a `usb/` device.
4. Confirm the image contains the USB-capable HailoRT package from the UGen300 driver bundle.
5. If host `hailortcli` works only under `sudo`, repair the UGen300 udev rule.
6. Temporarily test `privileged: true` on the failing service. If that fixes it, inspect the bind mount, cgroup rule, and udev permissions rather than leaving privileged mode enabled.

## Missing HailoRT Package Files

Run:

```bash
make check-packages
```

Both service build contexts need:

```text
hailort_5.3.0_amd64.deb
hailort-5.3.0-cp311-cp311-linux_x86_64.whl
hailort-5.3.0-cp313-cp313-linux_x86_64.whl
```

The files must be committed so the GitHub Actions image build can access them.

## Python Wheel Mismatch

The expected HailoRT wheel is `cp311`, matching Python 3.11. If the base image changes Python versions, the wheel install will fail. Keep the current base images for the first milestone.

## Frigate Uses Old HailoRT CLI

The upstream Frigate image includes `/usr/local/bin/hailortcli` from HailoRT 4.x, and `/usr/local/bin` appears before `/usr/bin` in `PATH`. The Frigate Dockerfile removes that stale binary and symlinks `/usr/local/bin/hailortcli` to the HailoRT 5.3.0 CLI installed by the `.deb` package.

Verify the rebuilt image with:

```bash
sudo docker exec frigate-h10 sh -c 'hailortcli --version && hailortcli fw-control identify'
```

Expected version is `5.3.0` and expected architecture is `HAILO10H`.

## Frigate API Returns 500 During Startup

If `/api/version` returns nginx `500` and logs show auth upstream failures for `127.0.0.1:5001`, check whether Frigate is blocked probing an unreachable RTSP URL. Test the RTSP URL from the Pi before enabling the camera in Frigate.

If logs show `KeyError: 'FRIGATE_CAMERA_RTSP_URL'`, recreate the container instead of only restarting it:

```bash
sudo docker compose --env-file .env -f compose.yaml up -d --force-recreate frigate-h10
```

`docker compose restart` does not inject newly added environment variables into an existing container.

## Frigate 0.18 Config Migration Fails

Frigate 0.18 removes the old `ui.date_format` and `ui.time_format` config keys. If config migration fails on startup, remove those keys from `config/frigate/config.yml`, then recreate the container.

## Frigate Patch Fails During Build

The patch has been checked against Frigate 0.18.0-beta3. If you change `FRIGATE_IMAGE` again, the target detector plugin may have changed and the patch can fail intentionally. Re-test and update [services/frigate-h10/hailo10h_patch.py](../services/frigate-h10/hailo10h_patch.py) before upgrading Frigate.

## VLM Build Cannot Clone Upstream

The VLM Dockerfile fetches the upstream app at build time. If the server has no internet access, clone `mikehailodev/hailo-vlm-addon` separately and adjust the Dockerfile to copy local app files instead.

## RTSP Stream Is Blank

1. Test the RTSP URL from the server with `ffprobe`, `ffmpeg`, or VLC.
2. Prefer TCP RTSP transport where possible.
3. Check camera credentials and stream path.
4. Inspect logs with `make logs`.

## Frigate and VLM Cannot Run Together

Frigate must use the patched detector code with `params.group_id = "SHARED"`. Confirm the Frigate image was rebuilt after patch changes:

```bash
docker compose --env-file .env -f compose.yaml build --no-cache frigate-h10
```

Then start both services and inspect logs:

```bash
make up
make logs
```
