# LIMO — Edge-AI Mobile Manipulation

Edge-AI mobile manipulation system on an **AgileX LIMO Pro**, an **Elephant Robotics myCobot 280 M5** 6-DOF arm, and an **NVIDIA Jetson Orin Nano 8 GB** (`15 W` mode). Built over a two-week sprint by a three-person team (*Numbat*, Fall 2026) with all 110 original commits and authorship preserved.

- **Hardware-verified:** on-device TensorRT 8.5 grasping (`ACT-v2` / `SmolVLA-v2`), TensorRT FP16 `yolo26n-seg` (`~42 Hz`), `20 Hz` guarded `myCobot 280 M5` arm control, settling-aware Cartesian release (`3/3` live), offline voice STT/TTS + rule parser, and software/hardware safety interlocks.
- **Operator-supervised:** Mission Control web UI (`:8765`), supervised 360° LiDAR SLAM mapping, and short A* waypoint navigation.
- **Simulation-only / experimental:** AprilTag box docking (`8.7–9.0 cm` in simulation; physical confirmation pending), full ROS 2 `numbat_coordinator` loop (mock/CI only), simulation-trained SmolVLA (`0/38` sim / `0/40` real transfer), and offline compression/pruning suites. A fully autonomous end-to-end sorting mission has **not** yet been validated on physical hardware.

## Project Highlights

| Metric | Result |
|---|---|
| **Sprint & Team** | **2-week implementation sprint**, 3-person engineering team |
| **Evaluation Scale** | **320 physical pick trials** (8 model variants × 40 trials) on Jetson Orin Nano 8 GB |
| **Best Controlled Grasp Rate** | **82.5%** (`33/40`, Wilson 95% CI `[68.1%, 91.3%]`) with `act-v2-baseline` *(fixed-zone, single-object)* |
| **Policy & Perception Latency** | **61 ms** median ACT e2e (`16.4 Hz`) · **22.5–23.5 ms** (`~42 Hz`) TensorRT FP16 `yolo26n-seg` |
| **Concurrent Memory Headroom** | **1.35 GB free RAM** with `act-v2-baseline`, navigation, and perception active concurrently |

**My Contributions (Nazar Mikhin):**
- **ROS 2 arm control:** guarded `20 Hz` `myCobot 280 M5` driver (`numbat_arm_driver`), hardware checks, and settling-aware release fix (`3/3` live).
- **Edge-AI optimization & evaluation:** `vla/optimize/` suite (INT8 PTQ, FFN sensitivity/pruning, teacher-student KD, knob sweeps), Jetson 8 GB memory budget, and 320-trial reports.
- **Perception & voice UX:** ROS 2 `numbat_yolo_seg` node, RGB-D capture/labeling pipeline, YAML voice command parser, offline Piper TTS, and web metrics dashboard.

