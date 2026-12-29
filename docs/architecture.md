# System Architecture

Numbat (`limo-edge-ai-robotics`) is a distributed, two-host edge-AI mobile manipulation system running on an **AgileX LIMO Pro** mobile base, an **Elephant Robotics myCobot 280 M5** 6-DOF arm, and an **NVIDIA Jetson Orin Nano 8 GB**, supervised from an **operator laptop**.

The architecture enforces a strict separation between **real-time ROS 2 robotics packages** (`ros2_ws/src/`) and **ML/UI/tooling environments** (`vla/`, `perception/`, `laptop/`, `bench/`, `tools/`, `docs/`, `context/`). Every directory outside `ros2_ws/` carries a `COLCON_IGNORE` file, verified by `tools/ci/check_colcon_layout.sh` and `tools/tests/test_vla_isolation.py`.

---

## 1. High-Level Runtime Architecture

```mermaid
flowchart LR
    subgraph Laptop["Operator Laptop (UI, Speech & Optional Remote Inference)"]
        UI["Mission Control Web UI (:8765)<br/>laptop/numbat_laptop/demo"]
        STT["faster-whisper STT<br/>+ Rule Parser + Piper TTS"]
        REMOTE["Optional GPU Policy Server<br/>numbat-vla-policy (TCP/IPC)"]
        UI <--> STT
    end

    subgraph Jetson["NVIDIA Jetson Orin Nano 8 GB (Edge Compute, 15 W)"]
        subgraph LiveNav["Live Navigation Stack (tools/live_nav, :8888)"]
            RELAYS["IMU/Odom & Scan Relays<br/>imu_odom_relay / scan_relay_fixed"]
            SLAM["SLAM Toolbox + AMCL<br/>+ A* Path Follower"]
            TRT_YOLO["TensorRT FP16 YOLO-seg<br/>jetson_yolo_trt_server (:8895)"]
            RELAYS --> SLAM
            TRT_YOLO --> SLAM
        end

        subgraph ROS2["ROS 2 Jazzy Core & Safety (ros2_ws/src/)"]
            DRIVERS["Base, LiDAR & Camera Drivers<br/>(numbat-drivers, Domain 2)"]
            ADAPTER["numbat_vla_adapter<br/>+ numbat_chunk_guard"]
            ARM["numbat_arm_driver (20 Hz)<br/>+ numbat_kinematics (DH FK)"]
            ADAPTER --> ARM
        end

        AGENT["Robot Agent (:8893)<br/>tools/demo/robot_agent.py<br/>Release IK, Depth, Tegrastats"]
        VLA_SRV["On-Device TensorRT 8.5<br/>ACT-v2 / SmolVLA (:8892 / :5571)"]

        DRIVERS --> RELAYS
        DRIVERS --> TRT_YOLO
        VLA_SRV --> ADAPTER
    end

    subgraph Hardware["Physical Robot Platform"]
        BASE["AgileX LIMO Pro<br/>Diff-Drive + YDLidar + DaBai RGB-D"]
        COBOT["myCobot 280 M5 (6-DOF)<br/>+ Gripper + Wrist Cam"]
    end

    UI <-->|"HTTP Proxy / SAF-03 Heartbeat"| LiveNav
    UI <-->|"HTTP Proxy"| VLA_SRV
    UI <-->|"HTTP Proxy"| AGENT
    REMOTE -.->|"Optional Wi-Fi IPC Fallback"| ADAPTER
    LiveNav -->|"cmd_vel (clamped)"| BASE
    ARM -->|"Serial /dev/ttyACM0 @ 115200"| COBOT
    AGENT -->|"Settling-aware Release"| ARM
    BASE --> DRIVERS
    COBOT --> DRIVERS
```

> **Note on Live vs. Full ROS 2 Orchestration:** The repository includes a full modular ROS 2 state-machine stack (`numbat_coordinator`, `numbat_search_planner`, `numbat_approach_planner`, `numbat_target_memory`, `numbat_station_align`, `numbat_nav`) verified in CI against `numbat_mock`. During physical lab sessions, the live integrated stack runs `tools/live_nav/` (`:8888`), TensorRT FP16 YOLO (`:8895`), the VLA dashboard/server (`:8892`/`:5571`), and `tools/demo/robot_agent.py` (`:8893`), orchestrated from the laptop Mission Control web app (`:8765`).

---

