# Hardware Platform & Software Requirements

Specifications are sourced directly from [`config/robot.yaml`](../config/robot.yaml), [`config/arena.yaml`](../config/arena.yaml), [`config/objects.yaml`](../config/objects.yaml), and verified hardware checks in `reports/`.

---

## 1. Robot Hardware Specifications

### Mobile Base — AgileX LIMO Pro
| Parameter | Specification |
|---|---|
| Dimensions (L × W × H) | `322 × 220 × 550 mm` |
| Mass / Payload | `5.6 kg` total / `4.0 kg` base payload |
| Drive mode | Differential drive (top speed `1.0 m/s`) |
| Software speed caps | `0.3 m/s` (`SAF-01`), independent lab safety cap `0.4 m/s`, `1.5 rad/s`, `0.5 s` `cmd_vel` timeout |
| Battery | `12 V`, `10 Ah` (`~2.5 h` nominal runtime) |

### Robotic Arm — Elephant Robotics myCobot 280 M5 (2023)
| Parameter | Specification |
|---|---|
| Degrees of freedom | `6-DOF` (`J1–J5: ±165°`, `J6: ±179°`) |
| Reach / Accuracy | `280 mm` reach, `0.5 mm` positioning accuracy |
| Payload | `250 g` incl. gripper (`70 g` max object weight) |
| Gripper max opening | `42 mm` (measured `EC-02`) |
| Interface | Serial `/dev/ttyACM0` @ `115200` baud (`pymycobot 4.0.6`, firmware `7.2`) |
| Verified polling rate | `20.00 Hz` (`p50 = 50.00 ms`, `send_angle p50 = 5.97 ms`) |
| Safe carry pose (`deg`) | `[9.9, -15, -56, -10, 4, -126.7]` |
| Workspace box (`base_footprint`) | `x: [-0.05, 0.28] m`, `y: [-0.25, 0.25] m`, `z: [-0.01, 0.50] m` |

### Edge Compute — NVIDIA Jetson Orin Nano 8 GB
| Parameter | Specification |
|---|---|
| Usable RAM | `~7.3 GiB` total shared CPU/GPU memory |
| Power mode | `15 W` (`nvpmodel -m 0`) |
| Host OS / JetPack | JetPack 5.1.2 / L4T R35.4.1 / CUDA 11.4 / TensorRT 8.5.2.2 |
| Host Python | Python 3.8 (note: ROS 2 Jazzy runs inside Docker with Python 3.12) |

### Sensors
| Sensor | Role | Specifications / Verified Rate |
|---|---|---|
| **YDLidar** | 2D SLAM, AMCL, safety stop | `0.02–12.0 m`, `6–12 Hz` nominal (verified `6.19 Hz`) |
| **Orbbec DaBai DC1** | Base RGB-D (object detection, depth, AprilTags) | `640 × 400` depth (`0.3–3.0 m`), FOV `67.9° × 45.3°`, `14.84 Hz` concurrent |
| **icSpring ET-S231** | USB wrist camera (VLA closed-loop pick) | `640 × 480` MJPG, `29.80 fps` concurrent |

### Test Arena & Target Objects (`DEC-019`, `DEC-021`)
- **Arena:** `3.0 × 3.0 m` (`±0.05 m`) walled cardboard arena with `0.30 m` walls, `195 × 142 × 80 mm` drop-off boxes, and `50 × 50 mm` `tag36h11` AprilTag markers (`ID 0 = home`, `ID 1..4 = box_1..4`).
- **Core Object Classes** (all `≤ 70 g`, split at specimen level into train/val/test):
  - `screwdriver` (box 1): `152–196 mm` length, `13–30 mm` handle width
  - `eraser` (box 2): `90 × 25–35 × 15 mm`
  - `glue_stick` (box 3): `107–114 mm` length, `25–29 mm` diameter
  - `small_block` (box 4, optional): `30 × 30 × 30 mm` wooden cubes

---

## 2. Software Environments & Dependencies

The repository isolates incompatible runtimes into three clean environments:

| Environment | Location / Definition | Purpose & Key Versions |
|---|---|---|
| **ROS 2 Jazzy Container** | `docker/Dockerfile`, `compose.yaml` | `ros:jazzy-ros-base-noble` (pinned digest + `2026-11-16` snapshot), Nav2, SLAM Toolbox, `robot_localization`, `apriltag_ros`, `rosbridge_suite`, Python 3.12 (`PyYAML 6.0.1`, `jsonschema 4.10.3`, `NumPy 1.26.4`, `Matplotlib 3.6.3`) |
| **Lightweight Python Packages** | `config/`, `bench/`, `laptop/`, `perception/`, `vla/policy/` | Standard Python 3.10–3.12; optional extras: `laptop[speech]` (`faster-whisper`), `config[test]`, `bench[test]` |
| **Isolated VLA Training Env** | `vla/env/train/pyproject.toml`, `uv.lock` | Managed with `uv`; LeRobot `0.7.0`, PyTorch (`--extra cpu` or `--extra cu126`), PEFT/Transformers — kept strictly outside `ros2_ws/` |
| **Jetson Host TensorRT** | Host JetPack 5.1.2 | TensorRT `8.5.2.2` Python/trtexec runtime for on-device FP16/FP32 engine execution |

---

## 3. Jetson Orin Nano 8 GB Memory Envelope

Because JetPack unified memory shares `~7.3 GiB` across CPU processes, containers, and GPU TensorRT engines, concurrent model size directly determines whether navigation, perception, and manipulation can run simultaneously:

| Running Configuration | Free RAM on Jetson 8 GB | `SYS-01` (`≥ 1.0 GB` free) |
|---|---|---|
| `act-v2-baseline` + `numbat-nav-live` + TRT FP16 YOLO + drivers + `robot_agent` | **`1.35–1.40 GiB`** | **PASS** |
| `act-v2-pruned20` + `numbat-nav-live` + TRT FP16 YOLO + drivers | **`1.08–1.35 GB`** | **PASS** |
| `smolvla-v2` (3 / 5 / 7 steps, `1,197.7 MB` engines) | **`0.48–0.63 GB`** *(Nav + YOLO paused)* | **FAIL w/ Nav** |

For the analytical planning model used before hardware bring-up, see [`budget.md`](budget.md) and `tools/memory_budget.py`.
