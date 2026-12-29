# Deployment & Setup Guide

This guide covers four supported workflows: local Docker development, hardware-free simulation/rehearsal, isolated VLA training, and live deployment on the Jetson Orin Nano.

---

## 1. Local ROS 2 Jazzy Development (Docker)

Prerequisites: `git` and Docker (Linux Engine + compose plugin, or Windows Docker Desktop with WSL 2 backend). On Windows, clone inside WSL (`~/limo-edge-ai-robotics`) for fast bind-mount builds.

```bash
cp .env.example .env
# Edit .env if connecting to a physical robot (ROS_DOMAIN_ID, ROBOT_HOST)

docker compose build dev                          # First build: ~5 min, ~4 GB
docker compose run --rm dev colcon build          # Builds all 17 ROS 2 packages in ros2_ws/src/
docker compose run --rm dev bash -c "colcon test && colcon test-result --verbose"
docker compose run --rm pytest                    # Runs Python package suites on Jazzy versions
```

To launch the mock robot stack instead of real hardware:

```bash
docker compose run --rm mock
# Optional failure injection:
docker compose run --rm -e SCENARIO=failed_pick mock
```

To check the `COLCON_IGNORE` layout invariant manually inside the container:

```bash
docker compose run --rm dev src/numbat/tools/ci/check_colcon_layout.sh
```

For WSL2 mirrored networking and RViz/rqt tips, see [`dev-setup.md`](dev-setup.md).

---

## 2. Hardware-Free Python & Mission Control Rehearsal

Run configuration validation and lightweight Python tests without Docker:

```bash
pip install -e "config[test]" -e "bench[test]" -e "laptop[speech]"
python -m numbat_config
pytest config/tests bench/tests laptop/tests perception/detection_eval/tests vla/policy/tests tools/tests -p no:cacheprovider
```

Rehearse the full **Mission Control** web interface with the built-in fake robot backend:

```bash
python -m numbat_laptop.demo --fake
# Open http://127.0.0.1:8765 (use --no-whisper if microphone / faster-whisper is unavailable)
```

---

## 3. Hardware-Free Live Navigation E2E Simulator

Run the live navigation stack (`tools/live_nav/`) against the synthetic arena simulator inside `numbat-dev:jazzy`:

```bash
# Automated 9-test end-to-end suite (mapping, 5 AprilTags, 6 items, goals, box docking, E-STOP, home)
bash tools/live_nav/sim_up.sh --e2e

# Interactive simulator dashboard
bash tools/live_nav/sim_up.sh
```

---

## 4. Isolated VLA Environment (`uv`)

PyTorch and LeRobot stay outside the ROS 2 image. Use the locked `uv` project in `vla/env/train/`:

```bash
# CPU-only (CI / smoke tests)
uv sync --frozen --extra cpu --project vla/env/train
uv run --frozen --no-sync --project vla/env/train python vla/env/smoke.py --json smoke-cpu.json

# CUDA 12.6 workstation
uv sync --frozen --extra cu126 --project vla/env/train
```

See [`vla/env/README.md`](../vla/env/README.md) for export scripts (`export_act_onnx.py`, `export_smolvla_onnx.py`).

---

## 5. On-Jetson Live Deployment

> **Safety prerequisite:** Keep the robot on flat floor space with the arm stowed and one operator next to the physical power switch (hardware E-STOP). Never use `sudo` inside the robot workspace container.

### Step A — Environment Variables (optional overrides)

`tools/live_nav/jetson_up.sh` supports portable overrides with defaults matching the original Jetson layout:

| Variable | Default | Purpose |
|---|---|---|
| `ROBOT_HOME` | `/home/agilex` | Host home directory mounted into the container |
| `MODEL_DIR` | `$ROBOT_HOME/numbat_models` | Directory storing ONNX / TensorRT `.engine` files |
| `LOG_DIR` | `$ROBOT_HOME/friday-logs/live-dash` | Runtime log directory |
| `ROS_DOMAIN_ID` | `2` | Must match the running `numbat-drivers` container |
| `CONTAINER_IMAGE` | `limo-lab:jazzy-cam` | Jetson ROS 2 Jazzy container image |
| `NUMBAT_SCAN_YAW_DEG` | `-9.3` | LiDAR wall-normal calibration offset (degrees) |
| `ONNX_URL` | Original release asset URL | Override URL if self-hosting `yolo26n-seg-opt_480x640_std.onnx` |

### Step B — Start Live Navigation + TensorRT FP16 YOLO (`:8888` / `:8895`)

With `numbat-drivers` already running on the Jetson:

```bash
bash tools/live_nav/jetson_up.sh
# Verify health:
curl -fsS http://127.0.0.1:8895/health
curl -fsS http://127.0.0.1:8888/state | head -c 300
```

If `trtexec` and the `.engine` file are missing, `jetson_up.sh` automatically builds the TensorRT FP16 engine via `tools/build_trt_engine.sh` or falls back to CPU ONNX inside the container.

### Step C — Start Robot Agent (`:8893`) & VLA Server (`:8892`)

On the Jetson (alongside the VLA dashboard/policy server serving `:8892` / `:5571`):

```bash
python3 tools/demo/robot_agent.py            # Add --no-depth or --no-tegrastats if unavailable
```

### Step D — Connect Operator Laptop Mission Control (`:8765`)

On the laptop (microphone access requires `localhost` or HTTPS):

```bash
export ROBOT_HOST=<jetson-lan-ip>
python -m numbat_laptop.demo --robot "$ROBOT_HOST"
# Open http://127.0.0.1:8765
```

For quick remote phone access to the standalone control page (Cloudflare quick tunnel + QR code + self-signed TLS fallback), see `laptop/README.md`.

### Operational Tip — Optional GPU-Laptop Policy Server Fallback

When testing larger VLA checkpoints that exceed the Jetson 8 GB RAM envelope alongside navigation, run `numbat-vla-policy` on a CUDA laptop and point the robot's `numbat_vla_adapter` over LAN TCP. See [`vla/policy/README.md`](../vla/policy/README.md).