## 2. ROS 2 Jazzy Packages (`ros2_ws/src/`)

All 17 packages in `ros2_ws/src/` are built with `colcon build --symlink-install` and tested without PyTorch/LeRobot dependencies:

| Package | Responsibility |
|---|---|
| `numbat_interfaces` | Custom `.msg`, `.srv`, and `.action` definitions (string class names from `config/objects.yaml`, no hardcoded class enums) |
| `numbat_kinematics` | Standard DH forward kinematics, top-down grasp IK, and grasp-feasibility zone calculations for the myCobot 280 M5 |
| `numbat_arm_driver` | Guarded 20 Hz serial driver for myCobot 280 M5 (`/dev/ttyACM0`), mock backend, joint/workspace clamping, and 10 Hz `stream_targets` mode |
| `numbat_vla_adapter` | Bridges timestamped action chunks from the external VLA policy server into ROS 2 control topics |
| `numbat_chunk_guard` | Safety filter enforcing image-age limits (`VLA-04`), obsolete-chunk rejection (`VLA-05`), and joint/workspace bounds (`VLA-06`) |
| `numbat_yolo_seg` | ROS 2 instance-segmentation node with pause/resume control and capture timestamps |
| `numbat_nav` | SLAM Toolbox, AMCL, Nav2 launch files, arena polygon extraction, and collision-monitor configuration |
| `numbat_search_planner` | Arena coverage search waypoint planner (`NAV-05`) |
| `numbat_target_memory` | Persistent spatial memory of detected objects in the `map` frame (`NAV-06`) |
| `numbat_approach_planner` | Standoff/approach-pose selection around remembered targets (`NAV-11`) |
| `numbat_station_align` | AprilTag-based docking alignment for drop-off boxes and home station (`NAV-12`) |
| `numbat_coordinator` | Autonomous task state machine including pre-pick `look_pose` step |
| `numbat_capture` | Rate-limited, timestamp-paired RGB-D frame capture for perception datasets |
| `numbat_recording` | Drop-free 10 Hz episode recorder with dual-camera synchronization and `StartRecording` service |
| `numbat_metrics` | Live telemetry and evaluation metrics node feeding the web dashboard |
| `numbat_mock` | Full mock robot stack and rosbag replay harness for hardware-free CI and development |
| `numbat_bringup` | Layered launch orchestration (`drivers`, `localization`, `navigation`, `perception`, `manipulation`, `control`, `bringup`) |

Full topic names, message types, publish rates, and QoS profiles (`SENSOR`, `RELIABLE`, `LATCHED`, `TF`) are specified in [`topics.md`](topics.md) and checked by `tools/tests/test_topics_doc.py`.

---

## 3. Non-ROS Modules (`COLCON_IGNORE`)

| Directory | Responsibility |
|---|---|
| `config/` | Single source of truth YAML configuration (`objects.yaml`, `arena.yaml`, `robot.yaml`, `models.yaml`, `specimens.yaml`) with JSON Schema validator (`numbat_config`) |
| `vla/env/` | Pinned `uv` training environment (`uv.lock`), ONNX exporters (`export_act_onnx.py`, `export_smolvla_onnx.py`), and TensorRT 8.5 benchmark script |
| `vla/policy/` | Lightweight IPC/TCP policy client-server (`numbat-vla-policy`), `SmolVlaTrtPolicy`, and live pick-trial runner (`live_vla_test.py`) |
| `vla/recording/` | Kinesthetic hybrid pick/place recorders, scripted pick/place experts, arm-jog fallback, QA jump filter, and LeRobot dataset exporter |
| `vla/train/` | Training, offline evaluation, prompt probing, QLoRA, and export verification scripts |
| `vla/optimize/` | Mixed-precision INT8 PTQ, FFN sensitivity scan & structured pruning, teacher-student KD, and flow-step/chunk/async knob sweeps |
| `laptop/` | Mission Control demo site (`numbat_laptop.demo`), `faster-whisper` STT, deterministic rule parser, offline Piper TTS, Cloudflare quick tunnel/QR/TLS, and control/metrics UI |
| `perception/` | RGB-D extraction, dataset QA/splitting, YOLO-seg training/export, and box/mask evaluation (`detection_eval/`) |
| `bench/` | Reusable latency (`p50`/`p95`/`p99`), `tegrastats` power/energy, and Wilson 95% confidence interval harness |
| `tools/` | Live navigation stack (`live_nav/`), demo robot agent (`demo/robot_agent.py`), Jetson memory/roofline budget (`memory_budget.py`), lab bring-up scripts, fit tests, and CI checks |

