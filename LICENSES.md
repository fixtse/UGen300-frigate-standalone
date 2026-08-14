# Licenses and Upstream Attribution

This standalone scaffold composes two community projects into an AMD64 deployment for the ASUS UGen300 USB accelerator:

- Frigate Hailo-10H add-on: https://github.com/mikehailodev/frigate-hass-addons-h10
- Hailo VLM add-on: https://github.com/mikehailodev/hailo-vlm-addon
- Frigate: https://github.com/blakeblackshear/frigate

The upstream Hailo-10H add-on repository is MIT licensed. Preserve its license when copying files from it into this project.

See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for the HailoRT SDK notice.

HailoRT `.deb` and `.whl` packages are included for the container builds. Obtain them from the appropriate Hailo distribution channel and confirm that your use complies with their license terms.

Container images built by this repository include files installed from those HailoRT packages. Before publishing an image publicly, the publisher must confirm that the applicable ASUS/Hailo license permits redistribution in container images.