*(Full team ownership for **Nazar Mikhin**, **Dmytro Yolkin**, and **Maksym Chekhun**: [Individual Contributions & Acknowledgments](#individual-contributions--acknowledgments).)*

---

## Demonstration Video

[![Watch LIMO — Edge-AI Mobile Manipulation Demo (1:15, 1080p)](docs/assets/demo-thumbnail.png)](docs/assets/demo.mp4)

▶ **[Watch / Download Full Demo Video (1:15 · 1080p · Narrated MP4, 13.2 MB)](docs/assets/demo.mp4)** — Covers Jetson Orin Nano 8 GB deployment, LiDAR SLAM + AMCL, TensorRT FP16 YOLO26n-seg (`42 FPS`), A* object approach, wrist-camera ACT grasp, and 320-trial physical evaluation.

### Quick Preview

![Separate hardware demonstrations: autonomous object approach and real-time physical ACT grasp](docs/assets/demo-preview.gif)

*Note: The autonomous object approach and the real-time physical grasp shown above are **separate hardware demonstrations**, not a single continuous end-to-end run.*

---

## Key Features

### Autonomous & Hardware-Verified
- **On-device TensorRT 8.5 grasping (`ACT-v2` & `SmolVLA-v2`):** Evaluated across **320 physical pick trials** (`n = 40` per variant). `act-v2-baseline` achieved **`82.5%` pick success (`33/40`, Wilson 95% CI `[68.1%, 91.3%]`)** at **`~61 ms` e2e `p50` (`16.4 Hz`)** while leaving **`1.35 GB` free RAM** alongside live navigation and perception.
- **Guarded 6-DOF arm control (`numbat_arm_driver` + `numbat_kinematics`):** Non-root serial polling on `myCobot 280 M5` at **`20.00 Hz`**, DH forward kinematics, joint/workspace clamping, and **`10 Hz` `stream_targets` streaming** (`85–89 targets / 10 s`, `0` busy refusals).
- **Real-time instance segmentation (`yolo26n-seg-opt`):** Host TensorRT FP16 inference at **`22.5–23.5 ms/frame` (`~42 Hz`)** (`0.8603` Mask mAP@50 on the cleaned 3,139-frame dataset).
- **Settling-aware Cartesian release (`tools/demo/robot_agent.py`):** Handles myCobot gravity sag (`3.2–4.9°` steady-state error) via `wait_settled(...)` and `carry()` retry; verified **`3/3` live releases** on the first carry attempt.
- **Safety interlocks:** `numbat_chunk_guard` (image-age, obsolete-chunk, and joint-limit rejection — `20/20` stale/obsolete rejected), `SAF-03` heartbeat disconnect pause, physical power switch E-STOP, and web UI `Esc` E-STOP.
- **Offline voice pipeline:** `faster-whisper` STT (`vad_filter=True`, `1.21 s` typical, `p95 ≤ 2.0 s`), deterministic YAML-driven rule parser, and offline Piper TTS feedback.
- **Drop-free 10 Hz kinesthetic hybrid recording:** Collected **330 raw pick episodes** (`297` after `> 45°` spike filtering) with `0` scheduler drops.

### Semi-Autonomous / Operator-Supervised
- **Mission Control web interface (`laptop/numbat_laptop/demo`):** Single-origin laptop dashboard (`:8765`) uniting voice/text commands, automatic-to-manual step handoff (*Run step*, *Mark done*, *Skip*, *Resume automatic*), live telemetry, and unified service logs.
- **Supervised 360° arena SLAM mapping & live A* navigation (`tools/live_nav/`):** Complete 24/24-sector arena maps (`9.83–9.98 m²`), IMU-odom and scan relays with `-9.3°` wall-normal yaw calibration, and supervised `50 cm` / `80 cm` waypoint tests (note residual `9–10.6°` map heading distortion).
- **AprilTag box docking approaches:** Verified in simulation (`8.7–9.0 cm` bumper gap across boxes 1, 2, and 4); physical close-docking confirmation remains pending.

### Experimental / Research
- **Model compression suite (`vla/optimize/`):** Mixed-precision INT8 PTQ, SwiGLU FFN sensitivity scan & structured pruning, teacher-student knowledge distillation (KD vs. no-KD), and flow-step/chunk/async knob sweeps.
- **Full ROS 2 autonomous coordinator (`numbat_coordinator`):** Modular state machine with coverage search (`numbat_search_planner`), target memory, approach planner, and `numbat_station_align` — verified in CI against `numbat_mock`.
- **Simulation-trained SmolVLA policy:** Fast training (`1.09 s/update`) with `0/38` closed-loop sim and `0/40` real transfer (preserved to document the sim-to-real gap).
- **Scripted top-down IK pick/place expert & web arm-jog teleop:** Built and tested in mock/lab; superseded in production data collection by kinesthetic hybrid recording.

---

## System Architecture

```mermaid
flowchart LR
    subgraph Laptop["Operator Laptop"]
        UI["Mission Control (:8765)<br/>Voice · Step Handoff · Telemetry"]
        STT["faster-whisper STT<br/>+ Rule Parser + Piper TTS"]
        UI <--> STT
    end

    subgraph Jetson["NVIDIA Jetson Orin Nano 8 GB (15 W)"]
        NAV["Live SLAM / AMCL / A*<br/>tools/live_nav (:8888)"]
        YOLO["TensorRT FP16 YOLO-seg<br/>jetson_yolo_trt_server (:8895)"]
        VLA["TensorRT 8.5 Policy Server<br/>ACT-v2 / SmolVLA (:8892 / :5571)"]
        AGENT["Robot Agent (:8893)<br/>Release IK · Depth · Tegrastats"]
        ROS["ROS 2 Jazzy Core<br/>drivers · vla_adapter · chunk_guard · arm_driver (20 Hz)"]
        YOLO --> NAV
        VLA --> ROS
        AGENT --> ROS
        NAV --> ROS
    end

    subgraph Robot["Physical Platform"]
        BASE["AgileX LIMO Pro<br/>YDLidar + DaBai RGB-D"]
        ARM["myCobot 280 M5 (6-DOF)<br/>+ Gripper + Wrist Cam"]
    end

    UI <-->|"HTTP Proxy + SAF-03 Heartbeat"| NAV
    UI <-->|"HTTP Proxy"| VLA
    UI <-->|"HTTP Proxy"| AGENT
    ROS --> BASE
    ROS --> ARM
```

Full component diagram, all 17 ROS 2 packages, and capability maturity matrix: [`docs/architecture.md`](docs/architecture.md).  
ROS 2 topic, service, action, and QoS contract: [`docs/topics.md`](docs/topics.md).

---

## Hardware Platform

| Component | Key Specifications |
|---|---|
| **Mobile Base** | AgileX LIMO Pro (`322 × 220 × 550 mm`, `5.6 kg`, differential drive, `0.3 m/s` cap, `12 V 10 Ah` battery) |
| **Robotic Arm** | Elephant Robotics myCobot 280 M5 (`6-DOF`, `280 mm` reach, `250 g` payload incl. gripper, `42 mm` gripper, firmware `7.2`, `/dev/ttyACM0 @ 115200`) |
| **Edge Compute** | NVIDIA Jetson Orin Nano 8 GB (`~7.3 GiB` usable RAM, JetPack 5.1.2 / L4T R35.4.1 / CUDA 11.4 / TensorRT 8.5.2.2, `15 W` mode) |
| **LiDAR** | YDLidar (`0.02–12.0 m`, verified `6.19 Hz`) |
| **Base RGB-D Camera** | Orbbec DaBai DC1 (`640 × 400` depth `0.3–3.0 m`, `14.84 Hz` concurrent) |
| **Wrist Camera** | icSpring ET-S231 USB (`640 × 480` MJPG, `29.80 fps` concurrent) |
| **Arena & Objects** | `3.0 × 3.0 m` walled arena, `50 mm` `tag36h11` AprilTags, 4 classes (`screwdriver`, `eraser`, `glue_stick`, `small_block`) |

Full hardware specs and RAM budget: [`docs/hardware-and-requirements.md`](docs/hardware-and-requirements.md).

---

## Technology Stack

| Layer | Technologies |
|---|---|
| **Robotics Middleware** | ROS 2 Jazzy (`colcon`, FastRTPS), Nav2, SLAM Toolbox, AMCL, `robot_localization`, `apriltag_ros`, `rosbridge_suite` |
| **Manipulation & Learning** | ACT (`51.6 M`, ResNet-18 + CVAE), SmolVLA (`450.1 M`, SmolVLM2 + Flow Expert), LeRobot `0.7.0`, PyTorch, LoRA / QLoRA |
| **Perception** | YOLO26n-seg / YOLO11n-seg, OpenCV, depth-to-3D projection, specimen-level dataset splitting |
| **Edge Optimization** | ONNX, TensorRT `8.5.2.2` (FP16 / hybrid FP32+FP16), structured FFN pruning, INT8 PTQ, teacher-student KD |
| **Voice & Control UI** | `faster-whisper`, offline Piper TTS, Python HTTP server, Cloudflare quick tunnel + QR + self-signed TLS |
| **Tooling, Config & CI** | Docker, `uv` lockfiles, YAML + JSON Schema (`numbat_config`), `pytest`, GitHub Actions, `numbat_bench` (`tegrastats`, Wilson CI) |

---

## AI & Robotics Pipeline

1. **Voice Command Ingestion:** Operator speaks or types a task in Mission Control (`:8765`); `faster-whisper` (`vad_filter=True`) transcribes locally and a YAML-driven rule parser emits validated task/object IDs.
2. **Arena Mapping & Localization:** Supervised 360° scan builds a 2D occupancy grid via SLAM Toolbox using IMU-stabilized odometry and yaw-calibrated LiDAR scans; locking starts AMCL.
3. **Detection & Spatial Memory:** Host TensorRT FP16 `yolo26n-seg` (`~23 ms/frame`) detects floor objects, pairs detections with registered Orbbec depth (falling back to floor-plane projection), and stores target coordinates.
4. **Approach & Pre-Pick Framing:** A* path follower drives toward the target (avoiding walls and remembered items); AprilTag visual alignment targets box stations (`8 cm` bumper gap in simulation).
5. **Closed-Loop Grasping (`ACT-v2` / `SmolVLA-v2`):** Wrist-camera-only TensorRT policy streams action chunks through `numbat_chunk_guard` and `numbat_arm_driver` at `20 Hz` polling / `10 Hz` target streaming.
6. **Secure Grip, Transit & Settling-Aware Release:** Gripper closes, arm returns to safe carry pose, robot transits to the class box, and `robot_agent.py` executes the Cartesian release with `wait_settled(...)` and `carry()` retry.

---

## Edge Deployment & Optimization

Running modern vision-language-action models alongside SLAM, perception, and ROS 2 inside **7.3 GiB shared Jetson memory** drove three core engineering decisions (see [`docs/design-decisions.md`](docs/design-decisions.md)):

1. **Strict ROS 2 / ML Isolation:** Every non-ROS directory carries `COLCON_IGNORE`. Incompatible PyTorch/LeRobot dependencies stay in an isolated `uv` environment (`vla/env/train/uv.lock`), communicating with ROS 2 through `vla/policy/` and `numbat_vla_adapter`.
2. **TensorRT 8.5 Hybrid Precision Compilation:** Splitting SmolVLA into `vision_encoder`, `vlm_prefix` (FP32), and `denoise_step` (FP16) achieved **`8–11×` speedup** over CPU ONNX (`0.0023–0.0034` max parity error) on JetPack 5.1.2.
3. **Right-Sizing & Compression Evaluation:** Comparing unpruned vs. 20% FFN-pruned ACT and SmolVLA (with KD and flow-step sweeps) showed that compact single-pass **`act-v2-baseline` (`206.5 MB`)** outperformed `450 M` SmolVLA on both pick success (`82.5%` vs. `47.5%`) and concurrency (`1.35 GB` free RAM with Nav + YOLO).

| FFN Pruning Sensitivity Curve | Grasp Feasibility Map | Live Web Dashboard |
|---|---|---|
| ![FFN pruning sensitivity curve](reports/assets/78/sensitivity_curve.png) | ![Grasp feasibility combined map](reports/assets/139/feasibility_combined.png) | ![Numbat web dashboard](reports/assets/70/dashboard-desktop.png) |

---

## Measured Performance

Physical pick trials (`n = 40` per variant: `20` glue stick + `20` screwdriver = **320 physical trials**) on **Jetson Orin Nano 8 GB (`15 W` mode)**:

| Model Variant | Glue Stick | Screwdriver | Combined (Wilson 95% CI) | Jetson `p50` / `p99` | Free RAM | Est. Efficiency* |
|---|---:|---:|---:|---:|---|---:|
| **`act-v2-baseline`** | **18/20 (90%)** | **15/20 (75%)** | **33/40 — 82.5%** `[68.1%, 91.3%]` | **`61` / `83 ms`** *(e2e)* | **`1.35 GB`** *(w/ Nav+YOLO)* | **`6.73 picks/Wh`** |
| **`act-v2-pruned20`** | 15/20 (75%) | 11/20 (55%) | 26/40 — 65.0% `[49.5%, 77.9%]` | `58` / `80 ms` *(e2e)* | `1.22 GB` *(w/ Nav+YOLO)* | `5.46 picks/Wh` |
| **`smolvla-v2-5-steps`** | 13/20 (65%) | 6/20 (30%) | 19/40 — 47.5% `[32.9%, 62.5%]` | `306` / `440 ms` | `0.50 GB` *(Nav paused)* | `2.92 picks/Wh` |
| **`smolvla-v2-7-steps`** | 12/20 (60%) | 7/20 (35%) | 19/40 — 47.5% `[32.9%, 62.5%]` | `350` / `470 ms` | `0.48 GB` *(Nav paused)* | `2.70 picks/Wh` |
| **`smolvla-v2-3-steps`** | 11/20 (55%) | 4/20 (20%) | 15/40 — 37.5% `[24.2%, 53.0%]` | `324` / `413 ms` *(e2e)* | `0.48 GB` *(Nav paused)* | `2.51 picks/Wh` |
| **`smolvla-v2-pruned20-kd-5`** | 2/20 (10%) | 1/20 (5%) | 3/40 — 7.5% `[2.6%, 19.9%]` | `310` / `445 ms` | `0.55 GB` *(Nav paused)* | `0.47 picks/Wh` |
| **`smolvla-v2-pruned20-kd-3`** | 1/20 (5%) | 0/20 (0%) | 1/40 — 2.5% `[0.4%, 12.9%]` | `295` / `410 ms` | `0.63 GB` *(Nav paused)* | `0.17 picks/Wh` |
| **Sim-Trained SmolVLA** | 0/20 (0%) | 0/20 (0%) | 0/40 — 0.0% `[0.0%, 8.8%]` | `458–478 ms` | — | — |

*\*Measurement note:* Pick counts, model sizes, Jetson free RAM, and directly logged latencies (`act-v2-baseline`, `smolvla-v2-3-steps`, `smolvla-v2-5-steps` TRT, sim TRT) are measured on hardware. Because `tegrastats` `VDD_IN` logging was inactive during the Dec 17 trials, module power (`10.2–13.5 W` in `15 W` mode) and `picks/Wh` are estimated averages. See [`docs/benchmarks.md`](docs/benchmarks.md) for offline vs. live comparisons and subsystem metrics.

---

## Installation & Configuration

```bash
cp .env.example .env   # Configure ROS_DOMAIN_ID, ROBOT_HOST, NUMBAT_SCAN_YAW_DEG, MODEL_DIR
```

### ROS 2 Jazzy Workspace (Docker)
```bash
docker compose build dev
docker compose run --rm dev colcon build
docker compose run --rm dev bash -c "colcon test && colcon test-result --verbose"
docker compose run --rm pytest
```

### Lightweight Python Setup (No Docker / No Robot)
```bash
pip install -e "config[test]" -e "bench[test]" -e "laptop[speech]"
python -m numbat_config
pytest config/tests bench/tests laptop/tests perception/detection_eval/tests vla/policy/tests tools/tests -p no:cacheprovider
```

Complete deployment instructions (including isolated `uv` VLA training env and Jetson bring-up): [`docs/deployment.md`](docs/deployment.md).

---

## Usage Instructions

```bash
# 1. Rehearse Mission Control locally without a robot (http://127.0.0.1:8765)
python -m numbat_laptop.demo --fake --no-whisper

# 2. Run the mock ROS 2 robot stack
docker compose run --rm mock

# 3. Run the 9-test live navigation E2E simulation (requires Docker image numbat-dev:jazzy)
bash tools/live_nav/sim_up.sh --e2e

# 4. On-Jetson live stack (requires numbat-drivers running on ROS_DOMAIN_ID=2)
bash tools/live_nav/jetson_up.sh
python3 tools/demo/robot_agent.py

# 5. Connect laptop Mission Control to the live robot
python -m numbat_laptop.demo --robot "$ROBOT_HOST"
```

---

## Technical Challenges & Solutions

| Challenge | Root Cause | Solution |
|---|---|---|
| **VLA runtime incompatible with Jetson host** | JetPack 5.1.2 (Python 3.8, CUDA 11.4, TensorRT 8.5) cannot run LeRobot `0.7.0` eagerly in `~6 GB` free RAM. | Isolated GPU-laptop IPC policy server for prototyping + 3-stage hybrid FP32/FP16 TensorRT 8.5 engine export (`8–11×` speedup). |
| **10 Hz recorder dropped frames** | Record timer, 2×30 Hz camera callbacks, and state timer starved on one `MultiThreadedExecutor`. | Isolated callback/timer scheduling → **`0` scheduler drops**, `96–100%` slots retained. |
| **Arm driver rejected 10 Hz streams as busy** | Single-motion guard blocked overlapping targets (`~4 targets/s`). | Added `stream_targets` mode replacing in-flight targets under active safety guards → **`85–89 targets / 10 s`**, `0` refusals. |
| **VLA spun right instead of approaching** | Training data mixed search/spin-right demos with direct approaches; `33/330` eps had encoder/wrap spikes (`78°–359°`). | Filtered `> 45°` jumps, screened direct approaches (`max \|dJ1\| <= 30°`), corrected labels, switched to wrist-camera-only. |
| **Release skill stalled on gravity sag** | `arm_driver` strict `3.0°` / `8.0 s` check clashed with myCobot `3.2–4.9°` steady-state sag on forward-down pose. | Implemented `wait_settled(...)` (`6.0°` or `< 0.5°` motion over `0.6 s` after `1.2 s`), immediate dispatch, and 3-attempt `carry()` retry → **`3/3` live releases**. |
| **Whisper `> 2 s` tail latency spikes** | `vad_filter=False` caused hallucination/looping on silence and background noise. | Enabled `vad_filter=True` and `condition_on_previous_text=False` → met `p95 ≤ 2.0 s` speech target. |

---

## Project Limitations

- **Controlled evaluation conditions:** The `320` physical pick trials used fixed-zone, clean-background, single-object setups due to lab-time limits; `82.5%` is not yet validated on cluttered, multi-object scenes.
- **Navigation distortion & docking gap:** Live SLAM maps still exhibit `9–10.6°` residual heading distortion during 360° scans; AprilTag box docking (`8.7–9.0 cm` bumper gap) is verified in simulation and pending physical confirmation.
- **Sim-to-real transfer:** Simulation-trained SmolVLA scored `0/38` in closed-loop sim and `0/40` on the real robot due to visual texture and rigid-body contact mismatch.
- **Estimated power telemetry:** `tegrastats` `VDD_IN` power was inactive during the Dec 17 physical evaluation; `W` and `picks/Wh` values are estimated averages inside `15 W` mode.
- **No tactile feedback / wrist occlusion:** Near-contact gripper fingers partially occlude the target in the wrist camera without force/tactile sensing.
- **Model conditioning trade-off:** The winning `act-v2-baseline` uses class conditioning rather than open-vocabulary language conditioning (`smolvla-v2`).

---

## Individual Contributions & Acknowledgments

This repository preserves the full 110-commit team history (`2026-12-03` to `2026-12-17`) with original authorship untouched:

- **Nazar Mikhin** (33 commits on `HEAD`, plus portfolio refactoring commits on `main`):
  - Guarded `myCobot 280 M5` ROS 2 arm driver (`numbat_arm_driver`) with mock backend, record/replay, safe carry pose, and hardware verification (`EC-01`–`EC-05`, `EC-09`).
  - VLA edge optimization suite (`vla/optimize/`): mixed-precision INT8 PTQ, FFN sensitivity scan & structured pruning, teacher-student knowledge distillation (KD vs. no-KD), and inference knob-sweep harness.
  - ROS 2 `numbat_yolo_seg` node, labeling/capture protocol, RGB-D pair extraction, and YOLO-seg dry-run training/ONNX export.
  - Reproducible Jetson 8 GB memory & roofline planning budget (`tools/memory_budget.py`, `docs/budget.md`).
  - 10 Hz scripted pick expert with self-reset, demonstration session runner, and `numbat_recording` extensions.
  - Configuration-driven voice command parser, offline Piper TTS audio feedback, Cloudflare quick tunnel + QR + offline TLS phone access, and web metrics dashboard.
  - 320-trial physical evaluation consolidation (`docs/project-report.md`, `docs/evaluation-and-optimization-report.md`), Mission Control release settling fix (`robot_agent.py`), and arena `free_m2` map-lock cap fix (`arena_geometry.py`).
- **Dmytro Yolkin** (50 commits on `HEAD`):
  - Repository bootstrap, Docker ROS 2 Jazzy CI, `numbat_interfaces`, `config/` schema, `numbat_mock`, `numbat_bench`, `numbat_coordinator`, `numbat_search_planner`, `numbat_target_memory`, `numbat_approach_planner`, `numbat_metrics`, `numbat_vla_adapter`, `numbat_chunk_guard`, top-down grasp IK, scripted place expert, drop-free 10 Hz recorder and arm streaming fixes, Batch-1 labeling/pilot YOLO-seg, Mission Control demo site, and multi-model VLA suite / QLoRA / live runbooks.
- **Maksym Chekhun** (27 commits on `HEAD`):
  - Live SLAM/AMCL/A* navigation & dashboard stack (`tools/live_nav/`), IMU-odom and CCW LiDAR scan relays, YOLO 3D filtering, `numbat_station_align` AprilTag docking, Nav2 planner comparison (NavFn vs. Smac 2D), Jetson TensorRT 8.5 SmolVLA validation & 100-run benchmark, grasp-feasibility map & `pick_zone_polygon_m`, `EC-06`/`EC-10` measurements, and `faster-whisper` `vad_filter=True` fix.

---

## Documentation

- [`docs/architecture.md`](docs/architecture.md) — System architecture, 17 ROS 2 packages, capability maturity matrix
- [`docs/hardware-and-requirements.md`](docs/hardware-and-requirements.md) — Hardware platform, sensors, software stacks, RAM envelope
- [`docs/deployment.md`](docs/deployment.md) — Docker, simulation, `uv` VLA env, and on-Jetson deployment
- [`docs/design-decisions.md`](docs/design-decisions.md) — Key engineering ADRs & trade-offs
- [`docs/benchmarks.md`](docs/benchmarks.md) — Full benchmark tables and methodology
- [`docs/project-report.md`](docs/project-report.md) & [`docs/evaluation-and-optimization-report.md`](docs/evaluation-and-optimization-report.md) — Detailed engineering & evaluation reports

---

## Licensing & Redistribution Status

No open-source `LICENSE` file is currently present in this repository. Before making this repository public, licensing terms and redistribution rights should be confirmed with all three project authors and the host institution (*Howest University of Applied Sciences*). Model weights and raw datasets are excluded from Git via `.gitignore`.