---

## 4. Capability Maturity Matrix

To distinguish verified hardware behavior from supervised demos and research prototypes:

| Status | Capability | Evidence & Notes |
|---|---|---|
| **Autonomous & Hardware-Verified** | On-device `act-v2-baseline` TensorRT pick policy | `33/40` (`82.5%`) live physical picks, `~61 ms` e2e `p50`, `1.35 GB` free RAM with Nav + YOLO |
| **Autonomous & Hardware-Verified** | On-device `smolvla-v2` TensorRT pick policy (5/7 steps) | `19/40` (`47.5%`) live physical picks; requires Nav + YOLO paused due to RAM footprint |
| **Autonomous & Hardware-Verified** | Guarded 20 Hz myCobot 280 M5 arm driver & DH FK | `20.00 Hz` polling, `85–89 targets / 10 s` streaming, workspace/joint clamping verified on hardware |
| **Autonomous & Hardware-Verified** | Host TensorRT FP16 `yolo26n-seg` server (`:8895`) | `22.5–23.5 ms/frame` (`~42 Hz`), `0.8603` Mask mAP@50 on cleaned 3,139-frame dataset |
| **Autonomous & Hardware-Verified** | Settling-aware release skill (`robot_agent.py`) | `3/3` live releases on first carry attempt (`wait_settled` handles gravity sag) |
| **Autonomous & Hardware-Verified** | Safety guards (`numbat_chunk_guard`, `SAF-03`, E-STOP) | Stale/obsolete chunk rejection (`20/20`), disconnect pause, hardware switch + UI `Esc` E-STOP |
| **Autonomous & Hardware-Verified** | Offline voice STT (`faster-whisper`) + parser + Piper TTS | `vad_filter=True` meets `p95 ≤ 2.0 s` speech-to-command target (`1.21 s` typical) |
| **Autonomous & Hardware-Verified** | Drop-free 10 Hz kinesthetic hybrid recording | `330` raw episodes collected (`297` after `> 45°` spike filter), `0` scheduler drops |
| **Semi-Autonomous / Supervised** | Mission Control end-to-end voice → pick → release UI | Automatic step progression with manual pause, retry, skip, *Mark done*, and E-STOP |
| **Semi-Autonomous / Supervised** | Supervised 360° arena SLAM mapping & A* navigation | Physical 24/24-sector map locked (`9.83–9.98 m²`), `50 cm` / `80 cm` waypoint tests; `9–10.6°` map heading distortion remains |
| **Semi-Autonomous / Supervised** | AprilTag box docking approaches | Verified in simulation (`8.7–9.0 cm` bumper gap); physical close-docking confirmation pending |
| **Experimental / Research** | Full ROS 2 `numbat_coordinator` autonomous loop | Verified in CI against `numbat_mock`; not yet used as the primary live-demo orchestrator |
| **Experimental / Research** | Simulation-trained SmolVLA policy | `0/38` closed-loop sim, `0/40` real transfer (sim-to-real visual & contact gap) |
| **Experimental / Research** | SmolVLA 20% FFN pruning + knowledge distillation | `2.5–7.5%` live picks (`1–3/40`) — accuracy collapse despite offline KD gain |
| **Experimental / Research** | Offline INT8 PTQ & knob-sweep pipelines (`vla/optimize/`) | Proxy & offline checkpoint evaluation complete; on-robot INT8 validation pending |
| **Experimental / Research** | Scripted IK pick/place expert & web arm-jogging | Built and tested in mock/lab; superseded by kinesthetic hybrid recording for data collection |

---

## 5. Related Documentation

- [`hardware-and-requirements.md`](hardware-and-requirements.md) — Hardware platform specs, sensors, software stacks, and Jetson RAM envelope
- [`deployment.md`](deployment.md) — Local Docker, simulation, isolated VLA, and on-Jetson deployment guides
- [`design-decisions.md`](design-decisions.md) — Key engineering trade-offs and architecture decision records
- [`benchmarks.md`](benchmarks.md) — Verified latency, accuracy, RAM, and estimated energy benchmarks
- [`topics.md`](topics.md) — Complete ROS 2 topic, service, action, and QoS contract
