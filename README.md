# DR-VF-01 LTE Fence Cloud PoC

[![CI](https://github.com/JavierAndresMunozAriza/dr-vf-01-lte-fence-cloud-poc/actions/workflows/ci.yml/badge.svg)](https://github.com/JavierAndresMunozAriza/dr-vf-01-lte-fence-cloud-poc/actions/workflows/ci.yml)
[![RTOS](https://img.shields.io/badge/RTOS-Zephyr-orange.svg)](https://zephyrproject.org)
[![SDK](https://img.shields.io/badge/nRF_Connect_SDK-v3.4.1-blue.svg)](https://docs.nordicsemi.com)
[![Board](https://img.shields.io/badge/board-Thingy:91_X_(nRF9151)-lightgrey.svg)](https://www.nordicsemi.com/Products/Development-hardware/Nordic-Thingy-91-X)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)

**A research repository on the Nordic Thingy:91 X: the virtual fence is drawn on a web map, travels through nRF Cloud over LTE-M and is enforced by a modular Zephyr firmware on the collar. It grows commit by commit toward the final product.**

This is step 3 (PoC-3) of [DR-VF-01](https://github.com/JavierAndresMunozAriza/Proyecto-DR-VF-01), a virtual-fencing collar for cattle. Steps 1 and 2 stay frozen as snapshots of their own milestones, each with the evidence of its own firmware:

| Step | Repository | What it proves |
| :--- | :--- | :--- |
| 1 | [dr-vf-01-geofence-alert-demo](https://github.com/JavierAndresMunozAriza/dr-vf-01-geofence-alert-demo) | Pure-C geofence engine and RGB alert on a simulated walk |
| 2 | [dr-vf-01-gnss-geofence-poc](https://github.com/JavierAndresMunozAriza/dr-vf-01-gnss-geofence-poc) | Real GNSS, a fence around the first fix, measured outdoors, Engineering Report |
| 3 | this repository | The fence arrives from the cloud; the firmware is split into modules |

## Status (read this first)

This repository is a work in progress. Only what is marked as verified has run on hardware.

| Item | State |
| :--- | :--- |
| Host tests (9 pure-C modules, 3.8 million randomized engine cases, ASan and UBSan, 19 portal tests) | Passing, run by CI on every push |
| `./build.sh` and `./build.sh cloud` compile | Verified (the cloud image is 255 KB) |
| Offline firmware on the board: state machine, demo mode (button 1) | **Verified on the board, 2026-11-28.** The demo walk goes from 22 m inside to 10 m outside and back; `geofence_check()` takes about 275 µs with the 4-vertex demo fence |
| Real GNSS fix with the modular firmware, outdoors | **Not verified yet** (the step-2 firmware was verified outdoors; this refactor was not) |
| nRF Cloud link over LTE-M, fence download, telemetry | **Never run** on the board or against a cloud account |
| Field plan and what each test must answer | [docs/PRUEBAS_LTE.md](docs/PRUEBAS_LTE.md) |

Nothing here is a measured result of the final collar, which uses another MCU, receiver and antenna.

## What is new compared with step 2

- **Modular application.** `main.c` only calls `app_run()`; the loop, fix handling, demo, LED and cloud sync live in separate files.
- **Finer state machine.** `SEARCHING` is split into `NO_FENCE` and `WAIT_FIX`; the other states are `MONITORING`, `FIX_LOST`, `FAULT` and `DEMO`, as a pure function tested on the host.
- **Fence from the cloud.** `fence_codec` defines and validates the binary blob (CRC32, simple polygons only, up to 128 vertices); `fence_manager` is the only writer of the active fence and persists it through the `fence_store` port (settings/NVS on the board).
- **Cloud behind a port.** `cloud.h` is the only interface the application sees; `cloud_nrfcloud.c` implements it with nRF Cloud CoAP, and `cloud_sync.c` runs the worker thread (poll the device shadow, report the fence it applied, send telemetry). The final board needs another adapter behind the same port.
- **Telemetry on change.** `telemetry` builds the JSON and decides when to send (state change, fence change, heartbeat), because the free plan has a message quota.
- **Fence portal.** `tools/fence_portal/` is a small local web app: draw the polygon on a map, check it with the same codec, and send it to the device shadow.

## Layout

```
src/geofence      pure-C engine (ray casting, distance to the edge), no SDK dependency
src/fence_codec   blob format and validation, with vectors shared by C and Python
src/fence_manager the only writer of the active fence
src/telemetry     JSON and send policy
src/app           state machine and application loop
src/cloud         nRF Cloud CoAP adapter and worker thread
src/gnss, led, button, storage, timing   Zephyr adapters (board only)
tools/fence_portal  web portal that draws and sends the fence
docs/             field test plan and fence protocol (in Spanish)
```

## Build and test

Host tests need only `gcc`, `make` and `python3`:

```bash
make test         # unit tests of the pure-C modules
make stress       # about 3.8 million randomized engine cases
make sanitize     # engine, codec and fence manager under ASan and UBSan
make portal-test  # Python tests of the portal and its codec
```

The firmware needs an nRF Connect SDK v3.4.1 shell (set `NCS_SHELL` to a wrapper that runs a command inside one). The path must not contain spaces:

```bash
./build.sh              # offline build
./build.sh cloud        # build with the nRF Cloud link (overlay-cloud.conf)
./build.sh flash        # flash over USB-C (MCUboot)
./build.sh flash-cloud
```

The application log is on the board's first virtual serial port at 115200 baud.

## Roadmap

- Verify the fix outdoors with the modular firmware.
- Create the nRF Cloud account, read its real limits, and measure the data and messages one poll costs, to fit the 10 MB of the bundled SIM.
- First run of the cloud build, with the results recorded in `docs/`.
- Confirm on the board that the boot log and the nRF Cloud shadow show `0.3.0-cloud` (implemented, compiled, not yet flashed).

## License

[MIT](LICENSE)
