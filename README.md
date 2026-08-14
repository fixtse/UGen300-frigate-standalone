# Standalone Hailo-10H Frigate + VLM for ASUS UGen300 USB

This repo is a standalone Docker Compose scaffold for running these workloads on an AMD64 Linux server with an ASUS UGen300 USB Hailo-10H accelerator:

- Frigate 0.18.0-beta3 with separate `hailo8l` and `hailo10h` detector plugins.
- Hailo VLM Chat as a separate web/API service.
- MQTT integration back to Home Assistant running on another machine.

It is based on research from:

- https://community.hailo.ai/t/hailo-10h-on-home-assistant-edge-ai-home-automation/19082
- https://github.com/mikehailodev/frigate-hass-addons-h10
- https://github.com/mikehailodev/hailo-vlm-addon

## Credits

This standalone project builds on community work by [mikehailodev/frigate-hass-addons-h10](https://github.com/mikehailodev/frigate-hass-addons-h10), [mikehailodev/hailo-vlm-addon](https://github.com/mikehailodev/hailo-vlm-addon), and the upstream [Frigate](https://github.com/blakeblackshear/frigate) project.

See [LICENSES.md](LICENSES.md) for attribution and licensing notes.

## Target Architecture

```text
Cameras -> AMD64 server + UGen300 USB Hailo-10H
             |-- Frigate H10 container -> MQTT -> Home Assistant host
             |-- Hailo VLM Chat container -> http://<server>:8099
```

The image now exposes both `hailo8l` and `hailo10h` detector types. Use `hailo10h` on Hailo-10H hardware and keep `hailo8l` for Hailo-8L systems.

## Current Tested State

The original scaffold was tested on Raspberry Pi PCIe hardware. This branch adapts it for an AMD64 server and a UGen300, which HailoRT discovers through `libusb` as `usb/<bus>:<device>` rather than through `/dev/h1x-0`.

Verified so far:

- The target server is x86_64 and exposes the UGen300 as USB ID `0b05:1d6f`.
- HailoRT 5.3.0 reports `usb/009:006`, firmware 5.3.0, and architecture `HAILO10H` on the target server.
- Compose expansion, shell syntax, GitHub Actions syntax, Dockerfile build checks, and the VLM patch have passed locally.
- A full image build and live Frigate/VLM test remain pending after the HailoRT package files are added.

Frigate 0.18.0 is currently a beta. Back up `config/frigate/config.yml` and `frigate.db` before starting this image against an existing Frigate data directory so upstream config and database migrations can be rolled back if needed.

## Frigate 0.18.0 Beta 3 Upgrade Notes

This image uses the upstream `v0.18.0-beta3` release. Beta 3 adds security fixes for auth listener validation, motion-search camera authorization, and a regular-expression denial-of-service issue. It also fixes runtime/profile persistence, ONVIF PTZ behavior, motion-search filters, and several Frigate UI issues.

The 0.18 upgrade still includes breaking changes that may require attention after the automatic configuration migration:

- FFmpeg is now version 8. Update go2rtc hardware-accelerated transcode settings if applicable.
- Snapshot files are clean WebP images; annotated JPEG files and `snapshots.clean_copy` are no longer stored on disk.
- Zones and masks now use `enabled` and `friendly_name` fields.
- The `genai` configuration supports multiple providers and roles.
- `sync_recordings`, `timelapse_args`, `ui.date_format`, and `ui.time_format` have been removed.

Review the upstream [Frigate 0.18.0 Beta 3 release notes](https://github.com/blakeblackshear/frigate/releases/tag/v0.18.0-beta3) and take a backup before upgrading a production installation.

The VLM service still needs a real camera source and a VLM HEF model before it can do useful image-language inference.

## Published Images

This repository publishes AMD64 images to GitHub Container Registry:

- `ghcr.io/fixtse/ugen300-frigate-h10`
- `ghcr.io/fixtse/ugen300-hailo-vlm`

Images built from `main` receive `main`, `latest`, and commit-SHA tags. A Git tag such as `v1.0.0` also produces `v1.0.0`, `1.0.0`, and `1.0` image tags.

To use the published images on the server, set these values in `.env`:

```dotenv
FRIGATE_CONTAINER_IMAGE=ghcr.io/fixtse/ugen300-frigate-h10:latest
VLM_CONTAINER_IMAGE=ghcr.io/fixtse/ugen300-hailo-vlm:latest
```

Then pull and start without a local build:

```bash
docker compose --env-file .env -f compose.yaml pull
docker compose --env-file .env -f compose.yaml up -d --no-build
```

After the first publication, set both GHCR packages to **Public** in the GitHub package settings so the server can pull without authentication. Alternatively, log in with a token that has `read:packages`.

## Publishing with GitHub Actions

The release workflow is [`.github/workflows/publish-images.yml`](.github/workflows/publish-images.yml). It runs the AMD64 builds on GitHub-hosted runners using the HailoRT packages committed under each service's `packages` directory.

Before publishing, commit these files:

```text
services/frigate-h10/packages/hailort_5.3.0_amd64.deb
services/frigate-h10/packages/hailort-5.3.0-cp311-cp311-linux_x86_64.whl
services/hailo-vlm/packages/hailort_5.3.0_amd64.deb
services/hailo-vlm/packages/hailort-5.3.0-cp313-cp313-linux_x86_64.whl
```

Pushes to `main`, version tags, and manual workflow dispatches publish both images. GitHub's automatically provided `GITHUB_TOKEN` is used for GHCR, so no registry password needs to be stored.

The workflow pins the VLM add-on source commit so published builds are reproducible and the build-time patch cannot silently receive incompatible upstream code.

The HailoRT packages and resulting container images contain proprietary runtime software. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) and confirm that your ASUS/Hailo license permits public redistribution.

## Original Docker Hub Image

The upstream project published an ARM64/PCIe Frigate image on Docker Hub:

- Repository: `msorenss79/hailo-frigate-h10`
- Tags: `0.18.0-beta3`, `latest`, `0.18.0-beta2`, `0.18.0-beta1`, `0.17.2`, `local`
- Link: https://hub.docker.com/r/msorenss79/hailo-frigate-h10

The `latest` tag currently points at the 0.18.0-beta3 image. Use the versioned tag if you want an explicit beta pin, or `0.17.2` if you need the previous Frigate release.

Pull it with:

```bash
docker pull msorenss79/hailo-frigate-h10:0.18.0-beta3
```

The following is shown only to document the upstream project's ARM64 image; do not use it for the UGen300 AMD64 build:

```yaml
frigate:
   image: msorenss79/hailo-frigate-h10:0.18.0-beta3
   pull_policy: always
   platform: linux/arm64
```

The published image is built for Raspberry Pi / ARM64 PCIe hosts and is not suitable for this AMD64/USB configuration. Build the local image as shown below.

## Quick Start

1. Install the ASUS UGen300 5.3.0 Linux driver/runtime for AMD64 and verify it on the host. See [docs/host-setup.md](docs/host-setup.md).
2. Copy the editable local configuration files:

```bash
cp .env.example .env
cp config/frigate/config.yml.example config/frigate/config.yml
cp config/vlm/options.json.example config/vlm/options.json
```

3. Place the required HailoRT package files in the service package directories:
   - `services/frigate-h10/packages/`: `hailort_5.3.0_amd64.deb` and `hailort-5.3.0-cp311-cp311-linux_x86_64.whl`
   - `services/hailo-vlm/packages/`: `hailort_5.3.0_amd64.deb` and `hailort-5.3.0-cp313-cp313-linux_x86_64.whl`
4. Adjust `.env`, `config/frigate/config.yml`, and `config/vlm/options.json`. These local files are ignored by git. Put camera credentials only in `.env`.
5. Place a Hailo-10H VLM HEF model, for example `Qwen2-VL-2B-Instruct.hef`, in `models/vlm/`. See [docs/vlm.md](docs/vlm.md).
6. Run the checks:

```bash
make check-host
make check-packages
```

7. Build and start:

```bash
make build
make up
make logs
```

Frigate will be available on `http://<server>:5000` by default. Hailo VLM Chat will be available on `http://<server>:8099`.

## Camera Configuration

Copy [config/frigate/config.yml.example](config/frigate/config.yml.example) to `config/frigate/config.yml` and adjust it for your camera. The generated `config/frigate/config.yml` is ignored by git. The RTSP URL is read from the `FRIGATE_CAMERA_RTSP_URL` environment variable so credentials stay in `.env`.

```yaml
cameras:
   camera_1:
      enabled: true
      ffmpeg:
         inputs:
            - path: "{FRIGATE_CAMERA_RTSP_URL}"
               roles:
                  - detect
                  - record
      detect:
         enabled: true
         width: 1280
         height: 720
         fps: 5
```

Set the actual URL in `.env`:

```dotenv
FRIGATE_CAMERA_RTSP_URL=rtsp://<url-encoded-user>:<url-encoded-password>@<camera-ip>:554/<stream>
```

If your username or password contains special URL characters, URL-encode them before putting them in the RTSP URL. For example, `@` becomes `%40`. Set `detect.width` and `detect.height` to match the stream you use.

Useful common RTSP paths to try if the current one fails:

```text
/stream1
/stream2
/live/ch0
/live/ch1
/h264Preview_01_main
/h264Preview_01_sub
```

Example retention for a one-camera setup:

```yaml
record:
   enabled: true
   detections:
      pre_capture: 5
      post_capture: 5
      retain:
         days: 1
         mode: active_objects

snapshots:
   enabled: true
   timestamp: true
   bounding_box: true
   crop: false
   retain:
      default: 1
      objects:
         person: 1
         car: 1
```

After changing `.env`, recreate Frigate so Compose injects the new environment variable:

```bash
sudo docker compose --env-file .env -f compose.yaml up -d --force-recreate frigate-h10
```

Then check:

```bash
curl http://127.0.0.1:5000/api/version
sudo docker compose --env-file .env -f compose.yaml ps frigate-h10
```

## Hailo Frigate Details

Use `hailo10h` on Hailo-10H hardware:

```yaml
detectors:
   hailo10h:
      type: hailo10h
      device: USB
```

The image now keeps the upstream `hailo8l` detector for Hailo-8L systems and generates a separate `hailo10h` detector plugin for Hailo-10H systems during the Docker build.

The patch does three concrete things:

- It preserves the upstream `hailo8l` detector type instead of overloading it for Hailo-10H.
- It generates a sibling `hailo10h` detector plugin that registers as its own Frigate detector type.
- It sets `params.group_id = "SHARED"` in both Hailo detector plugins so Frigate and VLM can use the accelerator at the same time.

The Frigate image also removes the old `/usr/local/bin/hailortcli` from the upstream base image and links it to the HailoRT 5.3.0 CLI installed from the local `.deb`. Verify with:

```bash
sudo docker exec frigate-h10 sh -c 'hailortcli --version && hailortcli fw-control identify'
```

Expected output includes `HailoRT-CLI version 5.3.0` and `Device Architecture: HAILO10H`.

## Required HailoRT Packages

The Dockerfiles expect these files across the two service package directories:

```text
hailort_5.3.0_amd64.deb
hailort-5.3.0-cp311-cp311-linux_x86_64.whl
hailort-5.3.0-cp313-cp313-linux_x86_64.whl
```

Use the USB-capable packages supplied with the ASUS UGen300 Linux driver. Commit the `.deb` in both service package folders, the `cp311` wheel in the Frigate package folder, and the `cp313` wheel in the VLM package folder. A generic PCIe-only HailoRT build will not discover the USB device.

## Important Files

- [compose.yaml](compose.yaml) - Docker Compose deployment for both services.
- [services/frigate-h10/Dockerfile](services/frigate-h10/Dockerfile) - Frigate image with HailoRT 5.3.0 package replacement.
- [services/frigate-h10/hailo10h_patch.py](services/frigate-h10/hailo10h_patch.py) - Build-time patch script that preserves `hailo8l`, creates `hailo10h`, and enables shared Hailo access.
- [services/hailo-vlm/Dockerfile](services/hailo-vlm/Dockerfile) - VLM image that pulls the upstream app files at build time.
- [services/hailo-vlm/ugen300_patch.py](services/hailo-vlm/ugen300_patch.py) - Makes the VLM status and startup diagnostics recognize HailoRT USB devices.
- [config/frigate/config.yml.example](config/frigate/config.yml.example) - Frigate config template.
- [config/vlm/options.json.example](config/vlm/options.json.example) - VLM options template.

## Notes

The first milestone is to reproduce the community add-on runtime outside Home Assistant Supervisor. After that works, upgrading Frigate or HailoRT should be handled separately and tested carefully.
